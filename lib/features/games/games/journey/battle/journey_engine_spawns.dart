part of 'journey_flame_game.dart';

/// 怪物生成与妖王据点（平铺大地图口径）：
/// - **波次优先**：关卡配置了 journey_waves 时按时间轴刷怪（start_sec 起
///   每 spawn_interval_ms 刷 count 只 monster_code，该波乘 buff_mult）；
/// - 波次关精英供给：循环层按比例混入生态精英，时间轴精英波按周期复刷；
/// - 无波次配置回落全向兜底刷怪（探索沿途持续遭遇）；
/// - 关卡刷怪按全图比例分流落点，玩家附近满时改落远处，让大地图各处
///   都有怪可遇；三模式统一按全场存活数停刷（关卡上限随地图边长放大）；
/// - 生成点：关卡走全图分流不聚妖穴，每日保留妖穴（demon_den）热区集中；
///   随机落点统一排除安全谷（safe_valley）；
/// - 妖王据点延迟降临 + 周边守卫群，降临后罗盘指引玩家前往。
mixin JourneySpawnMixin {
  double _spawnTimer = 0;

  /// 多场妖王战首场降临时的妖王血量时间项（首场 bossHpBuffMult 快照）。
  /// 后续场次复用该快照而非按当前 _elapsed 重算，避免逐场耗时把时间项
  /// 越滚越大、再与逐场倍率相乘放大后段血量；0 表示尚未锁定，回落实时值。
  double _bossStageHpTimeBase = 0;

  // ---- 无尽妖潮（虚拟关 kind=endless）波次状态 ----
  int _endlessWave = 1; // 当前波（1 起，999 封顶）
  int _endlessSpawned = 0; // 本波已刷只数
  double _endlessTimer = 0; // 波内刷怪间隔计时
  double _endlessRest = 0; // 波间休整倒计时（>0 休整中）
  int _endlessBossSummoned = 0; // 妖潮期本波已降临妖王数（配额消耗）
  double _endlessBossCd = 0; // 妖王补位降临倒计时（>0 计时中）
  int _endlessBossKilled = 0; // 妖潮期本波已被击杀妖王数（宝箱/天赋点首杀判定）
  int _jinjiaoWaveRefines = 0; // 宝葫本波已炼化次数（妖潮期按波限流）
  int _endlessWavePlanned = 0; // 本波计划刷怪总数：刷完才允许触发全图追猎，防波初误触发

  // ---- 每日游历（虚拟关 kind=daily）铜钱雨状态 ----
  double _dailyCoinTimer = 0;

  /// 波次刷怪进度（index 对齐 game.runtime.waves）。
  final List<List<double>> _waveProgress = <List<double>>[]; // [spawned, timer]

  /// 精英波复刷计时（index 对齐 game.runtime.waves；非精英波恒 0）。
  final List<double> _eliteWaveRepeatTimers = <double>[];

  /// 引擎接入关卡波次配置时初始化进度表（onLoad 调一次）。
  void initWaveProgress(JourneyFlameGame game) {
    _waveProgress
      ..clear()
      ..addAll(<List<double>>[
        for (final _ in game.runtime.waves) <double>[0, 0],
      ]);
    _eliteWaveRepeatTimers
      ..clear()
      ..addAll(<double>[for (final _ in game.runtime.waves) 0]);
  }

  void updateSpawns(JourneyFlameGame game, double dt) {
    // 模式分支：无尽妖潮=波次生成器全权刷怪；每日游历=兜底刷怪+铜钱雨；
    // 幻影试炼=只刷一批护卫+幻影本体（护卫全灭由幻影重召），不做波次刷新。
    if (_isEndless(game)) {
      _updateEndless(game, dt);
      return;
    }
    if (_isPhantom(game)) {
      game.tickPhantomRecall(dt);
      return;
    }
    if (_isDaily(game)) {
      _updateDailyCoinRain(game, dt);
    }
    // 波次驱动（关卡配置了波次时由波次定刷怪内容与节奏）；
    // loop=true 循环层永不判完成（持续补怪至怪量上限）——含循环层的关卡
    // 不会回落兜底节奏，循环层全权承担时间轴播完后的遭遇密度。
    if (game.runtime.waves.isNotEmpty && !_updateWaves(game, dt)) return;
    // 兜底：随局内时间渐密；每日游历按图里程提高密度档，使单局经验池
    // 足以支撑该图目标等级，批量上限随档位递增。
    _spawnTimer += dt;
    final minute = game._elapsed / 60.0;
    final tier = _isDaily(game) ? _dailyDensityTier(game) : 0;
    final spawnMin = game.battleNum('spawn', 'interval_min', 0.28);
    final spawnMax = game.battleNum('spawn', 'interval_base', 0.8);
    final interval = (game.battleNum('spawn', 'interval_base', 0.8) -
            game.battleNum('spawn', 'interval_tier', 0.10) * tier -
            minute * game.battleNum('spawn', 'interval_minute', 0.12))
        .clamp(math.min(spawnMin, spawnMax), math.max(spawnMin, spawnMax));
    if (_spawnTimer < interval) return;
    _spawnTimer = 0;
    final batchCap = 1 + tier;
    final batchMinutes = game.battleNum('spawn', 'batch_minutes', 1.5);
    final batch = 1 +
        (minute ~/ batchMinutes).clamp(0, batchCap - 1);
    for (var i = 0; i < batch; i++) {
      if (spawnCapReached(game)) return;
      final pick = _pickMonster(game);
      if (pick != null) spawnMonster(game, pick);
    }
  }

  /// 波次推进。返回 true=全部波次已播完（计数达成；循环层恒不计完成）。
  bool _updateWaves(JourneyFlameGame game, double dt) {
    final elapsed = game._elapsed;
    var allDone = true;
    for (var i = 0; i < game.runtime.waves.length; i++) {
      final wave = game.runtime.waves[i];
      if (elapsed < wave.startSec) {
        allDone = false;
        continue;
      }
      final prog = _waveProgress.isEmpty ? null : _waveProgress[i];
      if (prog == null) return false;
      // 循环层不消费 count（种子置 1 占位），恒不判完成；
      // 时间轴精英波刷完后按周期复刷，其余波计数达成后跳过
      if (!wave.loop && prog[0] >= wave.count) {
        final repeat = _eliteRepeatState(
          game, wave, _eliteWaveRepeatTimers, i, prog, dt);
        if (repeat != _EliteRepeat.replayed) continue;
        allDone = false;
      } else {
        allDone = false;
      }

      prog[1] += dt;
      final interval = (wave.spawnIntervalMs / 1000.0).clamp(0.05, 10.0);
      while (prog[1] >= interval &&
          (wave.loop || prog[0] < wave.count)) {
        prog[1] -= interval;
        if (spawnCapReached(game)) return false;
        final model = _modelOf(game, wave.monsterCode);
        if (model == null) {
          // 怪种映射缺失：整波跳过（config service 已做同口径过滤，双保险）；
          // 循环层怪种缺失同样封口（标记计数达成防死循环空转）
          prog[0] = wave.count.toDouble();
          break;
        }
        // 保护期内精英、妖王与高血「伪普通」怪回落低阶小妖；精英等级门槛
        // 未达时波次指定的精英同样回落，妖王不受等级门槛影响。波次指定的
        // 普通怪保留原怪种；保护期后循环层按比例混入生态精英。
        final protectSec =
            (game.config?.earlyGameProtectSec ?? kJourneyEarlyGameProtectSec)
                .toDouble();
        final early = game._elapsed < protectSec;
        final eliteLocked = !eliteSpawnUnlocked(game) && model.isElite;
        final spawnModel =
            (early && (model.isElite || model.isBoss || model.baseHp > 200)) ||
                eliteLocked
            ? (_pickMonster(game, allowElite: false) ?? model)
            : (wave.loop && _rollLoopElite(game)
                  ? (_pickWaveElite(game) ?? model)
                  : model);
        spawnMonsterAt(
          game,
          spawnModel,
          buffMult: game.buffMult * wave.buffMult,
          position: _spawnPosition(game),
        );
        prog[0]++;
      }
    }
    return allDone;
  }

  /// 生成点：关卡走全图/玩家环带分流、不聚妖穴；每日按妖穴热区集中，
  /// 无热区时回落玩家环带。两模式均排除安全谷。
  Vector2 _spawnPosition(JourneyFlameGame game) {
    final size = game.worldSize;
    final dens = game.runtime.heatZones
        .where((z) => z.kind == 'demon_den')
        .toList();
    // 附近计数只判定一次：安全谷重采样只换落点方位，不重复全量遍历怪物。
    final nearbyFull = _isDaily(game) ? null : _nearbySpawnFull(game);

    Vector2 pick() {
      // 关卡走全图/玩家环带分流：全图占 story_far_spawn_ratio，玩家附近
      // 已满时强制全图；不再聚妖穴。每日沿用妖穴热区 + 玩家环带口径。
      if (!_isDaily(game)) {
        return storySpawnPosition(game, nearbyFull: nearbyFull);
      }
      // 妖穴集中概率走 journey_globals.spawn_den_ratio（0~1，后台可调；
      // 调低=玩家沿途遭遇更均匀）
      final denRatio = game.config?.spawnDenRatio ?? kJourneySpawnDenRatio;
      if (dens.isNotEmpty && game.rng.nextDouble() < denRatio) {
        final z = dens[game.rng.nextInt(dens.length)];
        final a = game.rng.nextDouble() * math.pi * 2;
        final r = z.radius * math.sqrt(game.rng.nextDouble());
        return Vector2(
          (z.x + math.cos(a) * r).clamp(60.0, size - 60),
          (z.y + math.sin(a) * r).clamp(60.0, size - 60),
        );
      }
      final angle = game.rng.nextDouble() * math.pi * 2;
      final dist = 420.0 + game.rng.nextDouble() * 780.0;
      return Vector2(
        (game.player.position.x + math.cos(angle) * dist)
            .clamp(80.0, size - 80),
        (game.player.position.y + math.sin(angle) * dist)
            .clamp(80.0, size - 80),
      );
    }

    return avoidSafeValley(game, pick);
  }

  void spawnMonster(JourneyFlameGame game, JourneyMonsterModel model) {
    spawnMonsterAt(game, model, buffMult: game.buffMult, position: null);
  }

  /// 统一落怪入口：[position] 为 null 时按模式选落点——
  /// spreadAllMap=true=全图均匀取样；否则每日/无尽走玩家活动环带，
  /// 关卡走全图/周边分流（附近满时强制落远处）。随机落点统一排除安全谷。
  JourneyMonsterComponent spawnMonsterAt(
    JourneyFlameGame game,
    JourneyMonsterModel model, {
    required double buffMult,
    double? hpBuffMult,
    bool bossLvHpTerm = true,
    Vector2? position,
    bool spreadAllMap = false,
  }) {
    var pos = position;
    // 关卡的附近计数在整次落点取样中只判定一次，避免谷内重采样反复遍历
    // 整张怪物列表；分流随机仍在每次取样时重新进行。
    final nearbyFull = (!spreadAllMap && !_isEndless(game) && !_isDaily(game))
        ? _nearbySpawnFull(game)
        : null;
    pos ??= avoidSafeValley(game, () {
      if (spreadAllMap) return randomMapPosition(game);
      if (_isEndless(game) || _isDaily(game)) {
        return _aroundPlayerPosition(game);
      }
      return storySpawnPosition(game, nearbyFull: nearbyFull);
    });
    final comp = JourneyMonsterComponent(
      game: game,
      model: model,
      buffMult: buffMult,
      hpBuffMult: hpBuffMult,
      bossLvHpTerm: bossLvHpTerm,
      position: pos,
    );
    game.monsters.add(comp);
    game.world.add(comp);
    return comp;
  }

  /// 开局铺场：进局立即铺场，避免空旷感。每日/无尽在玩家环带布置，
  /// 关卡全图均匀布置，让大地图开局就有可遇之怪。数量走 journey_globals.
  /// initial_pack_size（缺省 24，0=关闭）；波次关不再跳过（循环层负责
  /// 持续补怪，铺场只解决开局空场）。
  void seedInitialPack(JourneyFlameGame game) {
    final count = game.config?.initialPackSize ?? 24;
    if (count <= 0) return;
    final story = !_isEndless(game) && !_isDaily(game);
    for (var i = 0; i < count; i++) {
      if (game.monsters.length >= game.effectiveMonsterCap) return;
      final pick = _pickMonster(game, allowElite: false);
      if (pick == null) return;
      spawnMonsterAt(
        game,
        pick,
        buffMult: game.buffMult,
        position: avoidSafeValley(game, () => story
            ? _uniformMapPosition(game, kJourneyStoryFarEdgeMargin)
            : _aroundPlayerPosition(game)),
      );
    }
  }

  /// 妖王据点：降临计时结束后驻守（驻点待机，玩家进入侦测半径才交战），
  /// 并在据点周围布置守卫群；妖王血量走只含时间项的乘区，守卫仍走 buffMult。
  void spawnBossAtPost(JourneyFlameGame game) {
    final model = game.bossModel;
    if (model == null) return;
    final bossPos = game.bossPos;
    // 首场降临时锁定妖王血量时间项：多场战后续场次复用此刻快照，
    // 使逐场血量只由逐场倍率递进，不叠每场耗时带来的时间项增长。
    _bossStageHpTimeBase = game.bossHpBuffMult;
    final comp = JourneyMonsterComponent(
      game: game,
      model: model,
      buffMult: game.buffMult,
      hpBuffMult: game.bossHpBuffMult,
      // 幻影试炼的 Boss 血量只取幻影自己的时间项×场次倍率×周目系数，
      // 不叠主线妖王的玩家等级项；玩家强度由进场配置的槽位/法宝/属性加成提供，
      // 入场成型等级不反向抬高 Boss 血量。
      bossLvHpTerm: !_isPhantom(game),
      position: bossPos.clone(),
    );
    game.boss = comp;
    game.monsters.add(comp);
    game.world.add(comp);
    game.trackBondSpawn(comp);
    // 金角银角羁绊：配对妖王在据点附近同场降临另一只（boss 级），
    // 两只按相同时间项成型；幻影试炼不叠加羁绊，保持其独立编排。
    final partnerCode = journeyBondPartnerOf(model.code);
    if (partnerCode != null && !_isPhantom(game)) {
      final partners = game.pool.where((m) => m.code == partnerCode).toList();
      if (partners.isNotEmpty) {
        final offset =
            game.battleNum('boss', 'bond_pair_offset', kJourneyBondPairOffset);
        final partner = JourneyMonsterComponent(
          game: game,
          model: partners.first,
          buffMult: game.buffMult,
          hpBuffMult: game.bossHpBuffMult,
          bossLvHpTerm: true,
          position: Vector2(
            (bossPos.x + offset).clamp(60.0, game.worldSize - 60),
            bossPos.y.clamp(60.0, game.worldSize - 60),
          ),
        );
        game.monsters.add(partner);
        game.world.add(partner);
        game.trackBondSpawn(partner);
      }
    }
    // 罗盘/小地图的妖王显隐开关；大血条由每帧 syncBossHud 按交战与血量
    // 自行出入列。onLoad 挂载期 HUD 通知调度帧尾（防 markNeedsBuild during build）。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      game.controller.hud.bossPresent.value = true;
    });

    // 据点守卫：妖王周边环状精英/普通怪，只数与环带可配。
    // 幻影试炼的护卫走场次配置的独立群（seedPhantomGuards/重召），不叠此环。
    if (_isPhantom(game)) return;
    final guards = game.pool.where((m) => !m.isBoss).toList();
    final guardCount = game.battleNum('spawn', 'boss_guard_count', 10).round();
    final ringMin = game.battleNum('spawn', 'boss_guard_ring_min', 120);
    final ringSpan = game.battleNum('spawn', 'boss_guard_ring_span', 140);
    for (var i = 0; i < guardCount && guards.isNotEmpty; i++) {
      final gAngle = (i / 6) * math.pi * 2 + game.rng.nextDouble() * 0.6;
      final gDist = ringMin + game.rng.nextDouble() * ringSpan;
      spawnMonsterAt(
        game,
        guards[game.rng.nextInt(guards.length)],
        buffMult: game.buffMult,
        position: avoidSafeValley(game, () => Vector2(
              (bossPos.x + math.cos(gAngle) * gDist)
                  .clamp(60.0, game.worldSize - 60),
              (bossPos.y + math.sin(gAngle) * gDist)
                  .clamp(60.0, game.worldSize - 60),
            )),
      );
    }
  }

  /// 下一场妖王：按逐战编排取本场妖王（无编排时沿用原同妖增强），
  /// 血量/伤害按场递增，据点重生。
  void respawnBoss(JourneyFlameGame game) {
    final fightNo = game._bossStage + 1;
    // 编排表无该场行时 bossModelForFight 回落 resolveBossCode，
    // 取到与 game.bossModel 同一只怪，保持改造前行为不变。
    final model = bossModelForFight(game, fightNo) ?? game.bossModel;
    if (model == null) return;
    final hpGain = game.battleNum('boss', 'stage_hp_gain', 0.30);
    // 时间项取首场锁定快照（未锁定时回落实时值）；逐场递进只乘倍率，
    // 杜绝「时间项随每场耗时增长 × 逐场倍率」双重叠乘放大后段血量。
    final hpTimeBase =
        _bossStageHpTimeBase > 0 ? _bossStageHpTimeBase : game.bossHpBuffMult;
    final comp = JourneyMonsterComponent(
      game: game,
      model: model,
      buffMult: game.buffMult * (1.0 + game._bossStage * hpGain),
      hpBuffMult: hpTimeBase * (1.0 + game._bossStage * hpGain),
      position: game.bossPos.clone(),
    );
    comp.scaleStageDamage(game._bossStage);
    game.boss = comp;
    game.monsters.add(comp);
    game.world.add(comp);
    // 换场清空上一场遗留的叠层/困形：不同妖王的毒刺、情丝、金铙各算各的，
    // 残留层数会让新妖王的满层判定提前触发（如蝎子精 2 层带入太上老君）。
    final p = game.player;
    p.stingStacks = 0;
    p.stingTimer = 0;
    p.silkStacks = 0;
    p.silkTimer = 0;
    p.imprisonedTimer = 0;
    p.imprisonedSpan = 0;
    p.syncDebuffHud();
    // 罗盘/小地图显隐复位；大血条由每帧 syncBossHud 按新体交战状态入列。
    game.controller.hud.bossPresent.value = true;
    final note = bossFightNote(game, fightNo);
    final label = note.isEmpty ? '' : ' · $note';
    game.controller
        .onBossSpawn('$fightNo 打 · ${model.name}$label');
  }

  // ---- 无尽妖潮 / 每日游历（虚拟关 level_no=0，纯 App 端模式）----

  /// 无尽妖潮波次生成器入口（本体在 journey_engine_endless.dart，
  /// 同库 top-level 函数：发育期/妖潮期分段 + 妖王潮配额降临）。
  void _updateEndless(JourneyFlameGame game, double dt) =>
      journeyEndlessTick(game, dt);

  /// 每日游历·铜钱雨：按参数周期在玩家环带撒功德铜钱，每枚价值可配。
  void _updateDailyCoinRain(JourneyFlameGame game, double dt) {
    game._dailyCoinTimer += dt;
    if (game._dailyCoinTimer <
        game.battleNum('economy', 'daily_coin_period_sec', 4)) {
      return;
    }
    game._dailyCoinTimer = 0;
    final unit = game.battleNum('economy', 'daily_coin_unit', 8).round();
    final count = game.battleNum('economy', 'daily_coin_count', 4).round();
    final size = game.worldSize;
    for (var i = 0; i < count; i++) {
      final angle = game.rng.nextDouble() * math.pi * 2;
      final dist = 420.0 + game.rng.nextDouble() * 780.0;
      game._spawnPickup(
        game,
        JourneyPickupKind.meritCoin,
        Vector2(
          (game.player.position.x + math.cos(angle) * dist)
              .clamp(80.0, size - 80),
          (game.player.position.y + math.sin(angle) * dist)
              .clamp(80.0, size - 80),
        ),
        unit,
      );
    }
  }
}

