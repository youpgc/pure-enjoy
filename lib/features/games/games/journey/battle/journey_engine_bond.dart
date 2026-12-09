part of 'journey_flame_game.dart';

/// 金角银角羁绊：两只绑定降临、位置相近；任一只倒下进入救援窗口，
/// 窗口内另一只也倒下即双杀成功（两只结算收益并结束）；超时则先倒者
/// 原地复活并逐次增强。先倒者不计收益、不触发关卡伏诛，避免单杀即通关。
class JourneyBondState {
  /// 在场配对成员（妖王编码 → 组件）；同码多只时以后降临者为准。
  final Map<String, JourneyMonsterComponent> members =
      <String, JourneyMonsterComponent>{};

  /// 本轮先倒者（等待伙伴救援，已死亡离场）。
  JourneyMonsterComponent? firstDown;

  /// 救援倒计时（秒，>0 计时中）。
  double rescueTimer = 0;

  /// 复活次数（逐次增强场次）。
  int reviveCount = 0;

  bool get active => members.length >= 2;
  bool get pending => firstDown != null && rescueTimer > 0;
}

/// 羁绊伙伴编码：金角 ↔ 银角；非羁绊妖王返回 null。
String? journeyBondPartnerOf(String code) => switch (code) {
      'jinjiao_dawang' => 'yinjiao_dawang',
      'yinjiao_dawang' => 'jinjiao_dawang',
      _ => null,
    };

/// 当前不可重复降临的妖王编码：在场未伏诛妖王（白骨精未打满三场时原地
/// 复活仍在场）+ 羁绊未双杀的金角银角（先倒者已离场但配对仍在）。
/// 供无尽妖潮取怪去重，保证同一时段同编码妖王只有一只。
Set<String> journeyUnavailableBossCodes(JourneyFlameGame game) {
  final codes = <String>{};
  for (final m in game.monsters) {
    if (!m.isDead && m.model.isBoss) codes.add(m.model.code);
  }
  final bond = game._bond;
  if (bond != null) codes.addAll(bond.members.keys);
  // 同场组（车迟三仙/狮驼岭三妖/犀牛三兄弟）：组内任一未伏诛期间整组挡重刷。
  for (final triad in game._triads.values) {
    if (!triad.allDown) codes.addAll(triad.members.keys);
  }
  return codes;
}

/// 羁绊配对流程（extension，同 library 访问宿主私有成员）。
extension JourneyBondFlow on JourneyFlameGame {
  /// 记录一只羁绊妖王降临；同码覆盖，供配对判定与复活引用。
  void trackBondSpawn(JourneyMonsterComponent m) {
    if (journeyBondPartnerOf(m.model.code) == null) return;
    _bond ??= JourneyBondState();
    _bond!.members[m.model.code] = m;
  }

  /// 妖王倒地拦截：配对齐全且对象确属成员时接管死亡——先倒者离场等救援，
  /// 窗口内第二只倒下则双杀。返回 true 表示已接管，调用方不再重复结算。
  bool onBondMonsterDown(JourneyMonsterComponent m) {
    final bond = _bond;
    if (bond == null || !bond.active) return false;
    final partnerCode = journeyBondPartnerOf(m.model.code);
    if (partnerCode == null) return false;
    final partner = bond.members[partnerCode];
    if (partner == null || identical(partner, m)) return false;

    // 清理在途技能与持续伤来源，但不结算收益、不触发多场战分支。
    onMonsterKilled(m, settle: false, bossFlow: false);
    m.isDead = true;
    m.removeFromParent();

    if (bond.pending) {
      _completeBondDoubleKill();
    } else {
      bond.firstDown = m;
      bond.rescueTimer = battleNum(
          'boss', 'bond_rescue_sec', kJourneyBondRescueSec);
      final secs = bond.rescueTimer.round();
      controller.hud.bossSpawnIn.value = secs;
      controller.hud.banner.value =
          '${m.model.name}兵解 · $secs秒内击败${partner.model.name}';
    }
    return true;
  }

  /// 逐帧推进救援倒计时：归零则先倒者原地复活并逐次增强。
  void tickBondRescue(double dt) {
    final bond = _bond;
    if (bond == null || !bond.pending) return;
    bond.rescueTimer -= dt;
    if (bond.rescueTimer > 0) {
      controller.hud.bossSpawnIn.value = bond.rescueTimer.ceil();
      return;
    }
    _reviveBondDown();
  }

  /// 双杀成功：两只各结算一次收益（跳过伏诛分支），统一触发一次结束，
  /// 清空配对状态。关卡由本方法触发伏诛，避免先倒者单杀即通关。
  void _completeBondDoubleKill() {
    final bond = _bond!;
    for (final m in bond.members.values.toList(growable: false)) {
      if (m.isDead) onMonsterKilled(m, settle: true, bossFlow: false);
    }
    controller.hud.bossPresent.value = false;
    controller.hud.bossSpawnIn.value = 0;
    if (!_isEndless(this)) _onBossFinalKill();
    _bond = null;
  }

  /// 救援超时：先倒者按单场增量增强后原地复活，重新归入配对。
  void _reviveBondDown() {
    final bond = _bond!;
    final down = bond.firstDown!;
    bond.firstDown = null;
    bond.rescueTimer = 0;
    bond.reviveCount++;
    final partnerCode = journeyBondPartnerOf(down.model.code);
    final partner = partnerCode == null ? null : bond.members[partnerCode];
    final pos = down.position.clone();
    final wave = down.endlessWave;
    final model = down.model;
    final hpGain = battleNum('boss', 'stage_hp_gain', 0.30);
    final isEndless = _isEndless(this);

    // 同 library 内的据点血量时间项：关卡复活沿用首场快照，不叠耗时增长。
    final hpTimeBase = _bossStageHpTimeBase > 0
        ? _bossStageHpTimeBase
        : bossHpBuffMult;
    final mult = 1.0 + bond.reviveCount * hpGain;
    JourneyMonsterComponent revived;
    if (isEndless) {
      revived = spawnMonsterAt(
        this,
        model,
        buffMult: buffMult * mult,
        hpBuffMult: buffMult * mult,
        bossLvHpTerm: false,
        position: pos,
      );
      revived.endlessWave = wave;
      revived.territoryRadius = config?.endlessBossTerritoryRadius ??
          kJourneyEndlessBossTerritoryRadius;
      revived.expOverride =
          battleNum('endless', 'boss_exp_base', kJourneyEndlessBossExpBase);
    } else {
      revived = JourneyMonsterComponent(
        game: this,
        model: model,
        buffMult: buffMult * mult,
        hpBuffMult: hpTimeBase * mult,
        bossLvHpTerm: !_isPhantom(this),
        position: pos,
      );
      monsters.add(revived);
      world.add(revived);
      if (identical(boss, down)) boss = revived;
    }
    revived.scaleStageDamage(bond.reviveCount);
    trackBondSpawn(revived);
    if (partner != null && !partner.isDead) {
      bond.members[partner.model.code] = partner;
    }
    controller.hud.bossSpawnIn.value = 0;
    controller.hud.banner.value = '${model.name}复生 · 羁绊未断';
  }
}
