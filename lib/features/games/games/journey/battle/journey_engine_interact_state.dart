part of 'journey_flame_game.dart';

/// 参照物运行时状态与还魂/炼化标记：破坏进度、里程碑、命中豁免，
/// 以及单局还魂次数、炼化一次性标记与伤害倍率。
mixin JourneyInteractStateMixin {
  // ---- 参照物运行时状态（§7/§2）----
  /// 参照物破坏标记（下标对齐 runtime.mapObjects）。
  late List<bool> _mapObjDead;

  /// 可击破参照物剩余血量（仅 kind=breakable 且 hp>0 的行；
  /// 行 hp<=0 未入表=一击破坏）。
  final Map<int, double> _mapObjHp = <int, double>{};

  /// 已触发的里程碑参照物（同一参照物只报一次）。
  final Set<int> _milestoneHit = <int>{};

  /// 参照物按扇叶独立命中豁免（时长取 weapon.hit_cd）：
  /// 无豁免时高伤一帧即破坏，hp 配置失去「累积破坏」意义。
  final Map<int, List<double>> _mapObjHitCd = <int, List<double>>{};

  // ---- 还魂复活（§3）/ 宝箱炼化（§6）----
  /// 本局剩余还魂次数（还魂丹口径：功德直接购买，单局 1 次）。
  int revivesLeft = 1;

  /// 还魂确认弹窗占用标记（防 takeDamage 重入连弹）。
  bool _revivePending = false;

  /// 本局是否已炼化（宝箱流水线一次性；渲染变化由对局页承接）。
  bool evolved = false;

  /// 炼化伤害倍率（配方 evo_mult 后台可配，炼化时写入；
  /// 品阶刷新持续乘算，保证增幅不因升级刷新而丢失）。
  double evoMult = 1.6;

  /// 炼化确认弹窗占用标记。
  bool _alchemyPending = false;

}