/// 妖王降临完整倒计时推进：从首次降临延迟起持续写入剩余秒数，罗盘位
/// 展示「妖王降临 · Xs」；末段按配置时长生成落点幻影，归零撤影并在原位
/// 召唤真身、写「妖王降临」横幅；ValueNotifier 等值不重复通知。
void tickBossSpawnCountdown(JourneyFlameGame game, double dt) {
  if (game._bossSpawnCountdown <= 0) return;
  final phantomSec = bossArrivalPhantomSec(game);
  if (phantomSec > 0 && game._bossSpawnCountdown <= phantomSec) {
    final model = game.bossModel;
    if (model != null) {
      ensureBossArrivalPhantom(
        game,
        model,
        game.bossPos,
        game._bossSpawnCountdown,
      );
    }
  }
  game._bossSpawnCountdown -= dt;
  if (game._bossSpawnCountdown <= 0) {
    clearBossArrivalPhantom(game);
    game.controller.hud.bossSpawnIn.value = 0;
    game.spawnBossAtPost(game);
    final note = bossFightNote(game, 1);
    final label = note.isEmpty ? '' : ' · $note';
    game.controller.onBossSpawn('${game.bossModel?.name ?? '妖王'}$label');
    return;
  }
  final left = game._bossSpawnCountdown.ceil();
  if (game.controller.hud.bossSpawnIn.value != left) {
    game.controller.hud.bossSpawnIn.value = left;
  }
}

