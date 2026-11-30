part of 'journey_flame_game.dart';

/// 刷怪辅助工具：落点取样、模式判定、上限门控与每日密度档。

/// 全图均匀落点：在四边留白内的方形区域均匀取样，与玩家位置无关。
/// 留白走 journey_battle_params.endless.spawn_edge_margin（缺省 80）；
/// 消除「玩家环带 + 越界 clamp」把怪压到地图边缘的堆积。
Vector2 randomMapPosition(JourneyFlameGame game) {
  final size = game.worldSize;
  final margin =
      game.battleNum('endless', 'spawn_edge_margin', 80).clamp(0.0, size / 2 - 1);
  final span = size - 2 * margin;
  return Vector2(
    margin + game.rng.nextDouble() * span,
    margin + game.rng.nextDouble() * span,
  );
}

/// 玩家活动环带落点：半径 420~1200 随机方位，越界钳制到图内。
/// 供开局铺场与兜底刷怪使用（刻意围绕玩家，不走全图均匀）。
Vector2 _aroundPlayerPosition(JourneyFlameGame game) {
  final size = game.worldSize;
  final angle = game.rng.nextDouble() * math.pi * 2;
  final dist = 420.0 + game.rng.nextDouble() * 780.0;
  return Vector2(
    (game.player.position.x + math.cos(angle) * dist).clamp(80.0, size - 80),
    (game.player.position.y + math.sin(angle) * dist).clamp(80.0, size - 80),
  );
}

/// 虚拟关模式判定（kind 约定见 JourneyLevelModel；level_no=0 不落主线）。
bool _isEndless(JourneyFlameGame game) => game.level.kind == 'endless';
bool _isDaily(JourneyFlameGame game) => game.level.kind == 'daily';

/// 刷怪上限门控：
/// - 每日/无尽：地图固定，按全场存活数上限停刷；
/// - 关卡：大地图沿途冻结怪只留存不回收，若按全场数门控会被角落怪占满，
///   导致玩家当前位置停刷。改按玩家附近活跃怪实时计数，总量参数退化为
///   周边活跃数熔断值；不走网格快照，避免同帧批量刷怪突破局部上限。
bool spawnCapReached(JourneyFlameGame game) {
  if (_isEndless(game) || _isDaily(game)) {
    return game.monsters.length >= game.effectiveMonsterCap;
  }
  final pos = game.player.position;
  final radius = game.localSpawnRadius;
  final radiusSq = radius * radius;
  var nearCount = 0;
  var activeCount = 0;
  for (final m in game.monsters) {
    if (m.isDead) continue;
    final dx = m.position.x - pos.x;
    final dy = m.position.y - pos.y;
    if (dx * dx + dy * dy > radiusSq) continue;
    activeCount++;
    if (!m.model.isBoss) nearCount++;
  }
  return nearCount >= game.localSpawnCap ||
      activeCount >= game.effectiveMonsterCap;
}

/// 每日游历密度档：按后台地图序列的里程碑里数分 0~4 档，档位越高刷怪
/// 越密，让 300 秒单局的经验池足以支撑该图目标等级。图序列缺失时按
/// 里程线性分档兜底，保证离线可玩。
int _dailyDensityTier(JourneyFlameGame game) {
  final li =
      game.config?.dailyMapOf(game.level.regionCode)?.milestoneLi ?? 800;
  final maps = game.config?.dailyMapList();
  if (maps == null || maps.isEmpty) {
    return ((li - 800) / 450).floor().clamp(0, 4).toInt();
  }
  final milestones = <int>{for (final m in maps) m.milestoneLi}.toList()
    ..sort();
  final idx = milestones.indexWhere((v) => v >= li);
  return (idx < 0 ? milestones.length - 1 : idx).clamp(0, 4).toInt();
}
