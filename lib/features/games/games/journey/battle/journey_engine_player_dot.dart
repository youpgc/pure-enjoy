part of 'journey_flame_game.dart';

/// 玩家持续伤害结算：妖王毒雾/灼烧等持续场按后台节拍逐跳扣血，
/// 并按来源给出可辨认的飘字反馈。禁疗不挡此类伤害。
extension JourneyPlayerDot on JourneyPlayerComponent {
  void settleSkillDot(double dt) {
    final dotTick =
        game.battleNum('boss', 'skill_dot_tick', 1.0).clamp(0.1, 60.0);
    if (skillDotRemain <= 0 || skillDotPerTick <= 0) return;

    _skillDotTimer += dt;
    if (_skillDotTimer < dotTick) return;
    _skillDotTimer -= dotTick;

    // 火系灼烧先过辟火罩的 DOT 减免，再走护盾与最终减伤区；
    // 毒雾/困形/绞杀等非火持续伤不减免。减免比例入槽时已钳 80%，此处不再重复钳。
    final tickDamage = skillDotIsFire
        ? skillDotPerTick * (1 - fireDotResist)
        : skillDotPerTick;
    final hpBefore = hp;
    // 反震与盾破震荡取减伤前原值，与火系直伤通道口径一致。
    takeDamage(tickDamage,
        rawAmount: skillDotPerTick,
        attacker: skillDotOwner,
        allowExecute: false);
    final lost = hpBefore - hp;
    // 按实际扣血出字：护盾全额抵扣时不误导；毒雾为绿色，其余持续场为朱砂，
    // 与接触伤害的通用红边反馈区分开。低伤害按 1 显示，不出现「-0」。
    if (lost > 0) {
      game.spawnFloatText(
        position + Vector2(0, -36),
        '${skillDotIsPoison ? '毒' : '持续'} -${lost < 1 ? 1 : lost.round()}',
        skillDotIsPoison ? JourneyTheme.debuffPoison : JourneyTheme.debuffDot,
      );
    }
  }
}
