part of 'journey_flame_game.dart';

/// 幻影试炼模式引擎：按场次配置注入属性与自选，场上只刷一批护卫和 Boss，
/// 不做波次刷新；护卫清空后按剩余次数延迟补充。强度随场次与周目递增。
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

  /// 进场自选注入：按玩家在选卡次数预算内分配的等级预置维度槽，
  /// 并预置被动/特效法宝。在 _applyLoadout 之后调用，复用习得/入槽原语。
  void applyPhantomLoadout() {
    if (!_isPhantom(this)) return;
    final lo = loadout;
    for (final entry in lo.presetSlots.entries) {
      final code = entry.key;
      final maxLv = slotDefOf(code)?.maxLevel ?? 9;
      final want = entry.value.clamp(1, maxLv);
      if (weaponSlots.length < 6) learnSlot(code);
      final cur = slotLevel(code);
      if (cur > 0 && cur < want) upgradeSlot(code, delta: want - cur);
    }
    for (final code in lo.presetPassives) {
      if (passiveSlotCodes.length < 6) _grantPassiveWeapon(code);
    }
    var effectsChanged = false;
    for (final code in lo.presetEffects) {
      if (effectWeapons.length >= 6) break;
      if (!effectWeapons.add(code)) continue;
      controller.effectSlots.add(code);
      effectsChanged = true;
    }
    if (effectsChanged) bumpSlotsRevision();
  }

  /// 等级对应选卡的余量注入：玩家在进场页把扣掉维度槽与法宝后的次数
  /// 自由分配到攻击/生命/移速/回复/拾取，按常规升级卡同口径逐张结算，
  /// 攻击仍受全局封顶钳制。在自选注入之后、成型加成之前调用。
  void applyPhantomBaseCards() {
    if (!_isPhantom(this)) return;
    const kindByCode = <String, JourneyUpgradeKind>{
      'attack': JourneyUpgradeKind.attack,
      'max_hp': JourneyUpgradeKind.maxHp,
      'move_speed': JourneyUpgradeKind.moveSpeed,
      'regen': JourneyUpgradeKind.regen,
      'pickup_range': JourneyUpgradeKind.pickupRange,
    };
    final cardMap =
        config?.upgradeCardMap() ?? const <String, JourneyUpgradeCardModel>{};
    var attackApplied = false;
    for (final entry in loadout.presetBaseCards.entries) {
      final kind = kindByCode[entry.key];
      if (kind == null) continue;
      if (cardMap[entry.key]?.enabled == false) continue;
      final times = entry.value.clamp(0, 99);
      for (var i = 0; i < times; i++) {
        applyBaseCardEffect(kind, refreshGrade: false);
      }
      if (kind == JourneyUpgradeKind.attack && times > 0) attackApplied = true;
    }
    if (attackApplied) _refreshWeaponGrade();
  }

  /// 入场成型：按场次挑战难度补齐角色等级，维度槽等级由进场页分配；
  /// 复用常规升级链路结算攻击、生命、境界与法宝品阶，不产生选卡或暂停。
  void applyPhantomMaturity() {
    if (!_isPhantom(this)) return;
    final difficulty = phantomStage?.difficulty ?? level.difficulty;
    final targetLv = journeyPhantomEntryLevel(
      difficulty,
      battleNum('phantom', 'level_per_difficulty',
          kJourneyPhantomLevelPerDifficulty),
      _charLevelCap,
    );

    // 逐级补齐，保持境界突破与生命复利和常规升级同源。
    while (_charLv < targetLv) {
      levelAttackTotal += config?.levelAttackPerLv ?? kJourneyLevelAttackPerLv;
      final hpUp = (config?.levelHpPerLv ?? kJourneyLevelHpPerLv) *
          (1 + player.pantaoHpRatio + player.hpBonusRatio);
      player.maxHp += hpUp;
      player.hp += hpUp;
      _charLv++;
      // 锦襕袈裟已入槽时补级也追加每级护甲，与正常升级链路同源；
      // 固定值只在入槽补发一次不随补级叠加；入场自选已在 Lv1 入槽补发
      // 第一级，此处补齐余下等级，合计按成型等级计算。
      if (passiveSlotCodes.contains('jinlan_kasha')) {
        player.armor += weaponParam(
          'jinlan_kasha',
          'armor_per_lv',
          kJourneyKashaArmorPerLv,
        );
      }
      _checkRealmBreakthrough();
    }
    _exp = 0;
    _expNeed = _expNeedFor(_charLv);
    if (_charLv >= _charLevelCap) _enterPostMaxAccumulation();
    _refreshWeaponGrade();

    // 维度槽等级由玩家在进场自选页按选卡次数预算分配，成型阶段不再统一升槽。

    // 进场属性加成在成型完成后按最终上限结算，成长血量不会被稀释。
    final boost = phantomStage?.attrBoostPct ?? 0;
    if (boost > 0) {
      player.maxHp = player.maxHp * (1 + boost);
      player.hp = player.hp * (1 + boost);
      player.armor = player.armor * (1 + boost);
      phantomAttackBoost = boost;
    }

    controller.hud.level.value = _charLv;
    controller.hud.realmTitle.value = realmTitle;
    controller.hud.expNeed.value = _expNeed;
    controller.hud.exp.value = _exp;
    controller.hud.expMaxed.value = _postMaxExpAccumulating;
    controller.hud.maxHp.value = player.maxHp;
    controller.hud.hp.value = player.hp;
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
    final eliteReady = eliteSpawnUnlocked(this);
    // 精英门槛未达时候选池一并排除精英，普通位取样不会绕过门槛抽到精英。
    if (!eliteReady) {
      candidates = candidates.where((m) => !m.isElite).toList();
      if (candidates.isEmpty) return;
    }
    final elites = eliteReady
        ? candidates.where((m) => m.isElite).toList()
        : <JourneyMonsterModel>[];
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
    controller.hud.banner.value =
        '${JourneyConfigService.instance.phantomOpponentName(stage.phantomCode)} · 护卫增援到场';
  }
}
