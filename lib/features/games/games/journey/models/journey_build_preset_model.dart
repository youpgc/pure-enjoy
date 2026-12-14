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
        value: _conditionValue(json['value']),
        code: json['code']?.toString() ?? '',
      );
}

/// 后台可配的推荐组合方案（journey_build_presets 行）。
/// 三类必带可自由组合：武器维度槽 / 被动法宝（加持）/ 触发法宝，
/// 每类 0~6 项；出战角色为可选项，填写则要求本局以该角色出战。
/// 推荐是系统给出的搭配范例，按玩法逻辑选取，不受玩家解锁态限制。
class JourneyBuildPresetModel {
  final String code;
  final String name;
  final String description;
  final List<String> requiredSlots;
  final List<String> requiredPassives;
  final List<String> requiredEffects;
  final String requiredCharacter;
  final List<JourneyBuildCondition> extraConditions;
  final String achievementCode;
  final int meritReward;
  final int sortOrder;
  final bool enabled;

  const JourneyBuildPresetModel({
    required this.code,
    this.name = '',
    this.description = '',
    this.requiredSlots = const <String>[],
    this.requiredPassives = const <String>[],
    this.requiredEffects = const <String>[],
    this.requiredCharacter = '',
    this.extraConditions = const <JourneyBuildCondition>[],
    this.achievementCode = '',
    this.meritReward = 0,
    this.sortOrder = 0,
    this.enabled = true,
  });

  factory JourneyBuildPresetModel.fromJson(Map<String, dynamic> json) {
    return JourneyBuildPresetModel(
      code: json['code']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      requiredSlots: _codeList(json['required_slots']),
      requiredPassives: _codeList(json['required_passives']),
      requiredEffects: _codeList(json['required_effects']),
      requiredCharacter: json['required_character']?.toString() ?? '',
      extraConditions: json['extra_conditions'] is List
          ? (json['extra_conditions'] as List)
              .whereType<Map<String, dynamic>>()
              .map(JourneyBuildCondition.fromJson)
              .toList(growable: false)
          : const <JourneyBuildCondition>[],
      achievementCode: json['achievement_code']?.toString() ?? '',
      meritReward: (json['merit_reward'] as num?)?.toInt() ?? 0,
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
      enabled: json['enabled'] as bool? ?? true,
    );
  }
}

/// 条件阈值解析：jsonb 数值可能是 num 或数字字符串，兼容两者；非数字归零。
int _conditionValue(dynamic raw) {
  if (raw is num) return raw.toInt();
  return int.tryParse(raw?.toString() ?? '') ?? 0;
}

/// 编码数组解析：远端 jsonb/text[] 与内置兜底均按 List 处理，结构异常返回空。
List<String> _codeList(dynamic raw) => raw is List
    ? raw.map((e) => e.toString()).toList(growable: false)
    : const <String>[];
