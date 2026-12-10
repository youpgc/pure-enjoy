part of 'journey_models.dart';

/// 怪物（journey_monsters 行）
class JourneyMonsterModel {
  final String code;
  final String name;
  final String aiTier; // normal / elite / boss
  final int baseHp;
  final double baseSpeed;
  final int contactDamage;
  final double sizeScale;
  final int expDrop;
  final int meritDrop;

  /// 妖王能力（西游记背景扩展；空=无特殊能力，后台怪物页签可配）：
  /// 原有：unmovable/swift_wind/roc_speed/samadhi_fire/bone_split/gourd_pull/
  /// iron_horn/spider_web/blood_frenzy/poison_mist；
  /// 新增：inner_core/fake_body/water_prison/five_thunder/ice_seal/mirror/
  /// root_bind/golden_bag/devour/three_bells/spear_thrust/earth_trap/
  /// plum_flower/nine_seize/ice_charge/moon_guard/tiger_pounce/black_wind/
  /// deer_belly/ram_oil；
  /// 稀有扩展：sleeve_cosmos/heavenly_eye/banana_storm/five_mountain/
  /// golden_bell/silk_fate/trunk_coil/swallow_sky/pure_dew/lotus_guard/
  /// ghost_fog/divine_fire，另有 shield_break/execute。
  final String abilityKey;

  /// 能力键列表（journey_monster_abilities 承载；空=沿用单值 abilityKey）。
  /// 新表有行时按 slot 升序填入，构建时已过滤 enabled=false 的行。
  final List<String> abilityKeys;

  /// 新表是否有该妖王的能力行（即使全部关闭也为 true）。
  /// 用于区分「未配置，回落主表单值」与「配置了但全部关闭，确实无能力」。
  final bool hasAbilityRows;

  /// 出身类型（journey_monsters.origin_type）：原本来历，单值固定。
  final String originType;

  /// 形态类型（journey_monsters.manifest_type）：当前呈现身份。
  final String manifestType;

  /// 原著称谓（journey_monsters.figure_title），后台可改。
  final String figureTitle;

  const JourneyMonsterModel({
    required this.code,
    required this.name,
    required this.aiTier,
    required this.baseHp,
    required this.baseSpeed,
    required this.contactDamage,
    this.sizeScale = 1,
    this.expDrop = 5,
    this.meritDrop = 0,
    this.abilityKey = '',
    this.abilityKeys = const <String>[],
    this.hasAbilityRows = false,
    this.originType = 'yao',
    this.manifestType = 'yao',
    this.figureTitle = '',
  });

  factory JourneyMonsterModel.fromJson(Map<String, dynamic> json) {
    final code = json['code'] as String? ?? '';
    final fallback = kJourneyFigureTypeFallback[code];
    return JourneyMonsterModel(
      code: code,
      name: json['name'] as String? ?? '',
      aiTier: json['ai_tier'] as String? ?? 'normal',
      baseHp: (json['base_hp'] as num?)?.toInt() ?? 10,
      baseSpeed: (json['base_speed'] as num?)?.toDouble() ?? 60,
      contactDamage: (json['contact_damage'] as num?)?.toInt() ?? 5,
      sizeScale: (json['size_scale'] as num?)?.toDouble() ?? 1,
      expDrop: (json['exp_drop'] as num?)?.toInt() ?? 5,
      meritDrop: (json['merit_drop'] as num?)?.toInt() ?? 0,
      abilityKey: json['ability_key'] as String? ?? '',
      originType: json['origin_type'] as String? ?? fallback?.origin ?? 'yao',
      manifestType: json['manifest_type'] as String? ?? fallback?.manifest ?? 'yao',
      figureTitle: json['figure_title'] as String? ?? fallback?.title ?? '',
    );
  }

  bool get isBoss => aiTier == 'boss';
  bool get isElite => aiTier == 'elite';

  /// 生效能力键集合：新表有行时以其为准（即使全部关闭也返回空，不回落
  /// 主表单值，否则后台的关闭开关会失效）；无行才回落单值 abilityKey。
  List<String> get effectiveAbilityKeys => hasAbilityRows
      ? abilityKeys
      : (abilityKey.isEmpty ? const <String>[] : <String>[abilityKey]);

