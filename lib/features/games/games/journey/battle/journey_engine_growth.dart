part of 'journey_flame_game.dart';

/// 伤害公式（固定，全引擎同源）：
/// 基础值 = 角色基础攻击（journey_characters.base_attack）+ 等级攻击
/// + 攻击卡 + 法宝品阶伤害；
/// 增伤分两轨：武器增伤 = 攻击力%（天赋）+ 武器伤害%（伤害槽/境界/
/// 红孩儿光环/维度槽），只加成武器伤害；额外增伤 = 舍利子 + 紫金宝葫
/// 叠层 + 特殊能力窗口，对所有伤害通用。
/// 两轨加法合流、一次乘算不做乘法叠乘：单次武器命中 =
/// 基础值 ×(1+武器增伤+额外增伤)；
/// 绕开命中链的伤害（毒/灼烧/领域/反震/荆棘）= 各自基数 ×(1+额外增伤)，
/// 不吃武器增伤。暴击命中再 ×暴伤（独立判定机制）。
extension JourneyGrowth on JourneyFlameGame {
  /// 基础攻击加成合计（等级逐级 + 三选一攻击卡）。
  double get attackBonus => levelAttackTotal + cardAttackTotal;

  /// 基础值合计（不含任何百分比加成）。
  double get damageBaseValue =>
      ((weaponArm?.damage ?? weaponBaseDamage) +
          attackBonus +
          character.baseAttack) *
      phantomAttackFactor;

  /// 武器增伤合计：只加成武器伤害（环绕/弹道/触发法宝/参照物及其派生），
  /// 不作用于绕开命中链的毒/灼烧/领域/反震/荆棘。各来源加法合流：
  /// - attackAmp：攻击力%（天赋锐金/离火本源+化形，局外注入）；
  /// - damageAmp：武器伤害%（1.0 基准，伤害槽/境界/红孩儿/铁扇光环，钳 ≤+200%）；
  /// - 背水一战维度槽：随缺失生命档位提升，满级低血 +300%；
  /// - 超音速维度槽：按静态移速超出基准的档数提升，不改变移速本身；
  /// - 重击维度槽：降低环绕转速，等额并入单次命中增伤；
  /// - 负重维度槽：降低移速乘区，按实际扣速折算并入单次命中增伤。
  double get damageAmpTotal =>
      attackAmp +
      (damageAmp - 1.0).clamp(0.0, battleNum('damage', 'amp_cap', 2.0)) +
      desperationAmp +
      supersonicAmp +
      heavyStrikeAmp +
      burdenAmp;

  /// 额外增伤合计：对所有伤害通用（含绕开命中链的毒/灼烧/领域/反震/荆棘）。
  /// - 舍利子 extraAmp（入槽即生效）；
  /// - 紫金宝葫叠层 3%/层（jinjiao 特殊能力，击杀精英/妖王 +1 层）；
  /// - 三头六臂（nezha 特殊能力）增益窗口 +40%。
  /// 武器伤害同时吃武器增伤与额外增伤（两轨加法合流、一次乘算），
  /// 衍生伤害只吃此轨。
  double get extraAmpTotal =>
      (extraAmp +
              battleNum('ability', 'jinjiao_per_stack', 0.03) * _jinjiaoStacks +
              (_nezhaWindow > 0 ? battleNum('ability', 'nezha_amp', 0.4) : 0))
          .clamp(0.0, battleNum('damage', 'amp_cap', 2.0));

  /// 幻影试炼进场攻击倍率：成型后写入，按最终属性等比放大攻击基数，
  /// 面板基础攻击力与全部伤害口径同源同步，不占增伤轨避免双重放大。
  double get phantomAttackFactor => 1 + phantomAttackBoost;

  /// 单次命中基数 = 基础值 ×(1+武器增伤+额外增伤)，两轨加法合流一次
  /// 乘算，不做乘法叠乘。环绕命中、触发法宝、参照物扫掠与属性面板共用
  /// 此口径（火眼金睛对精英/妖王的条件增伤在 _hitMonster 内按基础值
  /// 加法叠加）。
  double get hitDamageBase =>
      damageBaseValue * (1 + damageAmpTotal + extraAmpTotal) *
      bossSkillDamageFactor;

  /// 额外增伤系数：绕开命中链的对怪伤害（灼烧/中毒/领域/反震/荆棘）
  /// 乘此系数，使额外增伤对所有伤害通用；武器伤害在 hitDamageBase
  /// 已吃 (1+额外增伤)，不再重复叠加。
  /// 系数在点燃/命中时固化，持续期内才入槽的被动法宝于下次续燃/命中生效，
  /// 与既有灼烧固化口径同源。
  double get extraAmpFactor => 1 + extraAmpTotal;

  /// 属性面板展示口径：最终角速度（含重击降速、嗜血低血加成与
  /// 5 圈/秒=10π 钳制，与环绕推进同源；不含限时增益窗口的临时转速）。
  double get displayAngularSpeed =>
      ((weaponArm?.speedBase ?? 0) *
              (spinAmp - heavyStrikeSpinPenalty + bloodlustAmp))
          .clamp(0.0, 10 * math.pi);

  /// 穿刺破甲比例：1 级初始值（未配回落 pierce_base）+ 每级增量
  /// （value_per_level 后台可配），钳 ≤ 上限。环绕命中与并行单位命中共用此口径。
  double get armorIgnoreRatio {
    final lv = slotLevel('pierce');
    if (lv <= 0) return 0.0;
    return slotValueAtLevel(
      'pierce',
      lv,
      kJourneyPierceIgnorePerLv,
      levelOneFallback:
          battleNum('weapon', 'pierce_base', kJourneyPierceBaseRatio),
    ).clamp(0.0, battleNum('weapon', 'pierce_cap', kJourneyPierceRatioCap));
  }
}
