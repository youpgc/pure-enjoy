part of 'journey_flame_game.dart';

/// 刷怪辅助工具：落点取样、模式判定、上限门控与密度档。

/// 近环落点相对安全谷外沿的额外留白，避免贴着谷边刷怪。
const double _kJourneyStoryRingValleyMargin = 60;

/// 全图均匀落点：在四边留白内的方形区域均匀取样，与玩家位置无关。
/// 留白走 journey_battle_params.endless.spawn_edge_margin（缺省 80）；
/// 消除「玩家环带 + 越界 clamp」把怪压到地图边缘的堆积。
Vector2 randomMapPosition(JourneyFlameGame game) {
  final size = game.worldSize;
  final margin = game
      .battleNum('endless', 'spawn_edge_margin', 80)
      .clamp(0.0, size / 2 - 1);
  return _uniformMapPosition(game, margin);
}

/// 方形全图均匀取样，留白由调用方给定，不读模式专属参数。
Vector2 _uniformMapPosition(JourneyFlameGame game, double margin) {
  final span = game.worldSize - 2 * margin;
  return Vector2(
    margin + game.rng.nextDouble() * span,
    margin + game.rng.nextDouble() * span,
  );
}

/// 安全谷排除：模型约定安全谷范围内不刷怪，所有随机落点统一经此过滤。
/// 命中谷内时重新取样，最多三次；仍命中则从命中谷中心向八方推到谷外，
/// 严格保证落点在谷外，同时避免大谷占比过高时的死循环。
Vector2 avoidSafeValley(JourneyFlameGame game, Vector2 Function() pick) {
  final safe = game.runtime.heatZones
      .where((z) => z.kind == 'safe_valley')
      .toList();
  if (safe.isEmpty) return pick();
  var pos = pick();
  for (var retry = 0; retry < 3; retry++) {
    final hit = _safeValleyHit(safe, pos);
    if (hit == null) return pos;
    pos = pick();
  }
  final hit = _safeValleyHit(safe, pos);
  if (hit == null) return pos;
  final size = game.worldSize;
  // 以本次落点方位为基准、叠加随机扰动向谷外推：不同怪的落点方位与扰动
  // 各异，避免固定八方向让撞谷的怪收敛到同一个点；候选不满足则继续扰动。
  final baseAngle = math.atan2(pos.y - hit.y, pos.x - hit.x);
  for (var i = 0; i < 8; i++) {
    final a = baseAngle + (game.rng.nextDouble() - 0.5) * math.pi / 2;
    final push = hit.radius + 8 + game.rng.nextDouble() * hit.radius * 0.3;
    final candidate = Vector2(
      (hit.x + math.cos(a) * push).clamp(0.0, size),
      (hit.y + math.sin(a) * push).clamp(0.0, size),
    );
    if (_safeValleyHit(safe, candidate) == null) return candidate;
  }
  return pos;
}

/// 落点命中的安全谷；用距离平方比较，避免每次重采样分配临时向量。
JourneyHeatZoneModel? _safeValleyHit(
    List<JourneyHeatZoneModel> safe, Vector2 pos) {
  for (final z in safe) {
    final dx = pos.x - z.x;
    final dy = pos.y - z.y;
    if (dx * dx + dy * dy <= z.radius * z.radius) return z;
  }
  return null;
}

/// 玩家活动环带落点：常规半径 420~1200（与关卡近环外推共用起止半径），
/// 幻影试炼收窄到 180~440 以贴合小场地。
/// 供每日/无尽的开局铺场与兜底刷怪、幻影护卫补召使用（刻意围绕玩家，不走全图均匀）。
Vector2 _aroundPlayerPosition(JourneyFlameGame game) {
  final size = game.worldSize;
  final angle = game.rng.nextDouble() * math.pi * 2;
  final dist = _isPhantom(game)
      ? 180.0 + game.rng.nextDouble() * 260.0
      : kJourneyStoryRingInnerStart +
          game.rng.nextDouble() *
              (kJourneyStoryRingOuterStart - kJourneyStoryRingInnerStart);
  const margin = kJourneyStoryFarEdgeMargin;
  return Vector2(
    (game.player.position.x + math.cos(angle) * dist).clamp(margin, size - margin),
    (game.player.position.y + math.sin(angle) * dist).clamp(margin, size - margin),
  );
}