  /// 是否持有指定能力（覆盖所有按单值 abilityKey 判定的旧调用点）。
  bool hasAbility(String key) => effectiveAbilityKeys.contains(key);

  JourneyMonsterModel withAbilityKeys(List<String> keys) => JourneyMonsterModel(
        code: code,
        name: name,
        aiTier: aiTier,
        baseHp: baseHp,
        baseSpeed: baseSpeed,
        contactDamage: contactDamage,
        sizeScale: sizeScale,
        expDrop: expDrop,
        meritDrop: meritDrop,
        abilityKey: abilityKey,
        // 后台重复配置同一能力键时去重，避免同帧重复派发。
        abilityKeys: keys.toSet().toList(),
        hasAbilityRows: true,
        originType: originType,
        manifestType: manifestType,
        figureTitle: figureTitle,
      );
}

/// 妖王能力行（journey_monster_abilities）：一妖多能力的承载行。
class JourneyMonsterAbilityModel {
  final String id;
  final String monsterId;
  final int slot;
  final String abilityKey;
  final bool enabled;

  const JourneyMonsterAbilityModel({
    required this.id,
    required this.monsterId,
    required this.slot,
    required this.abilityKey,
    this.enabled = true,
  });

  factory JourneyMonsterAbilityModel.fromJson(Map<String, dynamic> json) {
    return JourneyMonsterAbilityModel(
      id: json['id'] as String? ?? '',
      monsterId: json['monster_id'] as String? ?? '',
      slot: (json['slot'] as num?)?.toInt() ?? 0,
      abilityKey: json['ability_key'] as String? ?? '',
      enabled: json['enabled'] as bool? ?? true,
    );
  }
}

/// 同关逐战妖王编排（journey_level_boss_fights）：一行一场。
class JourneyLevelBossFightModel {
  final String id;
  final String levelId;
  final int fightNo;
  final String bossCode;
  final String note;

  const JourneyLevelBossFightModel({
    required this.id,
    required this.levelId,
    required this.fightNo,
    required this.bossCode,
    this.note = '',
  });

  factory JourneyLevelBossFightModel.fromJson(Map<String, dynamic> json) {
    return JourneyLevelBossFightModel(
      id: json['id'] as String? ?? '',
      levelId: json['level_id'] as String? ?? '',
      fightNo: (json['fight_no'] as num?)?.toInt() ?? 1,
      bossCode: json['boss_code'] as String? ?? '',
      note: json['note'] as String? ?? '',
    );
  }
}

/// 每日游历地图（journey_daily_maps 行）：运营后台可配的地图列表，
/// 用户每日任选其一进入（每日一次，进入即计次）。
class JourneyDailyMapModel {
  final String code;
  final String name;
  final String themeColor; // hex（#RRGGBB），驱动地图渲染
  final int milestoneLi; // 里程碑里数（进关播报）
  final String desc;

  /// 按图怪物池（journey_daily_maps.monster_pool，逗号分隔怪 code；
  /// 空=引擎内置全怪池兜底）。App 拆分后过滤刷怪池。
  final List<String> monsterPool;

  const JourneyDailyMapModel({
    required this.code,
    required this.name,
    this.themeColor = '#E8C470',
    this.milestoneLi = 800,
    this.desc = '',
    this.monsterPool = const <String>[],
  });

  factory JourneyDailyMapModel.fromJson(Map<String, dynamic> json) {
    return JourneyDailyMapModel(
      code: json['code'] as String? ?? '',
      name: json['name'] as String? ?? '',
      themeColor: json['theme_color'] as String? ?? '#E8C470',
      milestoneLi: (json['milestone_li'] as num?)?.toInt() ?? 800,
      desc: json['description'] as String? ?? '',
      monsterPool: ((json['monster_pool'] as String?) ?? '')
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList(),
    );
  }
}

/// 幻影试炼场次（journey_phantom_stages 行，tier=1..11）：
/// 独立模式配置：进场自选、属性提升、护卫与补充、强度与奖励逐场可配。
class JourneyPhantomStageModel {
  final String code;
  final String name;
  final String description;
  final int tier;
  final String phantomCode;
  final bool enabled;

  /// 护卫怪池（逗号分隔 code；空=引擎全怪池兜底）。
  final List<String> monsterPool;
  final int guardCount;
  final int guardEliteCount;

