import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../../core/utils/event_bus.dart';
import '../../../core/widgets/widgets.dart';
import '../../../services/api_client.dart';
import '../../../services/notification_service.dart';
import '../helpers/anniversary_cache_helper.dart';
import '../models/anniversary_model.dart';
import '../models/remind_offset.dart';
import '../screens/anniversary_helpers.dart';
import '../screens/anniversary_lunar_picker.dart';
import '../widgets/app_date_picker.dart';
import '../widgets/remind_offset_selector.dart';

/// 纪念日/生日新增/编辑页面：生日即 type='birthday'，由 filterType 决定表单类型。
class AnniversaryEditScreen extends StatefulWidget {
  final AnniversaryModel? anniversary;
  final String filterType;
  final String? userId;
  final String? userNickname;
  final VoidCallback onSaved;

  const AnniversaryEditScreen({
    super.key,
    this.anniversary,
    required this.filterType,
    required this.userId,
    required this.userNickname,
    required this.onSaved,
  });

  @override
  State<AnniversaryEditScreen> createState() => _AnniversaryEditScreenState();
}

class _AnniversaryEditScreenState extends State<AnniversaryEditScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _descController;
  late final String _selectedType;
  late DateTime _selectedDate;
  late bool _repeatYearly;
  late bool _remindEnabled;
  late List<RemindOffset> _remindOffsets;
  late TimeOfDay _remindTime;
  late bool _isLunar;

  bool get _isEditing => widget.anniversary != null;
  bool get _isBirthday => widget.filterType == 'birthday';
  String get _typeLabel => _isBirthday ? '生日' : '纪念日';

  @override
  void initState() {
    super.initState();
    final item = widget.anniversary;
    _nameController = TextEditingController(text: item?.title ?? '');
    _descController = TextEditingController(text: item?.description ?? '');
    _selectedType = item?.type ?? widget.filterType;
    _selectedDate = item?.date ?? DateTime.now();
    _repeatYearly = item?.repeatYearly ?? true;
    _remindEnabled = item?.remindEnabled ?? false;
    _remindOffsets = List.from(item?.remindOffsets ?? const <RemindOffset>[]);
    final parts = (item?.remindTime ?? '09:00').split(':');
    _remindTime = TimeOfDay(
      hour: int.tryParse(parts[0]) ?? 9,
      minute: int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0,
    );
    _isLunar = item?.isLunar ?? false;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final DateTime? picked;
    if (_isLunar) {
      picked = await showLunarDatePicker(context, initialDate: _selectedDate);
    } else {
      picked = await AppDatePicker.show(
        context,
        type: DateTimeType.date,
        initialDate: _selectedDate,
        minDate: DateTime(1900),
        maxDate: DateTime(2100),
      );
    }
    final pickedDate = picked;
    if (pickedDate != null && mounted) {
      setState(() => _selectedDate = pickedDate);
    }
  }

  Future<void> _pickTime() async {
    final picked = await AppDatePicker.show(
      context,
      type: DateTimeType.time,
      initialDate: DateTime(1970, 1, 1, _remindTime.hour, _remindTime.minute),
    );
    if (picked != null && mounted) {
      setState(() =>
          _remindTime = TimeOfDay(hour: picked.hour, minute: picked.minute));
    }
  }

  String get _remindTimeText =>
      '${_remindTime.hour.toString().padLeft(2, '0')}:${_remindTime.minute.toString().padLeft(2, '0')}';

  Future<void> _save() async {
    final title = _nameController.text.trim();
    if (title.isEmpty) {
      showSnackBar(context, '请输入名称', isError: true);
      return;
    }
    final userId = widget.userId;
    if (userId == null) {
      showSnackBar(context, '请先登录后再保存', isError: true);
      return;
    }

    final nickname = widget.userNickname;
    final date = normalizeAnniversaryDate(_selectedDate);
    final description = _descController.text.trim().isEmpty
        ? null
        : _descController.text.trim();
    final annId = _isEditing ? widget.anniversary!.id : const Uuid().v4();
    final body = {
      'user_nickname': nickname,
      'title': title,
      'date': date.toIso8601String(),
      'type': _selectedType,
      'description': description,
      'repeat_yearly': _repeatYearly,
      'remind_enabled': _remindEnabled,
      'remind_offsets': _remindOffsets.map((e) => e.toJson()).toList(),
      'remind_time': _remindTimeText,
      'is_lunar': _isLunar,
    };

    try {
      if (_isEditing) {
        final result = await ApiClient.patchByFilter(
          'user_anniversaries',
          filters: {'id': 'eq.${widget.anniversary!.id}'},
          body: body,
        );
        if (!result.isSuccess) throw Exception('HTTP ${result.statusCode}');
      } else {
        final result = await ApiClient.post('user_anniversaries', {
          'id': annId,
          'user_id': userId,
          ...body,
        });
        if (!result.isSuccess) throw Exception('HTTP ${result.statusCode}');
      }

      final annModel = AnniversaryModel(
        id: annId,
        userId: userId,
        userNickname: nickname,
        title: title,
        date: date,
        type: _selectedType,
        description: description,
        repeatYearly: _repeatYearly,
        remindEnabled: _remindEnabled,
        remindOffsets: _remindOffsets,
        remindTime: _remindTimeText,
        isLunar: _isLunar,
      );
      if (_remindEnabled) {
        await NotificationService.instance.scheduleAnniversaryReminder(annModel);
      } else {
        NotificationService.instance.cancelAnniversaryReminder(annId);
      }

      if (!mounted) return;
      Navigator.pop(context);
      EventBus.instance.fire(EventType.anniversaryUpdated);
      widget.onSaved();
    } catch (e) {
      if (mounted) showSnackBar(context, '保存失败，请稍后重试', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? '编辑$_typeLabel' : '添加$_typeLabel'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: '名称 *',
                hintText: _isBirthday
                    ? '例如：妈妈生日、爸爸生日'
                    : '例如：结婚纪念日、入职纪念日',
              ),
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('日期 *'),
              subtitle: Text(
                _isLunar
                    ? '农历 ${getLunarYearStr(_selectedDate)}${getLunarDateStr(_selectedDate)}'
                    : formatDateCN(_selectedDate),
              ),
              trailing: const Icon(Icons.calendar_today),
              onTap: _pickDate,
            ),
            SwitchListTile(
              title: const Text('农历'),
              subtitle: Text(_isLunar ? '当前为农历日期' : '当前为公历日期'),
              contentPadding: EdgeInsets.zero,
              value: _isLunar,
              onChanged: (value) => setState(() => _isLunar = value),
            ),
            const Divider(),
            TextField(
              controller: _descController,
              decoration: const InputDecoration(labelText: '描述'),
              maxLines: 2,
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              title: const Text('每年重复'),
              subtitle: Text(_repeatYearly ? '每年都会提醒' : '仅一次'),
              contentPadding: EdgeInsets.zero,
              value: _repeatYearly,
              onChanged: (value) => setState(() => _repeatYearly = value),
            ),
            const Divider(),
            RemindOffsetSelector(
              baseTime: DateTime(
                _selectedDate.year,
                _selectedDate.month,
                _selectedDate.day,
                _remindTime.hour,
                _remindTime.minute,
              ),
              initialEnabled: _remindEnabled,
              initialOffsets: _remindOffsets,
              onChanged: (settings) {
                setState(() {
                  _remindEnabled = settings.enabled;
                  _remindOffsets = settings.offsets;
                });
              },
            ),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('当天提醒时刻'),
              subtitle: Text(_remindTime.format(context)),
              trailing: const Icon(Icons.access_time),
              onTap: _pickTime,
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: AsyncSubmitButton(
            label: _isEditing ? '保存' : '添加',
            onPressed: _save,
          ),
        ),
      ),
    );
  }
}
