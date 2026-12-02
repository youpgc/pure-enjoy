part of 'journey_models.dart';

/// 区域（关卡分组；远端 38 章段，boss_code=本段妖王驱动妖王战）
class JourneyRegionModel {
  final String code;
  final String name;
  final int seq;
  final String themeColor;

  /// 本章段妖王编码（NULL=叙事段无妖王战）；App 优先用它驱动妖王，
  /// 为空时回落引擎内置映射。
  final String? bossCode;

  const JourneyRegionModel({
    required this.code,
    required this.name,
    required this.seq,
    required this.themeColor,
    this.bossCode,
  });

  factory JourneyRegionModel.fromJson(Map<String, dynamic> json) {
    return JourneyRegionModel(
      code: json['code'] as String? ?? '',
      name: json['name'] as String? ?? '',
      seq: (json['seq'] as num?)?.toInt() ?? 0,
      themeColor: json['theme_color'] as String? ?? '#E8C470',
      bossCode: json['boss_code'] as String?,
    );
  }
}

/// 关卡（一关=一难；远端行=game_levels，西行属性在 journey_levels 子表）
class JourneyLevelModel {
  /// 远端行 id（game_levels.id）：按需拉取该关的波次/热区/参照物配置；
  /// 内置兜底关卡无 id（空串→引擎走兜底刷怪）。
  final String id;
  final int levelNo;
  final String title;
  final String regionCode;
  final String kind;

  /// 本关妖王编码（journey_levels.boss_code；NULL/空=沿用本段区域妖王）。
  /// 车迟国三关借此各挂虎力/鹿力/羊力，实现原著三场斗法。
  final String? bossCode;

  /// 幻影试炼场次 code（journey_phantom_stages.code）；虚拟关借此回查
  /// 场次配置（奖励/强度/护卫/gate）。仅 kind='phantom' 时有值。
  final String? phantomStageCode;

  /// 幻影试炼当前周目（从 1 起）：引擎按此叠加强度，结算按此叠奖励。
  final int phantomCycle;

  final int bossFights;
  final int durationTargetSec;
  final int suggestPower;
  final int firstClearMerit;

  /// 难度系数（game_levels.difficulty，后台可调）：怪物属性乘区数据源；
  /// 远端缺省回落难号。
  final int difficulty;

  const JourneyLevelModel({
    this.id = '',
    required this.levelNo,
    required this.title,
    required this.regionCode,
    this.kind = 'battle',
    this.bossCode,
    this.phantomStageCode,
    this.phantomCycle = 1,
    this.bossFights = 1,
    this.durationTargetSec = 600,
    this.suggestPower = 0,
    this.firstClearMerit = 0,
    int? difficulty,
  }) : difficulty = difficulty ?? levelNo;

  factory JourneyLevelModel.fromJson(Map<String, dynamic> json) {
    final levelNo = (json['level_no'] as num?)?.toInt() ?? 0;
    return JourneyLevelModel(
      id: json['id'] as String? ?? '',
      levelNo: levelNo,
      // 远端 game_levels 列名=name，seed 键=title，双源兼容
      title: json['title'] as String? ?? json['name'] as String? ?? '',
      regionCode: json['region_code'] as String? ?? '',
      kind: json['level_kind'] as String? ?? 'battle',
      bossCode: json['boss_code'] as String?,
      phantomStageCode: json['phantom_stage_code'] as String?,
      phantomCycle: (json['phantom_cycle'] as num?)?.toInt() ?? 1,
      bossFights: (json['boss_fights'] as num?)?.toInt() ?? 1,
      durationTargetSec: (json['duration_target_sec'] as num?)?.toInt() ?? 600,
      suggestPower: (json['suggest_power'] as num?)?.toInt() ?? 0,
      firstClearMerit: (json['first_clear_merit'] as num?)?.toInt() ?? 0,
      difficulty: (json['difficulty'] as num?)?.toInt(),
    );
  }

  bool get isStory => kind == 'story';
}

/// 法宝（主动/被动/特效三分类共用主表）
class JourneyWeaponModel {
  final String code;
  final String name;
  final String category; // active / passive / effect
  final String attackKind;
  final String desc;

