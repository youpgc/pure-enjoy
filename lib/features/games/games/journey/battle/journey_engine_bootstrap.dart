part of 'journey_flame_game.dart';

/// 对局装载：怪物池与配置快照就绪、世界与特效层挂载、倒计时与铺场、
/// 角色法宝成型与幻影试炼进场加成，最后同步 HUD。
extension JourneyBootstrap on JourneyFlameGame {
  Future<void> bootstrapOnLoad() async {
    pool = _buildPool(this);
    applyDailyMonsterPool(this);
    // 幻影试炼：先回查场次配置（强度/护卫/重召依赖），再解析妖王降临。
    initPhantomStage();
    bossModel = _bossOfRegion(this);
    initWaveProgress(this);

    await JourneyFxTextures.ensureInitialized();
    setupWorld();

    // 妖王首次降临倒计时：幻影试炼用自己的降临延迟，末段沿用降临幻影预告；
    // 其余模式按全局延迟留出发育窗口。
    _bossSpawnCountdown = bossModel == null
        ? 0
        : (_isPhantom(this)
            ? battleNum('phantom', 'boss_spawn_delay_sec',
                kJourneyPhantomBossSpawnDelaySec)
            : (config?.bossSpawnDelaySec ?? kJourneyBossSpawnDelaySec))
            .toDouble();
    // 其余模式照常铺场；幻影试炼护卫在入场成型后布置，强度按成型等级结算。
    if (!_isPhantom(this)) {
      seedInitialPack(this);
    }
    // 面包屑铜钱：沿出生点→据点直线均匀撒 6 枚（无妖章回落随机方向）
    _seedBreadcrumbCoins();
    // 无尽妖潮 / 每日游历：进场即亮「功成」结算钮（随时可主动结算，按当前
    // 进度入账）；HUD 通知调度到帧尾（onLoad 处于构建期，防 markNeedsBuild）
    if (_isEndless(this) || _isDaily(this)) {
      _bossDefeated = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        controller.hud.bossDefeated.value = true;
      });
    }
    // 先建立角色武器臂（分身起步 1），再叠光环与天赋注入
    _buildStarterArm();
    _applyCharacterKit();
    _applyLoadout();
    // 幻影试炼：进场自选注入（预置槽/法宝）与等级对应选卡的基础属性卡，
    // 均在成型加成之前结算；再按难度补齐等级并按最终上限施加属性加成。
    applyPhantomLoadout();
    applyPhantomBaseCards();
    applyPhantomMaturity();
    // 护卫在成型后铺场，血量按成型等级结算，与降临幻影强度同源。
    if (_isPhantom(this)) {
      seedPhantomGuards();
    }
    // 并行攻击单位在环绕臂与局外注入完成后构建（数值依赖 _charLv 与 config）。
    attackUnits?.rebuild();

    syncHudAfterLoad(this);
  }
}
