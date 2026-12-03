part of 'journey_flame_game.dart';

/// 玩家占位解算：怪物接触圈与实体参照物的圆形推离，
/// 两轮解算使多怪叠压时沿法线自然滑动，末尾统一钳在世界边界内。
extension JourneyPlayerCollision on JourneyPlayerComponent {
  /// 怪物占位：玩家进入怪物接触圈时只推回自身，不挤开怪物（接触边界
  /// 保留重叠量供节拍伤害结算）。挂摘休眠的怪不在组件树内，位置冻结在
  /// 摘除瞬间，不参与占位，否则玩家会被看不见的怪挡住。
  void resolveMonsterOverlap() {
    for (var pass = 0; pass < 2; pass++) {
      for (final m in game.monsters) {
        if (m.isDead || !m.worldAttached || m.isCharging) continue;
        final d = position - m.position;
        final minDist =
            m.radius + JourneyPlayerComponent._radius - kJourneyContactOverlap;
        final len = d.length;
        if (len >= minDist) continue;
        position = len > 0.01
            ? m.position + d * (minDist / len)
            : m.position + Vector2(minDist, 0);
      }
    }
    _clampToWorld();
  }

  /// 参照物圆碰撞推离：玩家与实体参照物重叠时被推出
  /// o.radius+玩家半径（线性遍历，参照物总量小；chest_point/milestone/
  /// waypoint 等非实体参照物不阻挡）。
  void resolveMapObjectOverlap() {
    final objs = game.runtime.mapObjects;
    if (objs.isEmpty) return;
    for (var i = 0; i < objs.length; i++) {
      if (!game.isMapObjectSolid(i)) continue;
      final o = objs[i];
      final toObj = Vector2(o.x, o.y);
      final d = position - toObj;
      final len = d.length;
      final minDist = o.radius + JourneyPlayerComponent._radius;
      if (len >= minDist) continue;
      if (len < 0.01) {
        // 完全重叠：沿 x 轴正向推出
        position = toObj + Vector2(minDist, 0);
      } else {
        position = toObj + d.normalized() * minDist;
      }
    }
    _clampToWorld();
  }

  void _clampToWorld() {
    position.x = position.x.clamp(JourneyPlayerComponent._radius + 8,
        game.worldSize - JourneyPlayerComponent._radius - 8);
    position.y = position.y.clamp(JourneyPlayerComponent._radius + 8,
        game.worldSize - JourneyPlayerComponent._radius - 8);
  }
}