  /// 护卫全灭后可重召次数上限（0=不重召）、每次数量、间隔秒。
  final int guardRecallCount;
  final int guardRecallSize;
  final double guardRecallCdSec;

  /// 进场属性提升幅度（作用在生命/护甲/攻击/增伤）。
  final double attrBoostPct;

  /// 进场自选数量：维度槽最多可选几件、法宝可选几件。
  final int slotPickCount;
  final int weaponPickCount;

  /// 进场选卡次数预算：null=配置缺失，按入场等级兜底；0=明确不分配。
  final int? slotCardCount;

  /// 基础属性卡预算：null=配置缺失，按入场等级与其余预算推算；0=明确不分配。
  final int? baseCardCount;

  /// 维度槽生效预算。
  int slotCardBudget(int entryLevel) =>
      slotCardCount ?? (entryLevel < 1 ? 1 : entryLevel);

  /// 基础属性生效预算：配置缺失时取等级扣掉维度槽与法宝后的余量。
  int baseCardBudget(int entryLevel, int slotBudget) {
    final configured = baseCardCount;
    if (configured != null) return configured;
    final remain = entryLevel - slotBudget - weaponPickCount;
    return remain > 0 ? remain : 0;
  }

  /// 难度系数与强度倍率（随周目递增由引擎叠加）。
  final int difficulty;
  final double buffMult;

  final int rewardMerit;
  final int rewardTalent;
  final String achievementCode;

  const JourneyPhantomStageModel({
    required this.code,
    required this.name,
    this.description = '',
    required this.tier,
    required this.phantomCode,
    this.enabled = true,
    this.monsterPool = const <String>[],
    this.guardCount = 10,
    this.guardEliteCount = 0,
    this.guardRecallCount = 0,
    this.guardRecallSize = 10,
    this.guardRecallCdSec = 2,
    this.attrBoostPct = 0,
    this.slotPickCount = 0,
    this.weaponPickCount = 0,
    this.slotCardCount,
    this.baseCardCount,
    this.difficulty = 1,
    this.buffMult = 1,
    this.rewardMerit = 0,
    this.rewardTalent = 0,
    this.achievementCode = '',
  });

  factory JourneyPhantomStageModel.fromJson(Map<String, dynamic> json) {
    return JourneyPhantomStageModel(
      code: json['code'] as String? ?? '',
      name: json['name'] as String? ?? '',
      description: json['description'] as String? ?? '',
      tier: (json['tier'] as num?)?.toInt() ?? 0,
      phantomCode: json['phantom_code'] as String? ?? '',
      enabled: json['enabled'] as bool? ?? true,
      monsterPool: ((json['monster_pool'] as String?) ?? '')
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList(),
      guardCount: (json['guard_count'] as num?)?.toInt() ?? 10,
      guardEliteCount: (json['guard_elite_count'] as num?)?.toInt() ?? 0,
      guardRecallCount: (json['guard_recall_count'] as num?)?.toInt() ?? 0,
      guardRecallSize: (json['guard_recall_size'] as num?)?.toInt() ?? 10,
      guardRecallCdSec: (json['guard_recall_cd_sec'] as num?)?.toDouble() ?? 2,
      attrBoostPct: (json['attr_boost_pct'] as num?)?.toDouble() ?? 0,
      slotPickCount: (json['slot_pick_count'] as num?)?.toInt() ?? 0,
      weaponPickCount: (json['weapon_pick_count'] as num?)?.toInt() ?? 0,
      slotCardCount: json.containsKey('slot_card_count')
          ? (json['slot_card_count'] as num?)?.toInt()
          : null,
      baseCardCount: json.containsKey('base_card_count')
          ? (json['base_card_count'] as num?)?.toInt()
          : null,
      difficulty: (json['difficulty'] as num?)?.toInt() ?? 1,
      buffMult: (json['buff_mult'] as num?)?.toDouble() ?? 1,
      rewardMerit: (json['reward_merit'] as num?)?.toInt() ?? 0,
      rewardTalent: (json['reward_talent'] as num?)?.toInt() ?? 0,
      achievementCode: json['achievement_code'] as String? ?? '',
    );
  }
}
