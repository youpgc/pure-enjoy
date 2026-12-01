part of 'journey_flame_game.dart';

/// 试炼幻影模式引擎：独立模式（与 81 难主线无关），一神佛一场的后台可配
/// 编排。进场按场次注入属性提升与自选槽/法宝；场上只刷一批护卫与一只幻影
/// 本体，不做波次刷新；护卫全灭且仍有重召次数时，幻影延迟召来新护卫群。
/// 幻影与护卫强度随场次 difficulty 与周目系数递增。
extension JourneyPhantomEngine on JourneyFlameGame {
  /// 初始化幻影场次：回查配置、结算强度系数、挂载重召状态。
  /// 在 onLoad 的武器臂构建前调用，确保自选槽/法宝注入顺序正确。
  void initPhantomStage() {
    if (!_isPhantom(this)) return;
    final code = level.phantomStageCode;
    phantomStage = (code == null || code.isEmpty)
        ? null
        : JourneyConfigService.instance.phantomStage(code);
    final stage = phantomStage;
    if (stage == null) return;
    phantomRecallLeft = stage.guardRecallCount;
    phantomRecallCd = 0;
    _phantomRecallArmed = false;
  }

  /// 周目强度系数：每多一周目按后台 phantom.cycle_buff_gain 叠加强度。
  /// 场次自带 buff_mult 与 difficulty 已由关卡配置带入强度曲线。
  double get phantomCycleFactor {
    final cycle = level.phantomCycle < 1 ? 1 : level.phantomCycle;
    final gain = battleNum('phantom', 'cycle_buff_gain', 0.25);
    return 1.0 + (cycle - 1) * gain;
  }

  /// 幻影护卫强度：关卡难度 × 场次倍率 × 周目系数，与幻影本体 buffMult
  /// 同源，避免同场内护卫与本体强度口径分叉；结果再交给统一钳制。
  double get phantomGuardBuff =>
      levelMult * (phantomStage?.buffMult ?? 1.0) * phantomCycleFactor;

  /// 进场自选注入：属性提升 + 预置维度槽/被动法宝/特效法宝。
  /// 在 _applyLoadout 之后调用，复用习得/入槽原语，不触碰升级计数。
  void applyPhantomLoadout() {
    if (!_isPhantom(this)) return;
    final lo = loadout;
    final boost = phantomStage?.attrBoostPct ?? 0;
    if (boost > 0) {
      // 属性提升按当前基础等比例放大：生命/护甲走实体，攻击/增伤走乘区。
      player.maxHp = player.maxHp * (1 + boost);
      player.hp = player.hp * (1 + boost);
      player.armor = player.armor * (1 + boost);
      attackAmp += boost;
    }
    for (final code in lo.presetSlots) {
      if (weaponSlots.length < 6) learnSlot(code);
    }
    for (final code in lo.presetPassives) {
      if (passiveSlotCodes.length < 6) _grantPassiveWeapon(code);
    }
    effectWeapons.addAll(lo.presetEffects);
  }

  /// 按场次配置的护卫怪池布置初始护卫群。幻影本体走常规妖王降临链路
  /// （关卡 boss_code=phantom_code），这里只负责护卫。
  void seedPhantomGuards() {
    if (!_isPhantom(this)) return;
    final stage = phantomStage;
    if (stage == null) return;
    _spawnPhantomGuardGroup(stage.guardCount, stage.guardEliteCount);
    phantomRecallLeft = stage.guardRecallCount;
    _phantomRecallArmed = false;
  }

  /// 生成一群护卫：优先场次配置的怪池，空池回落非 Boss 全怪池；
  /// 精英按比例从池中 isElite 怪里取，无精英怪则退普通怪。
  void _spawnPhantomGuardGroup(int count, int eliteCount) {
    final stage = phantomStage;
    if (stage == null || count <= 0) return;
    var candidates = pool.where((m) => !m.isBoss).toList();
    if (stage.monsterPool.isNotEmpty) {
      final configured =
          candidates.where((m) => stage.monsterPool.contains(m.code)).toList();
      if (configured.isNotEmpty) candidates = configured;
    }
    if (candidates.isEmpty) return;
    final elites = candidates.where((m) => m.isElite).toList();
    for (var i = 0; i < count && monsters.length < effectiveMonsterCap; i++) {
      final useElite = elites.isNotEmpty && i < eliteCount;
      final model = useElite
          ? elites[rng.nextInt(elites.length)]
          : candidates[rng.nextInt(candidates.length)];
      spawnMonsterAt(
        this,
        model,
        buffMult: phantomGuardBuff,
        position: avoidSafeValley(this, () => _aroundPlayerPosition(this)),
      ).phantomGuard = true;
    }
  }

  /// 每帧推进护卫全灭重召：统计存活护卫，归零且仍有次数时启动冷却，
  /// 冷却结束召来新群并扣减次数。幻影本体未降临前不触发（避免开局空窗）。
  void tickPhantomRecall(double dt) {
    if (!_isPhantom(this) || _ended) return;
    final stage = phantomStage;
    if (stage == null) return;
    if (phantomRecallLeft <= 0) return;
    final boss = this.boss;
    if (boss == null || boss.isDead) return;

    final aliveGuards = monsters.any((m) => m.phantomGuard && !m.isDead);
    if (aliveGuards) {
      _phantomRecallArmed = false;
      phantomRecallCd = 0;
      return;
    }
    if (!_phantomRecallArmed) {
      _phantomRecallArmed = true;
      phantomRecallCd = stage.guardRecallCdSec;
    }
    phantomRecallCd -= dt;
    if (phantomRecallCd > 0) return;
    _phantomRecallArmed = false;
    phantomRecallLeft -= 1;
    _spawnPhantomGuardGroup(stage.guardRecallSize, stage.guardEliteCount);
    controller.hud.banner.value = '${stage.name} · 召来新的护卫';
  }
}
