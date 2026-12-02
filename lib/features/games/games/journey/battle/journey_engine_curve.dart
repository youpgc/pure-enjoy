part of 'journey_flame_game.dart';

/// 局内强度乘区与难度曲线参数：时间斜率与关卡乘区分离，难号只在关卡项
/// 计入一次；基础曲线钳到统一上限，避免长时对局数值无界增长。幻影试炼的
/// 场次倍率与周目系数是独立叠加层，在钳制上限之上另计，保证高周目递增。
extension JourneyCurve on JourneyFlameGame {
  double get buffMult {
    final base = (1.0 + (_elapsed / 60.0) * buffTimeSlope) * levelMult;
    // 幻影试炼：场次倍率与周目系数并入强度（难度随场次/周目递增）。
    final scaled = _isPhantom(this)
        ? base * (phantomStage?.buffMult ?? 1.0) * phantomCycleFactor
        : base;
    return math.min(scaled, buffMultCap);
  }

  /// 关卡难度乘区：difficulty 由关卡配置驱动，每点系数由全局参数驱动。
  double get levelMult => 1.0 + level.difficulty * buffLevelMult;

  /// 局内强度每分钟增长斜率（后台列，缺省走内置兜底）。
  double get buffTimeSlope =>
      config?.buffTimeSlope ?? kJourneyBuffTimeSlope;

  /// 每点关卡难度的乘区增量。
  double get buffLevelMult =>
      config?.buffLevelMult ?? kJourneyBuffLevelMult;

  /// 生效强度乘区上限。基础曲线用统一上限；幻影试炼的场次倍率与周目系数
  /// 属于独立叠加层，不占用基础曲线的上限预算——否则高周目或后期场次会
  /// 被钳到同一上限，出现「难度配置上涨但强度不再递增」的断层。
  double get buffMultCap {
    final base = config?.buffMultCap ?? kJourneyBuffMultCap;
    if (!_isPhantom(this)) return base;
    return base * (phantomStage?.buffMult ?? 1.0) * phantomCycleFactor;
  }

  /// 怪物最终移速上限（px/s）。
  double get monsterSpeedCap =>
      config?.monsterSpeedCap ?? kJourneyMonsterSpeedCap;

  /// 妖王血量乘区：只随局内时间增长，不含关卡难度项。
  /// 幻影试炼额外叠场次强度与周目系数（强度随周目递增，重复挑战更难）。
  double get bossHpBuffMult {
    final base = 1.0 + (_elapsed / 60.0) * buffTimeSlope * bossHpTimeK;
    return _isPhantom(this)
        ? base * (phantomStage?.buffMult ?? 1.0) * phantomCycleFactor
        : base;
  }

  /// 妖王血量时间项系数（后台列，缺省走内置兜底）。
  double get bossHpTimeK => config?.bossHpTimeK ?? kJourneyBossHpTimeK;

  /// 妖王接触伤害的玩家等级成长系数（后台列，缺省走内置兜底）。
  double get bossDamageLvK => config?.bossDamageLvK ?? kJourneyBossDamageLvK;
}

/// 怪物生成时统一钳制生效乘区：波次倍率、妖王阶段倍率等叠加源都不得
/// 突破全局上限，怪物血量/速度/接触伤害共用同一基数。
double clampJourneyBuff(JourneyFlameGame game, double raw) =>
    math.min(raw, game.buffMultCap);

/// 钳制后的怪物移速：能力倍率计入后仍受全局上限约束；妖王冲撞爆发
/// 以该值为基数按比例放大，不再叠加无界的乘区结果。
double cappedMonsterSpeed(JourneyMonsterComponent monster) => math.min(
      monster._speed * monster._speedMult,
      monster.game.monsterSpeedCap,
    );

/// 怪物血量等级成长乘区（生成时一次结算）：
/// - 妖王：时间项乘区 ×(1+(等级−1)×boss_hp_lv_k)，保持唯一操作挑战；
///   bossLvHpTerm=false 时不叠等级项（妖潮妖王走波次项 hpBuffMult
///   对标玩家 DPS 成长——等级项与波次项双叠会把终盘妖王血量推到
///   基础值 150 倍以上，与「可操作击杀」目标相悖）；
/// - 精英：只走乘区，完全不跟玩家等级——能力上升后精英始终可被
///   一套连招秒杀，秒杀爽感锚点；
/// - 普通怪：乘区 ×(1+(等级−1)×monster_lv_k)，避免后期普怪血量停滞
///   （普怪退场前的过渡期仍有成长感）。
/// 等级项系数为 0 时完全还原旧口径（灰度回滚位）。
double journeyMonsterHpMult(
  JourneyFlameGame game,
  JourneyMonsterModel model, {
  required double buffMult,
  double? hpBuffMult,
  bool bossLvHpTerm = true,
}) {
  final base = clampJourneyBuff(game, hpBuffMult ?? buffMult);
  final lv = game._charLv;
  if (model.isBoss) {
    if (!bossLvHpTerm) return base;
    final k = game.config?.bossHpLvK ?? kJourneyBossHpLvK;
    return base * (1 + (lv - 1) * k);
  }
  if (model.isElite) return base;
  final k = game.config?.monsterLvK ?? kJourneyMonsterLvK;
  return base * (1 + (lv - 1) * k);
}

/// 钳制后的缓速移速（收招/归位）：保持原有 0.4 倍关系，仅加上限。
double cappedMonsterSlowSpeed(JourneyMonsterComponent monster) => math.min(
      monster._speed * 0.4,
      monster.game.monsterSpeedCap,
    );