/// 妖王阵亡（多场战）到复活/新妖王降临的冷却倒计时推进：末段按配置时长
/// 生成下一场妖王的落点幻影，归零撤影并据点重生；冷却期间罗盘位展示
/// 「妖王降临 · Xs」完整倒计时。与 [tickBossSpawnCountdown] 互不重叠。
void tickBossRespawnCountdown(JourneyFlameGame game, double dt) {
  if (game._bossRespawnCountdown <= 0) return;
  final phantomSec = bossArrivalPhantomSec(game);
  if (phantomSec > 0 && game._bossRespawnCountdown <= phantomSec) {
    final model =
        bossModelForFight(game, game._bossStage + 1) ?? game.bossModel;
    if (model != null) {
      ensureBossArrivalPhantom(
        game,
        model,
        game.bossPos,
        game._bossRespawnCountdown,
      );
    }
  }
  game._bossRespawnCountdown -= dt;
  if (game._bossRespawnCountdown <= 0) {
    clearBossArrivalPhantom(game);
    game.controller.hud.bossSpawnIn.value = 0;
    game.respawnBoss(game);
    return;
  }
  final left = game._bossRespawnCountdown.ceil();
  if (game.controller.hud.bossSpawnIn.value != left) {
    game.controller.hud.bossSpawnIn.value = left;
  }
}