  // 主动法宝初始环绕参数（后台 journey_weapons 可配；0/空=未配置走引擎兜底）
  final double orbitSpeed; // 转速基准（rad/s）
  final double innerRadius; // 环带内缘
  final double outerRadius; // 臂长（环带外缘）
  final double bladeWidth; // 臂宽（扇叶宽度基准）
  final double baseDamage; // 基础伤害（分级表缺失时兜底）
  final String starterEffect; // 初始特效槽 code（pierce/knockback/burn/lifesteal）

  // 非常规形态的基础参数（journey_weapons 可配；0=未配置走引擎兜底）
  final double baseIntervalMs; // 发射/投掷/扫击周期兜底（projectile/boomerang/beam）
  final double projectileSpeed; // 弹体飞行速度（projectile/boomerang）
  final int pierce; // 穿透个数（projectile）
  final double aoeRadius; // 领域/光束半径（aura/beam/magnet）
  final double rangePx; // 最大射程（projectile/boomerang/beam）

  /// 归属角色（空=通用法宝；非空=跟随该角色解锁，角色未解锁不可解锁）
  final String characterCode;

  /// 出处（非取经角色的法宝来源，如 哪吒/太上老君；纯展示不影响解锁）
  final String ownerName;

  const JourneyWeaponModel({
    required this.code,
    required this.name,
    required this.category,
    required this.attackKind,
    required this.desc,
    this.orbitSpeed = 0,
    this.innerRadius = 0,
    this.outerRadius = 0,
    this.bladeWidth = 0,
    this.baseDamage = 0,
    this.starterEffect = '',
    this.baseIntervalMs = 0,
    this.projectileSpeed = 0,
    this.pierce = 0,
    this.aoeRadius = 0,
    this.rangePx = 0,
    this.characterCode = '',
    this.ownerName = '',
  });

  factory JourneyWeaponModel.fromJson(Map<String, dynamic> json) {
    return JourneyWeaponModel(
      code: json['code'] as String? ?? '',
      name: json['name'] as String? ?? '',
      category: json['category'] as String? ?? 'active',
      attackKind: json['attack_kind'] as String? ?? '',
      desc: json['description'] as String? ?? '',
      orbitSpeed: (json['orbit_speed'] as num?)?.toDouble() ?? 0,
      innerRadius: (json['inner_radius'] as num?)?.toDouble() ?? 0,
      outerRadius: (json['outer_radius'] as num?)?.toDouble() ?? 0,
      bladeWidth: (json['blade_width'] as num?)?.toDouble() ?? 0,
      baseDamage: (json['base_damage'] as num?)?.toDouble() ?? 0,
      starterEffect: json['starter_effect'] as String? ?? '',
      baseIntervalMs: (json['base_interval_ms'] as num?)?.toDouble() ?? 0,
      projectileSpeed: (json['projectile_speed'] as num?)?.toDouble() ?? 0,
      pierce: (json['pierce'] as num?)?.toInt() ?? 0,
      aoeRadius: (json['aoe_radius'] as num?)?.toDouble() ?? 0,
      rangePx: (json['range_px'] as num?)?.toDouble() ?? 0,
      characterCode: json['character_code'] as String? ?? '',
      ownerName: json['owner_name'] as String? ?? '',
    );
  }

  bool get isActive => category == 'active';
  bool get isPassive => category == 'passive';
  bool get isEffect => category == 'effect';
}

/// 法宝数值参数（journey_weapon_params 行）：code=参数语义键（引擎逻辑
/// 判断用，如 move/hp/period），value_num=数值；后台独立页签可配，
/// 引擎按法宝 code+参数 code 读取，行缺失回落内置兜底。
class JourneyWeaponParamModel {
  final String weaponCode;
  final String code;
  final double value;

  const JourneyWeaponParamModel({
    required this.weaponCode,
    required this.code,
    required this.value,
  });

  factory JourneyWeaponParamModel.fromJson(Map<String, dynamic> json) {
    return JourneyWeaponParamModel(
      weaponCode: json['weapon_code'] as String? ?? '',
      code: json['code'] as String? ?? '',
      value: (json['value_num'] as num?)?.toDouble() ?? 0,
    );
  }
}