/// 关卡玩家环带落点：开局聚集在角色周围，随对局时间线性外推到后台终局
/// 内外径，让后续新怪逐步铺向外圈；时长 0 表示不外推。终局内径大于外径时
/// 按外径收齐，保证环带始终有效。
/// 只用于关卡铺场与关卡刷怪的近环分支，每日/无尽/幻影仍走 [_aroundPlayerPosition]。
Vector2 storyRingPosition(JourneyFlameGame game) {
  const margin = kJourneyStoryFarEdgeMargin;
  final size = game.worldSize;
  final spreadSec = game.storyRingSpreadSec;
  final k = spreadSec > 0 ? (game.elapsedSec / spreadSec).clamp(0.0, 1.0) : 0.0;
  final outerEnd = game.storyRingOuterEnd;
  final innerEnd = math.min(game.storyRingInnerEnd, outerEnd);
  final px = game.player.position.x;
  final py = game.player.position.y;

  // 安全谷半径随地图放大（系数×worldSize），高关卡会吞掉固定近环 420~1200，
  // 使全部开局落点撞谷后走同一兜底点。玩家在谷内时把内径抬到谷外沿，
  // 玩家已出谷则环带本就不撞谷，无需外推。
  var ringMin = kJourneyStoryRingInnerStart;
  for (final z in game.runtime.heatZones) {
    if (z.kind != 'safe_valley') continue;
    final d = math.sqrt((px - z.x) * (px - z.x) + (py - z.y) * (py - z.y));
    if (d < z.radius) {
      ringMin = math.max(
        ringMin,
        z.radius - d + _kJourneyStoryRingValleyMargin,
      );
    }
  }
  final inner = math.max(
    ringMin,
    kJourneyStoryRingInnerStart + (innerEnd - kJourneyStoryRingInnerStart) * k,
  );
  final outerBase =
      kJourneyStoryRingOuterStart +
      (outerEnd - kJourneyStoryRingOuterStart) * k;
  // 高关卡谷半径随地图放大，可能超过固定外径；此时外径同步外推，
  // 否则 lo 被钳回 outer，落点仍落在谷内、环带外推失效。
  final outer = inner > outerBase
      ? inner + (kJourneyStoryRingOuterStart - kJourneyStoryRingInnerStart)
      : outerBase;

  /// 沿角度射线到四边留白内的最大可容纳半径。
  double reachOf(double dx, double dy) {
    final lx = dx > 0
        ? (size - margin - px) / dx
        : dx < 0 ? (margin - px) / dx : double.infinity;
    final ly = dy > 0
        ? (size - margin - py) / dy
        : dy < 0 ? (margin - py) / dy : double.infinity;
    return math.min(lx, ly);
  }

  // 以朝场地中心的射线作保底候选（reach 恒为正），再叠加若干随机角度：
  // 优先选能容纳环带内径的方向避免压边；玩家贴边时退到最宽可达方向取样，
  // 避免在脚下堆怪，也不会因候选全朝外而落回留白内。
  var bestAngle = math.atan2(size / 2 - py, size / 2 - px);
  var bestReach = reachOf(math.cos(bestAngle), math.sin(bestAngle));
  for (var i = 0; i < 6; i++) {
    final angle = game.rng.nextDouble() * math.pi * 2;
    final reach = reachOf(math.cos(angle), math.sin(angle));
    if (reach >= inner) {
      bestAngle = angle;
      bestReach = reach;
      break;
    }
    if (reach > bestReach) {
      bestAngle = angle;
      bestReach = reach;
    }
  }
  final dx = math.cos(bestAngle);
  final dy = math.sin(bestAngle);
  final hi = math.min(outer, bestReach);
  final lo = math.min(inner, hi);
  final dist = hi > lo ? lo + game.rng.nextDouble() * (hi - lo) : hi;
  return Vector2(px + dx * dist, py + dy * dist);
}

/// 关卡刷怪落点：按全图比例分流到均匀落点或玩家周边；玩家计数半径内
/// 非妖王怪已满时强制走全图，避免继续在脚下与妖穴堆密。近环分支随时间
/// 外推：开局聚集、后续新怪逐步铺向外圈，全图分流比例保持不变。
Vector2 storySpawnPosition(JourneyFlameGame game, {bool? nearbyFull}) {
  if ((nearbyFull ?? _nearbySpawnFull(game)) ||
      game.rng.nextDouble() < game.storyFarSpawnRatio) {
    return _uniformMapPosition(game, kJourneyStoryFarEdgeMargin);
  }
  return storyRingPosition(game);
}

/// 玩家计数半径内非妖王存活怪是否已达附近上限。沿途挂摘休眠的怪不在树内
/// 接战，不占用补怪额度；局部计数半径可被后台调到大于挂回半径，若不过滤
/// 会把远处的休眠怪误算为附近已满，导致身边不再补怪。
bool _nearbySpawnFull(JourneyFlameGame game) {
  final pos = game.player.position;
  final radiusSq = game.localSpawnRadius * game.localSpawnRadius;
  var near = 0;
  for (final m in game.monsters) {
    if (m.isDead || !m.worldAttached || m.model.isBoss) continue;
    final dx = m.position.x - pos.x;
    final dy = m.position.y - pos.y;
    if (dx * dx + dy * dy <= radiusSq) near++;
  }
  return near >= game.localSpawnCap;
}

/// 虚拟关模式判定（kind 约定见 JourneyLevelModel；level_no=0 不落主线）。
bool _isEndless(JourneyFlameGame game) => game.level.kind == 'endless';
bool _isDaily(JourneyFlameGame game) => game.level.kind == 'daily';
bool _isPhantom(JourneyFlameGame game) => game.level.kind == 'phantom';

/// 刷怪上限门控：三模式统一按全场存活数停刷。关卡上限随地图面积放大，
/// 全图均匀铺怪，玩家附近不再因局部计数满而停刷（局部满只改落点）。
bool spawnCapReached(JourneyFlameGame game) =>
    game.monsters.length >= game.effectiveMonsterCap;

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
