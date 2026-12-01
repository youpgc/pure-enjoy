part of 'journey_flame_game.dart';

/// 超音速维度槽：把静态移速相对基准的超出量折算成增伤，不改变移速本身，
/// 避免与腾云/筋斗云/升级卡等移速来源自循环。取数用静态移速（基础移速×
/// 有效移速乘区，不含减速与定身），使伤害在受控期间保持稳定、不随战斗抖动。
extension JourneySupersonic on JourneyFlameGame {
  /// 属性面板与结算快照共用的静态移速（px/s）：基础移速×有效移速乘区
  /// （移速乘区扣除负重惩罚），与超音速增伤取数同源；不含减速/定身等
  /// 瞬时状态。负重降速同步削弱超音速增伤，两槽机制相反天然互斥。
  double get displayMoveSpeed => baseSpeed * effectiveMoveSpeedAmp;

  /// 超音速增伤：并入伤害公式的增伤合计（加法项），环绕与并行弹道共用。
  /// 每档移速 = 超出基础移速多少 px/s 计一档，档数上限后台可配；
  /// 每级增伤读维度槽每级值，9 级满配时与背水战同一量级。
  double get supersonicAmp {
    final lv = slotLevel('supersonic');
    if (lv <= 0) return 0;
    final step = battleNum('weapon', 'supersonic_step_px', 30)
        .clamp(1.0, 10000.0);
    final cap = battleNum('weapon', 'supersonic_tier_cap', 10)
        .clamp(0.0, 1000.0);
    final tiers = ((displayMoveSpeed - baseSpeed) / step).clamp(0.0, cap);
    return linearSlotValue(
          'supersonic',
          lv,
          kJourneySupersonicAmpPerLv,
        ) *
        tiers;
  }
}
