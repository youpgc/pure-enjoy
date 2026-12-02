part of 'journey_models.dart';

/// 无尽妖潮波次（journey_endless_waves 行，上限 99）：后台可配的独立
/// 波次表——boss_count>0 即妖王波（妖王种类引擎随机），普通怪按 count
/// 分批刷怪、monster_code 指定普通段/护卫怪种（留空=分阶随机池）；
/// elite_count 指定本波末尾的精英只数（0=引擎按波号公式兜底）；
/// boss_count 指定妖潮期本波妖王配额（0=引擎按全局公式兜底）；
/// buff_mult 覆盖内置增强曲线；未配置的波回落内置公式。
class JourneyEndlessWaveModel {
  final int waveNo;
  final String monsterCode;
  final int count;
  final double buffMult;
  final int eliteCount;

  /// 本波妖王配额（妖潮期生效；0=按全局基数+递增公式兜底，≤10）。
  final int bossCount;

  const JourneyEndlessWaveModel({
    required this.waveNo,
    required this.monsterCode,
    this.count = 10,
    this.buffMult = 1,
    this.eliteCount = 0,
    this.bossCount = 0,
  });

  factory JourneyEndlessWaveModel.fromJson(Map<String, dynamic> json) {
    return JourneyEndlessWaveModel(
      waveNo: (json['wave_no'] as num?)?.toInt() ?? 0,
      monsterCode: json['monster_code'] as String? ?? '',
      count: (json['count'] as num?)?.toInt() ?? 10,
      buffMult: (json['buff_mult'] as num?)?.toDouble() ?? 1,
      eliteCount: (json['elite_count'] as num?)?.toInt() ?? 0,
      bossCount: (json['boss_count'] as num?)?.toInt() ?? 0,
    );
  }
}

/// 武器维度槽定义（journey_weapon_slots 行）：6 主动槽=维度槽（非 6 件
/// 武器）——初始武器占 1 特效槽，空槽由三选一「习得」卡填入新维度，
/// 已入槽维度可升级至上限；每级效果与上限由运营配置。
class JourneySlotDefModel {
  final String code;
  final String name;
  final String kind; // attribute / effect
  final String effectPerLevel;
  final int maxLevel;

  /// 每级数值（value_per_level 列；0=未配置走引擎内置兜底）。
  final double valuePerLevel;

  /// 1级初始值（base_value 列；0=回落原1级基准，与每级增量独立）。
  final double baseValue;

  /// 周期触发秒数（period_sec 列；仅回元/护体等周期槽使用，0=回落引擎兜底）。
  final double periodSec;

  const JourneySlotDefModel({
    required this.code,
    required this.name,
    required this.kind,
    required this.effectPerLevel,
    required this.maxLevel,
    this.valuePerLevel = 0,
    this.baseValue = 0,
    this.periodSec = 0,
  });

  factory JourneySlotDefModel.fromJson(Map<String, dynamic> json) {
    return JourneySlotDefModel(
      code: json['code'] as String? ?? '',
      name: json['name'] as String? ?? '',
      kind: json['kind'] as String? ?? 'effect',
      effectPerLevel: json['effect_per_level'] as String? ?? '',
      maxLevel: (json['max_level'] as num?)?.toInt() ?? 3,
      valuePerLevel: (json['value_per_level'] as num?)?.toDouble() ?? 0,
      baseValue: (json['base_value'] as num?)?.toDouble() ?? 0,
      periodSec: (json['period_sec'] as num?)?.toDouble() ?? 0,
    );
  }
}

/// 三选一基础值成长卡（journey_upgrade_cards）：伏魔真力/筋斗云气/
/// 蟠桃益气/木灵回春/紫金磁引五张常驻成长项。名称、每级数值、是否入池
/// 均后台可配；展示文案由引擎按 code + 数值生成，避免文案与数值两处脱节。
/// 抽卡权重只在四类之间配置（economy 组 choice_weight_*），类内均匀随机。
/// 远端表未就绪时回落内置种子。
class JourneyUpgradeCardModel {
  final String code;
  final String name;
  final double value;
  final bool enabled;
  final int sortOrder;

  const JourneyUpgradeCardModel({
    required this.code,
    required this.name,
    required this.value,
    this.enabled = true,
    this.sortOrder = 0,
  });

  factory JourneyUpgradeCardModel.fromJson(Map<String, dynamic> json) {
    return JourneyUpgradeCardModel(
      code: json['code'] as String? ?? '',
      name: json['name'] as String? ?? '',
      value: (json['value'] as num?)?.toDouble() ?? 0,
      enabled: json['enabled'] as bool? ?? true,
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
    );
  }
}
