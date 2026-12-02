part of 'journey_flame_game.dart';

/// 每日游历按图怪物池过滤：后台配置了怪种时只保留清单内怪物，
/// 清单失效则回落全池并上报，保证配置断裂时对局仍可继续。
void applyDailyMonsterPool(JourneyFlameGame game) {
  if (!_isDaily(game)) return;
  final codes = game.config
      ?.dailyMapOf(game.level.regionCode)
      ?.monsterPool;
  if (codes == null || codes.isEmpty) return;
  final filtered = game.pool
      .where((m) => codes.contains(m.code))
      .toList(growable: true);
  if (filtered.isNotEmpty) {
    game.pool = filtered;
    return;
  }
  ErrorReporter.reportMessage(
    '每日游历 ${game.level.regionCode} 怪物池全部失效，回落全怪池',
    module: 'games',
    level: 'warning',
  );
}

/// 入场帧尾 HUD 同步：构建期只排程一次，避免通知器在 build 阶段刷新。
void syncHudAfterLoad(JourneyFlameGame game) {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    game.controller.hud.maxHp.value = game.player.maxHp;
    game.controller.hud.hp.value = game.player.hp;
    game.controller.hud.shield.value = game.player.shield;
    game.controller.hud.realmTitle.value = game.realmTitle;
    game.controller.hud.hasBoss.value = game.bossModel != null;
    if (game.bossModel == null &&
        !_isDaily(game) &&
        !_isEndless(game)) {
      game.controller.hud.travelBased.value = true;
      game.controller.hud.travelLeft.value = game.travelTargetLi;
    }
    game.controller.hud.bossStartDist.value = game.bossStartDist;
  });
}

/// 布局期与摇杆接管期的空 tick 不推进世界，避免副作用落在 build 阶段。
bool shouldSkipFrameTick(JourneyFlameGame game, double dt) {
  if (SchedulerBinding.instance.schedulerPhase ==
      SchedulerPhase.persistentCallbacks) {
    return true;
  }
  if (dt <= 0) return true;
  return game.resumeOnJoystick;
}

/// 无妖主线章回按净位移点亮结算入口；每日游历、无尽与幻影各有独立口径。
void updateTravelGate(JourneyFlameGame game) {
  if (game.bossModel != null ||
      _isEndless(game) ||
      _isDaily(game) ||
      _isPhantom(game)) {
    return;
  }
  final target = game.travelTargetLi;
  final unitsPerLi = game.battleNum('player', 'units_per_li', 25);
  final left =
      (target - game.traveledUnits / unitsPerLi).ceil().clamp(0, target);
  if (left != game.controller.hud.travelLeft.value) {
    game.controller.hud.travelLeft.value = left;
  }
  if (game.traveledUnits >= target * unitsPerLi && !game._bossDefeated) {
    game._markClearedAvailable('西行功成');
  }
}
