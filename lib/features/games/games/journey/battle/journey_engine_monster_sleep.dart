part of 'journey_flame_game.dart';

/// 远怪挂摘休眠：把远离玩家的怪从组件树摘下，只保留 monsters 列表中的
/// 数据与状态。小地图/舆图/波次/门控都读列表而非组件树，故标记与除尽判定
/// 不受影响；省下的是 Flame 对远怪每帧的 update/render 遍历。
///
/// 半径口径：离屏冻结距离（monster.freeze_dist）内照常更新；超出摘除半径
/// （freeze_dist + detach_pad）才摘下；回到挂回半径（freeze_dist -
/// attach_pad）内再挂回。两半径之间留迟滞带，避免玩家在边界往返时反复
/// 摘挂。妖王/假身/寻猎怪由 canSleepCull 豁免：不再摘除，已在树外的
/// 立即挂回——它们靠 update 推进接战，留在树外仍被波次除尽判定计为存活，
/// 会让追猎波次永不推进。

/// 摘除偏移：在冻结距离之外再留一段，保证怪先冻结、后摘除。
const double kJourneyMonsterDetachPad = 300.0;

/// 挂回收敛偏移：比冻结距离更近才挂回，形成迟滞带。
const double kJourneyMonsterAttachPad = 150.0;

/// 单帧摘挂预算：大批量刚铺场时把 add/remove 摊到多帧，避免帧尖峰。
const int kJourneyMonsterSleepBudget = 24;

/// 每帧调度：先按迟滞判定意图，再对意图变化的怪执行 add/remove。
/// [game._monsterSleepTimer] 降频到 0.2 秒一次，距离判断本身很轻，
/// 真正的开销在挂载变更，降频可摊平开局铺场与批量刷怪的摘挂峰值。
void tickMonsterSleep(JourneyFlameGame game, double dt) {
  game._monsterSleepTimer -= dt;
  if (game._monsterSleepTimer > 0) return;
  game._monsterSleepTimer = 0.2;

  final freeze = game.battleNum('monster', 'freeze_dist', 1400);
  final detachRadius = freeze + kJourneyMonsterDetachPad;
  final attachRadius = math.max(0.0, freeze - kJourneyMonsterAttachPad);
  final detachSq = detachRadius * detachRadius;
  final attachSq = attachRadius * attachRadius;
  final pos = game.player.position;
  var budget = kJourneyMonsterSleepBudget;

  // 豁免怪必须常驻组件树：寻猎仅在残怪很少时激活，数量受能力上限约束，
  // 不占摘挂预算，优先无条件挂回。
  for (final m in game.monsters) {
    if (m.isDead || m.worldAttached || m.canSleepCull) continue;
    m.worldAttached = true;
    game.world.add(m);
  }

  // 可休眠怪按距离给出摘挂意图：近怪优先挂回，远怪优先摘除，
  // 让预算内的每一次变更都优先服务当前接战范围。
  final attachQueue = <(JourneyMonsterComponent, double)>[];
  final detachQueue = <(JourneyMonsterComponent, double)>[];
  for (final m in game.monsters) {
    if (m.isDead || !m.canSleepCull) continue;
    final dx = m.position.x - pos.x;
    final dy = m.position.y - pos.y;
    final dSq = dx * dx + dy * dy;
    if (m.worldAttached) {
      if (dSq > detachSq) detachQueue.add((m, dSq));
    } else if (dSq < attachSq) {
      attachQueue.add((m, dSq));
    }
  }
  attachQueue.sort((a, b) => a.$2.compareTo(b.$2));
  detachQueue.sort((a, b) => b.$2.compareTo(a.$2));

  for (final e in attachQueue) {
    if (budget <= 0) return;
    e.$1.worldAttached = true;
    game.world.add(e.$1);
    budget--;
  }
  for (final e in detachQueue) {
    if (budget <= 0) return;
    e.$1.worldAttached = false;
    e.$1.removeFromParent();
    budget--;
  }
}
