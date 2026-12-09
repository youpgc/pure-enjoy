part of 'journey_models.dart';

/// 推荐组合附加条件（jsonb 元素）：type=条件类型，value=阈值，
/// code=关联编码（boss_kills 指定妖王时填）。未知类型一律不满足，
/// 后台误配不会白送奖励。
class JourneyBuildCondition {
  final String type;
  final int value;
  final String code;

  const JourneyBuildCondition({
    this.type = '',
    this.value = 0,
    this.code = '',
  });

  factory JourneyBuildCondition.fromJson(Map<String, dynamic> json) =>
      JourneyBuildCondition(
        type: json['type']?.toString() ?? '',
        value: (json['value'] as num?)?.toInt() ?? 0,
        code: json['code']?.toString() ?? '',
      );
}

/// 后台可配的推荐组合方案（journey_build_presets 行）。
/// 必带条件只用维度槽：法宝未解锁不进三选一池，写入必带会死锁。
class JourneyBuildPresetModel {
  final String code;
  final String name;
  final String description;
  final List<String> requiredSlots;
  final List<JourneyBuildCondition> extraConditions;
  final String achievementCode;
  final int meritReward;
  final String unlockTargetKind;
  final String unlockTargetCode;
  final int sortOrder;
  final bool enabled;

  const JourneyBuildPresetModel({
    required this.code,
    this.name = '',
    this.description = '',
    this.requiredSlots = const <String>[],
    this.extraConditions = const <JourneyBuildCondition>[],
    this.achievementCode = '',
    this.meritReward = 0,
    this.unlockTargetKind = '',
    this.unlockTargetCode = '',
    this.sortOrder = 0,
    this.enabled = true,
  });

  factory JourneyBuildPresetModel.fromJson(Map<String, dynamic> json) {
    final slots = json['required_slots'];
    final conditions = json['extra_conditions'];
    return JourneyBuildPresetModel(
      code: json['code']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      requiredSlots: slots is List
          ? slots.map((e) => e.toString()).toList(growable: false)
          : const <String>[],
      extraConditions: conditions is List
          ? conditions
              .whereType<Map<String, dynamic>>()
              .map(JourneyBuildCondition.fromJson)
              .toList(growable: false)
          : const <JourneyBuildCondition>[],
      achievementCode: json['achievement_code']?.toString() ?? '',
      meritReward: (json['merit_reward'] as num?)?.toInt() ?? 0,
      unlockTargetKind: json['unlock_target_kind']?.toString() ?? '',
      unlockTargetCode: json['unlock_target_code']?.toString() ?? '',
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
      enabled: json['enabled'] as bool? ?? true,
    );
  }
}
