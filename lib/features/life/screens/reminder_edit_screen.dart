import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../../core/widgets/widgets.dart';
import '../../../services/supabase_service.dart';
import '../../../utils/date_time_utils.dart';
import '../models/remind_offset.dart';
import '../models/reminder_model.dart';
import '../widgets/app_date_picker.dart';
import '../widgets/remind_offset_selector.dart';

/// 提醒新增/编辑页面：保存后返回 [ReminderModel]，由调用方持久化。
class ReminderEditScreen extends StatefulWidget {
  final ReminderModel? reminder;

  const ReminderEditScreen({super.key, this.reminder});

  @override
  State<ReminderEditScreen> createState() => _ReminderEditScreenState();
}

class _ReminderEditScreenState extends State<ReminderEditScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  DateTime _remindAt = DateTime.now().add(const Duration(hours: 1));
  bool _remindEnabled = false;
  List<RemindOffset> _remindOffsets = [];
  String? _repeatType;

  bool get _isEditing => widget.reminder != null;

  @override
  void initState() {
    super.initState();
    final reminder = widget.reminder;
    if (reminder != null) {
      _titleController.text = reminder.title;
      _descController.text = reminder.description ?? '';
      _remindAt = reminder.remindAt;
      _remindEnabled = reminder.remindEnabled;
      _remindOffsets = List.from(reminder.remindOffsets);
      _repeatType = reminder.repeatType;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final userId = AuthService.instance.currentUserId ?? 'local_user';
    Navigator.pop(
      context,
      ReminderModel(
        id: widget.reminder?.id ?? const Uuid().v4(),
        userId: widget.reminder?.userId ?? userId,
        title: _titleController.text,
        description:
            _descController.text.isEmpty ? null : _descController.text,
        remindAt: _remindAt,
        isCompleted: widget.reminder?.isCompleted ?? false,
        remindEnabled: _remindEnabled,
        remindOffsets: _remindOffsets,
        // 周期仅存储，不在此展开重复实例
        repeatType: _repeatType,
        isRepeated: _repeatType != null,
      ),
    );
  }

  Future<void> _pickRemindAt() async {
    final bjNow = DateTimeUtils.toBeijingWallClock(DateTime.now());
    final bjInitial = DateTimeUtils.toBeijingWallClock(_remindAt);
    final date = await AppDatePicker.show(
      context,
      type: DateTimeType.date,
      initialDate: bjInitial,
      minDate: bjNow,
      maxDate: bjNow.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final time = await AppDatePicker.show(
      context,
      type: DateTimeType.time,
      initialDate: bjInitial,
    );
    if (time == null || !mounted) return;
    setState(() {
      // 北京墙钟还原为设备时刻后写回，存储/调度瞬时值不变
      _remindAt = DateTimeUtils.fromBeijingWallClock(DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      ));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? '编辑提醒' : '添加提醒')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: '标题'),
                validator: (v) => v?.isEmpty == true ? '请输入标题' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descController,
                decoration: const InputDecoration(labelText: '描述（可选）'),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('提醒时间'),
                subtitle: Text(DateTimeUtils.formatStandard(_remindAt)),
                trailing: const Icon(Icons.chevron_right),
                onTap: _pickRemindAt,
              ),
              RemindOffsetSelector(
                baseTime: DateTimeUtils.toBeijingWallClock(_remindAt),
                initialEnabled: _remindEnabled,
                initialOffsets: _remindOffsets,
                onChanged: (settings) {
                  setState(() {
                    _remindEnabled = settings.enabled;
                    _remindOffsets = settings.offsets;
                  });
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String?>(
                initialValue: _repeatType,
                decoration: const InputDecoration(labelText: '重复'),
                items: const [
                  DropdownMenuItem(value: null, child: Text('不重复')),
                  DropdownMenuItem(value: 'daily', child: Text('每天')),
                  DropdownMenuItem(value: 'weekly', child: Text('每周')),
                  DropdownMenuItem(value: 'monthly', child: Text('每月')),
                  DropdownMenuItem(value: 'yearly', child: Text('每年')),
                ],
                onChanged: (v) => setState(() => _repeatType = v),
              ),
              const SizedBox(height: 24),
            ],
          ),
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
