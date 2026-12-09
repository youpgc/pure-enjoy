part of 'journey_flame_game.dart';

/// 对局生命周期 · 选卡应用与玩家还魂：基础属性卡结算、升级卡应用、
/// 玩家血量变化（金身佛光/毫毛免死/还魂确认）与还魂功德价。
extension JourneyLifecycleRecovery on JourneyFlameGame {
  void applyBaseCardEffect(
    JourneyUpgradeKind kind, {
    bool refreshGrade = true,
  }) {
    switch (kind) {
      case JourneyUpgradeKind.moveSpeed:
        // 筋斗云气按 px/s 绝对值成长，换算成乘区增量；基础移速异常时跳过。
        final stepPx = upgradeCardValue(
          'move_speed',
          config?.upgradeMove ?? kJourneyUpgradeMovePx,
        );
        if (baseSpeed > 0) moveSpeedAmp += stepPx / baseSpeed;
        break;
      case JourneyUpgradeKind.maxHp:
        final hpUp = upgradeCardValue('max_hp', config?.upgradeHp ?? 20) *
            (1 + player.pantaoHpRatio + player.hpBonusRatio);
        player.maxHp += hpUp;
        player.hp += hpUp;
        controller.hud.maxHp.value = player.maxHp;
        controller.hud.hp.value = player.hp;
        break;
      case JourneyUpgradeKind.regen:
        player.regen += upgradeCardValue('regen', config?.upgradeRegen ?? 1.0);
        break;
      case JourneyUpgradeKind.pickupRange:
        player.pickupRange +=
            upgradeCardValue('pickup_range', config?.upgradePickup ?? 18);
        break;
      case JourneyUpgradeKind.attack:
        final step = upgradeCardValue('attack', config?.upgradeAttack ?? kJourneyUpgradeAttack);
        final cap = config?.attackUpgradeCap ?? kJourneyAttackUpgradeCap;
        cardAttackTotal = math.min(cardAttackTotal + step, cap);
        if (refreshGrade) _refreshWeaponGrade();
        break;
      default:
        break;
    }
  }

  /// 三选一选定：应用加成；仍有余级则继续弹卡，否则恢复运行。
  /// （候选池构建见 choices part 的 drawChoices，本方法只结算。）
  void applyUpgrade(JourneyUpgradeChoice choice) {
    // 本轮展示却没被选中的非基础卡转入下一轮轮空集合：选中的卡已生效
    // （入槽/持有/升级）不再重复入池，无需轮空；未选的跳过下一轮一次，
    // 打断同一张卡连续反复出现；基础属性卡不参与轮空。
    _lastShownUnpicked
      ..clear()
      ..addAll(_currentShownNonBase.where((k) => k != _choiceKey(choice)));
    // 结算后清空会话展示集合：下一轮从空集重新累积，使被本轮避让的卡在
    // 再下一轮恢复入池，形成滚动避让链而非本局永久剔除。
    _currentShownNonBase.clear();

    switch (choice.kind) {
      case JourneyUpgradeKind.slotLearn:
        learnSlot(choice.code);
        break;
      case JourneyUpgradeKind.slotUpgrade:
        upgradeSlot(choice.code);
        break;
      case JourneyUpgradeKind.passiveGrant:
        _grantPassiveWeapon(choice.code);
        break;
      case JourneyUpgradeKind.effectGrant:
        // 触发型法宝激活（§6）：入 effectWeapons，命中/受击/暴击时结算
        if (effectWeapons.contains(choice.code) || effectWeapons.length >= 6) {
          break;
        }
        effectWeapons.add(choice.code);
        controller.effectSlots.add(choice.code);
        bumpSlotsRevision();
        spawnFloatText(
          player.position + Vector2(0, -36),
          choice.title,
          const Color(0xFFE8C470),
        );
        break;
      case JourneyUpgradeKind.moveSpeed:
      case JourneyUpgradeKind.maxHp:
      case JourneyUpgradeKind.regen:
      case JourneyUpgradeKind.pickupRange:
      case JourneyUpgradeKind.attack:
        applyBaseCardEffect(choice.kind);
        break;
    }
    _pendingLevelUps--;
    if (_pendingLevelUps > 0) {
      controller.onLevelUp(_charLv);
    } else {
      _pausedByLevelUp = false;
      armJoystickResume();
    }
  }

