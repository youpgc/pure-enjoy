part of 'journey_flame_game.dart';

/// 主循环帧推进：计时器、能力、妖王降临与羁绊救援、刷怪与休眠、
/// 武器命中/伤害结算、HUD 同步与尸体清理。
extension JourneyFrameTick on JourneyFlameGame {
  void tickFrame(double dt) {
    if (_wukongBuffTimer > 0) {
      _wukongBuffTimer -= dt;
    }
    // 特殊能力计时递减：身外身法增益窗口 / 铜皮铁骨减伤窗口
    if (_shenfenTimer > 0) _shenfenTimer -= dt;
    if (_bajieGuard > 0) _bajieGuard -= dt;
    tickAutoHunt(this); // 全图追猎：逐帧判定，波末/选卡期关闭
    if (_ended || _pendingLevelUps > 0) return;
    _elapsed += dt;

    tickAbilities(dt);

    updateTravelGate(this);

    tickBossSpawnCountdown(this, dt);
    // 妖王阵亡冷却（多场战）：归零后据点重生并播「妖王降临」横幅
    tickBossRespawnCountdown(this, dt);
    // 金角银角羁绊救援窗口：归零则先倒者原地复活
    tickBondRescue(dt);
    // 无尽妖潮幻影到期：按预约的怪与落点替换为真身
    tickEndlessBossArrival(this, dt);

    updateSpawns(this, dt);
    // 远怪挂摘：先按距离摘下/挂回组件树，再重建网格，确保网格只含在场怪
    tickMonsterSleep(this, dt);
    // 空间哈希（节点12）：刷怪后每帧重建，供武器/接触伤害查询附近候选
    spatialGrid.rebuild(monsters);
    // 环绕武器先结算命中，并行法宝随后补刀，保证武器命中是主要伤害来源。
    updateWeapons(this, dt);
    attackUnits?.step(dt);
    updateDamageTick(this, dt);
    // 大血条统一同步：全部实体与伤害结算后选取展示目标，避免多妖王串台
    syncBossHud(this);
    checkMilestones();
    _sampleMinimap(dt);

    // 清理已死亡/已拾取实体
    monsters.removeWhere((m) => m.isDead);
    pickups.removeWhere((p) => p.isMounted == false);
  }
}
