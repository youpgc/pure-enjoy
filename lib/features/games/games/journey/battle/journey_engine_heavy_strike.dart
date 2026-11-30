part of 'journey_flame_game.dart';

/// 重击维度槽：降低环绕转速换取单次命中伤害。降速按乘区绝对值扣减，
/// 可与转速槽的乘区增量对冲；扣减后乘区不低于配置下限，避免武器停转。
extension JourneyHeavyStrike on JourneyFlameGame {
  /// 转速乘区扣减量：按等级×每级降速，钳到当前乘区与下限的差额。
  /// 与渲染推进、属性面板共用同一口径，避免展示转速与实际转速分叉。
  double get heavyStrikeSpinPenalty {
    final lv = slotLevel('heavy_strike');
    if (lv <= 0) return 0;
    final floor = battleNum('weapon', 'heavy_strike_spin_floor', 0.55)
        .clamp(0.0, 10.0);
    final raw = kJourneyHeavyStrikeSpinPenaltyPerLv * lv;
    return math.min(raw, math.max(0.0, spinAmp - floor));
  }

  /// 重击增伤：按等级读每级增伤，作为加法项并入伤害公式的增伤合计，
  /// 环绕命中与并行弹道共用。增伤与实际扣速绑定，按「实际扣减/满额扣减」
  /// 折算：调高转速下限压缩降速时增伤同步缩水，不出现零代价增伤。
  double get heavyStrikeAmp {
    final lv = slotLevel('heavy_strike');
    if (lv <= 0) return 0;
    final fullPenalty = kJourneyHeavyStrikeSpinPenaltyPerLv * lv;
    if (fullPenalty <= 0) return 0;
    return linearSlotValue('heavy_strike', lv, kJourneyHeavyStrikeAmpPerLv) *
        (heavyStrikeSpinPenalty / fullPenalty);
  }
}