  /// 玩家血量变化上报：归零先判金身佛光免死（tang 特殊能力，每局仅一次，
  /// 优先于还魂流程），未拦截再走还魂（§3，剩余次数>0 弹确认，否则结算）。
  /// 调用方（takeDamage/heal/regen）不 await（fire-and-forget），
  /// 重入由 [_revivePending] 挡（确认弹窗期间归零不再触发）。
  Future<void> onPlayerHpChanged() async {
    controller.hud.hp.value = player.hp;
    if (player.hp > 0 || _ended || _revivePending) return;
    // 金身佛光·免死：回 30% 生命并跳过还魂/结算（仅一次，与还魂互斥）
    if (hasAbility('tang') && !_jinshenFatalUsed) {
      _jinshenFatalUsed = true;
      player.hp = player.maxHp *
          battleNum('ability', 'tang_fatal_heal_ratio', 0.3);
      controller.hud.hp.value = player.hp;
      spawnFloatText(
        player.position + Vector2(0, -36),
        '金身佛光·免死',
        const Color(0xFFF6E3B4),
      );
      // GameAudio.instance.journeyAura();
      return;
    }
    // 三根毫毛（扩展被动）：就绪时致命伤免死，回 heal 比例生命 +
    // invuln 秒无敌帧；冷却配 0 时置 -1（本局不再免死，HUD 不显示冷却），
    // 否则进入 cooldown 秒冷却（params.heal/invuln/cooldown）
    if (passiveSlotCodes.contains('sanheng_mao') && _maoCd == 0) {
      final maoCooldown = weaponParam('sanheng_mao', 'cooldown', 300);
      _maoCd = maoCooldown > 0 ? maoCooldown : -1;
      player.hp = player.maxHp * weaponParam('sanheng_mao', 'heal', 0.3);
      player.invulnTimer = weaponParam('sanheng_mao', 'invuln', 2);
      controller.hud.hp.value = player.hp;
      spawnFloatText(
        player.position + Vector2(0, -36),
        '毫毛护身！',
        const Color(0xFFF6E3B4),
      );
      // GameAudio.instance.journeyAura();
      return;
    }
    if (revivesLeft <= 0) {
      // 已达成通关条件（妖王伏诛/西行功成/无尽末波）后死亡 → 按通关结算
      _finish(cleared: _bossDefeated);
      return;
    }
    _revivePending = true;
    pauseEngine();
    var confirmed = false;
    try {
      confirmed = await controller.onRevivePrompt(reviveCost);
    } catch (e, st) {
      confirmed = false;
      ErrorReporter.report(e, st, module: 'games.journey', level: 'warning');
    }
    // 等待弹窗期间可能因放弃/超时终局，await 返回后必须复检，
    // 终局后不再改动血量/次数，避免结算后还魂污染已结束的对局。
    if (_ended) {
      _revivePending = false;
      return;
    }
    if (confirmed) {
      doRevive();
    } else {
      _revivePending = false;
      // 已达成通关条件后拒绝还魂 → 同样按通关结算
      _finish(cleared: _bossDefeated);
    }
  }

  /// 还魂功德价（§3）：与进度服务同源（基准价×当前角色等级并封顶），
  /// 配置快照未就绪时回落内置基准与封顶。
  int get reviveCost => config?.reviveCostFor(_charLv) ??
      (kJourneyReviveMeritBase * _charLv).clamp(0, kJourneyReviveMeritCap);
}
