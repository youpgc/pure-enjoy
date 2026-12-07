import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../../core/widgets/widgets.dart';
import '../../../services/api_client.dart';
import '../../../services/notification_service.dart';
import '../models/habit_model.dart';
import '../models/reminder_schedule_model.dart';
import '../widgets/reminder_schedule_picker.dart';

/// 习惯新增/编辑页面：统一首页快捷入口与习惯列表入口的表单与保存逻辑。
class HabitEditScreen extends StatefulWidget {
  final HabitModel? habit;
  final Map<String, ReminderScheduleModel> reminderSchedules;
  final String? currentUserId;
  final VoidCallback onSaved;

  const HabitEditScreen({
    super.key,
    this.habit,
    required this.reminderSchedules,
    required this.currentUserId,
    required this.onSaved,
  });

  @override
  State<HabitEditScreen> createState() => _HabitEditScreenState();
}

class _HabitEditScreenState extends State<HabitEditScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _descController;
  late final TextEditingController _targetDaysController;
  ReminderScheduleModel? _reminderSchedule;

  bool get _isEditing => widget.habit != null;

  @override
  void initState() {
    super.initState();
    final habit = widget.habit;
    _nameController = TextEditingController(text: habit?.name ?? '');
    _descController = TextEditingController(text: habit?.description ?? '');
    _targetDaysController = TextEditingController(
      text: (habit?.targetDays ?? 21).toString(),
    );
    if (habit != null) {
      _reminderSchedule = widget.reminderSchedules[habit.id];
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _targetDaysController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      showSnackBar(context, '请输入习惯名称', isError: true);
      return;
    }
    final targetDays = int.tryParse(_targetDaysController.text) ?? 21;
    final description =
        _descController.text.trim().isEmpty ? null : _descController.text.trim();
    final userId = widget.currentUserId ?? 'local_user';

    try {
      String habitId;
      if (_isEditing) {
        habitId = widget.habit!.id;
        final result = await ApiClient.patchByFilter(
          'habits',
          filters: {'id': 'eq.$habitId'},
          body: {
            'name': name,
            'description': description,
            'target_days': targetDays,
          },
        );
        if (!result.isSuccess) throw Exception('HTTP ${result.statusCode}');
      } else {
        habitId = const Uuid().v4();
        final result = await ApiClient.post('habits', {
          'id': habitId,
          'user_id': userId,
          'name': name,
          'description': description,
          'target_days': targetDays,
          'is_active': true,
        });
        if (!result.isSuccess) throw Exception('HTTP ${result.statusCode}');
      }

      final schedule = _reminderSchedule?.copyWith(
        habitId: habitId,
        userId: userId,
      );
      if (schedule != null) {
        if (schedule.id.isNotEmpty) {
          final result = await ApiClient.patchByFilter(
            'reminder_schedules',
            filters: {'id': 'eq.${schedule.id}'},
            body: schedule.toJsonForUpdate(),
          );
          if (!result.isSuccess && kDebugMode) {
            debugPrint('提醒计划更新失败: ${result.error}');
          }
        } else {
          await ApiClient.post(
            'reminder_schedules',
            schedule.copyWith(id: const Uuid().v4()).toJson(),
          );
        }
        await NotificationService.instance.scheduleHabitReminder(
          schedule: schedule,
          habitName: name,
        );
      } else if (_isEditing) {
        // 编辑时清空提醒：删除原计划并取消本地通知
        final original = widget.reminderSchedules[widget.habit!.id];
        if (original != null) {
          await ApiClient.batchDeleteByFilter(
            'reminder_schedules',
            filters: {'id': 'eq.${original.id}'},
          );
          await NotificationService.instance.cancelHabitReminder(habitId);
        }
      }

      if (!mounted) return;
      Navigator.pop(context);
      widget.onSaved();
    } catch (e) {
      if (mounted) showSnackBar(context, '保存失败，请稍后重试', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? '编辑习惯' : '添加习惯')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: '习惯名称 *',
                hintText: '例如：早起、阅读、运动',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _descController,
              decoration: const InputDecoration(labelText: '描述（可选）'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _targetDaysController,
              decoration: const InputDecoration(labelText: '目标天数'),
              keyboardType: TextInputType.number,
            ),
            const Divider(),
            ReminderSchedulePicker(
              initialSchedule: _reminderSchedule,
              onChanged: (schedule) =>
                  setState(() => _reminderSchedule = schedule),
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
