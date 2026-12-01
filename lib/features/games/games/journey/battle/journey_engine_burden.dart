part of 'journey_flame_game.dart';

/// 负重维度槽：降低移速换取单次命中伤害。降速按乘区绝对值扣减，可与
/// 腾云/筋斗云/升级卡/角色光环的移速乘区增量对冲；扣减后乘区不低于配置下限。
/// 与超音速（高移速增伤）方向相反，两者在选卡池内互斥。
extension JourneyBurden on JourneyFlameGame {
  /// 移速乘区扣减量：按等级×每级降速，钳到当前乘区与下限的差额。
  /// 与玩家实际位移、属性面板、超音速取数共用同一口径，避免展示与结算分叉。
  double get burdenMoveSpeedPenalty {
    final lv = slotLevel('burden');
    if (lv <= 0) return 0;
    final floor = battleNum('weapon', 'burden_move_speed_floor', 0.35)
        .clamp(0.0, 10.0);
    final raw = kJourneyBurdenMoveSpeedPenaltyPerLv * lv;
    return math.min(raw, math.max(0.0, moveSpeedAmp - floor));
  }

  /// 有效移速乘区：移速乘区扣除负重惩罚，供玩家实际位移与 displayMoveSpeed
  /// 共用；取静态移速，不含减速/定身等瞬时状态。
  double get effectiveMoveSpeedAmp => moveSpeedAmp - burdenMoveSpeedPenalty;

  /// 负重增伤：按等级读每级增伤，作为加法项并入伤害公式的增伤合计，
  /// 环绕命中与并行弹道共用。增伤与实际扣速绑定，按「实际扣减/满额扣减」
  /// 折算：调高移速下限压缩降速时增伤同步缩水，不出现零代价增伤。
  double get burdenAmp {
    final lv = slotLevel('burden');
    if (lv <= 0) return 0;
    final fullPenalty = kJourneyBurdenMoveSpeedPenaltyPerLv * lv;
    if (fullPenalty <= 0) return 0;
    return linearSlotValue('burden', lv, kJourneyBurdenAmpPerLv) *
        (burdenMoveSpeedPenalty / fullPenalty);
  }
}
