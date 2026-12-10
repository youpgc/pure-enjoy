part of 'journey_flame_game.dart';

/// 据点妖王降临与多场战重生：生成本体、同场伙伴（绑定出场组/金角银角）、
/// 据点守卫群，以及逐场血量/伤害递增与叠层清理。
extension JourneyBossPostSpawn on JourneyFlameGame {
  void spawnBossAtPost() {
    final game = this;
    final model = game.bossModel;
    if (model == null) return;
    final bossPos = game.bossPos;
    // 首场降临时锁定妖王血量时间项：多场战后续场次复用此刻快照，
    // 使逐场血量只由逐场倍率递进，不叠每场耗时带来的时间项增长。
    game._bossStageHpTimeBase = game.bossHpBuffMult;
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
    game.trackTriadSpawn(comp);
    // 绑定出场组：本体属同场组时，同组另两只以 boss 级同场降临，
    // 按正多边形顶点环绕本体；伙伴取全源怪池，本关池刻意不含非本关妖王。
    final triadCompanions = journeyTriadCompanionsOf(model.code);
    if (triadCompanions != null) {
      for (var i = 0; i < triadCompanions.length; i++) {
        final mates = _monsterSource(game)
            .where((m) => m.code == triadCompanions[i] && m.isBoss)
            .toList(growable: false);
        if (mates.isEmpty) continue;
        final mate = JourneyMonsterComponent(
          game: game,
          model: mates.first,
          buffMult: game.buffMult,
          hpBuffMult: game.bossHpBuffMult,
          bossLvHpTerm: true,
          position: journeyTriadSlotPos(
              game, bossPos, i + 1, 1 + triadCompanions.length),
        );
        game.monsters.add(mate);
        game.world.add(mate);
        game.trackTriadSpawn(mate);
        // 同场伙伴各播一条降临横幅；加「同场」后缀避免与本体或彼此同名时
        // 被 banner 的 == 去重吞掉（notifier 等值不通知）。
        game.controller.onBossSpawn('${mates.first.name} · 同场');
      }
    }
    // 金角银角羁绊：配对妖王在据点附近同场降临另一只（boss 级），
    // 两只按相同时间项成型；伙伴取全源怪池，本关池刻意不含非本关妖王。
    final partnerCode = journeyBondPartnerOf(model.code);
    if (partnerCode != null) {
      final partners = _monsterSource(game)
          .where((m) => m.code == partnerCode && m.isBoss)
          .toList(growable: false);
      if (partners.isNotEmpty) {
        final offset = journeyBossArrivalSpacing(
            game, 'bond_pair_offset', kJourneyBondPairOffset);
        // 按一屏可视跨度排布：右侧放不下则改向左偏，避免边界钳制压扁间距。
        final pairX = bossPos.x + offset <= game.worldSize - 60
            ? bossPos.x + offset
            : bossPos.x - offset;
        final partner = JourneyMonsterComponent(
          game: game,
          model: partners.first,
          buffMult: game.buffMult,
          hpBuffMult: game.bossHpBuffMult,
          bossLvHpTerm: true,
          position: Vector2(
            pairX.clamp(60.0, game.worldSize - 60),
            bossPos.y.clamp(60.0, game.worldSize - 60),
          ),
        );
        game.monsters.add(partner);
        game.world.add(partner);
        game.trackBondSpawn(partner);
        // 羁绊伙伴同场播报一条，后缀「同场」保证与本体文本不等、独立入列。
        game.controller.onBossSpawn('${partners.first.name} · 同场');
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
      game.spawnMonsterAt(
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
  void respawnBoss() {
    final game = this;
    final fightNo = game._bossStage + 1;
    // 编排表无该场行时 bossModelForFight 回落 resolveBossCode，
    // 取到与 game.bossModel 同一只怪，保持改造前行为不变。
    final model = bossModelForFight(game, fightNo) ?? game.bossModel;
    if (model == null) return;
    final hpGain = game.battleNum('boss', 'stage_hp_gain', 0.30);
    // 时间项取首场锁定快照（未锁定时回落实时值）；逐场递进只乘倍率，
    // 杜绝「时间项随每场耗时增长 × 逐场倍率」双重叠乘放大后段血量。
    final hpTimeBase =
        game._bossStageHpTimeBase > 0
            ? game._bossStageHpTimeBase
            : game.bossHpBuffMult;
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
}
