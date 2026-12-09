part of 'journey_flame_game.dart';

/// 恢复门禁：点继续/选卡只解除界面，世界保持时停，玩家按下摇杆才恢复，
/// 消除两次操作之间世界自行推进的时间差。
mixin JourneyResumeGateMixin on FlameGame {
  JourneyBattleController get controller;

  bool _resumeOnJoystick = false;

  /// 引擎是否正等待摇杆接管（HUD 提示与恢复判定依据）。
  bool get resumeOnJoystick => _resumeOnJoystick;

  /// 进入等待接管态：恢复引擎循环以维持画布重绘，世界推进由 update 的
  /// 等待门禁冻结，避免选卡弹窗关闭后画布停止重绘露出底色。
  void armJoystickResume() {
    _resumeOnJoystick = true;
    controller.hud.awaitingJoystick.value = true;
    resumeEngine();
  }

  /// 玩家按下摇杆：正式恢复对局，同一手势同时开始驱动移动。
  void resumeFromJoystick() {
    if (!_resumeOnJoystick) return;
    _resumeOnJoystick = false;
    controller.hud.awaitingJoystick.value = false;
    // 进入等待态时已恢复引擎循环；仅当等待期间被其它流程再次暂停才补恢复。
    if (paused) resumeEngine();
  }
}

/// 对局生命周期（extension，同 library 访问宿主私有成员）：
/// 击杀结算、通关条件达成、主动结算、三选一应用、死亡与还魂、浮动文字。
extension JourneyLifecycle on JourneyFlameGame {
  // ---- 伤害/击杀（damage part 调用）----
  /// [settle]=false 只做清理不结算收益（金角银角羁绊先倒者等待救援）；
  /// [bossFlow]=false 跳过多场战/伏诛分支（羁绊双杀由配对状态机统一触发结束）。
  void onMonsterKilled(
    JourneyMonsterComponent m, {
    bool settle = true,
    bool bossFlow = true,
  }) {
    // 施法者死亡即断开持续伤害来源，避免死源残留期间反震/破盾加成指向空壳
    if (identical(player.skillDotOwner, m)) player.skillDotOwner = null;
    // 结算快照取走后不再改写局内计数与掉落
    if (_ended) return;
    // 变化术/分瓣梅花的假身不计入击杀、功德、图鉴与掉落
    if (m.isDecoy) return;
    // 施法者死亡后清掉它在途的弹道/预警/领域，避免死后延迟技仍命中
    bossSkillLayer.clearByOwner(m);
    if (!settle) return;
    _kills++;
    controller.hud.kills.value = _kills;
    // 分类型击杀累计（击杀图鉴数据源；妖怪/妖王共用 model.code）
    killsByCode.update(m.model.code, (v) => v + 1, ifAbsent: () => 1);

    // 妖王固定功德入账（merit_drop 配置列，计入铜钱明细）
    if (m.model.meritDrop > 0) {
      addMeritCoins(m.model.meritDrop);
    }

    // 悟空「大圣威压」：击杀按光环参数概率触发短暂转速增益
    // （proc_rate 触发概率 / buff_sec 增益时长，aura_params 后台可配）
    if (character.code == 'wukong' &&
        rng.nextDouble() < character.auraNum('proc_rate', 0.20)) {
      _wukongBuffTimer = character.auraNum('buff_sec', 3.0);
      // GameAudio.instance.journeyAura();
    }

    // 身外身法（wukong 特殊能力）：每击杀 N 只触发 M 秒临时分身+转速
    // （N/M 取角色光环参数 aura_params.kill_count/duration，后台可配）
    if (hasAbility('wukong')) {
      _shenfenKills++;
      if (_shenfenKills >=
          character.auraNum('kill_count', 30).round()) {
        _shenfenKills = 0;
        _shenfenTimer = character.auraNum('duration', 10);
        spawnFloatText(
          player.position + Vector2(0, -36),
          '身外身法',
          const Color(0xFFE8C470),
        );
        // GameAudio.instance.journeyAura();
      }
    }

    // 紫金宝葫（jinjiao 特殊能力）：精英/妖王被杀收入宝葫炼化，
    // 回复 15% 最大生命且本局攻击 +3%/层（钳 20 层即上限 +60%）。
    // 无尽妖潮按波限流：每波炼化上限 endless_boss_refine_per_wave
    // （回血+叠层共用配额，超出不触发），防止海量妖王下无限回血秒满层。
    if (hasAbility('jinjiao') && (m.model.isElite || m.model.isBoss)) {
      final refineAllowed = !_isEndless(this) ||
          _jinjiaoWaveRefines <
              (config?.endlessBossRefinePerWave ??
                  kJourneyEndlessBossRefinePerWave);
      if (refineAllowed) {
        if (_isEndless(this)) _jinjiaoWaveRefines++;
        final maxStacks =
            battleNum('ability', 'jinjiao_max_stacks', 20).round();
        final lit = _jinjiaoStacks < maxStacks;
        if (lit) _jinjiaoStacks++;
        player.heal(player.maxHp *
            battleNum('ability', 'jinjiao_heal_per_stack', 0.15));
        final stackPct = (_jinjiaoStacks *
                battleNum('ability', 'jinjiao_per_stack', 0.03) *
                100)
            .round();
        spawnFloatText(
          player.position + Vector2(0, -36),
          lit
              ? '紫金宝葫 · 攻击 +$stackPct%'
              : '紫金宝葫 · 已满层',
          const Color(0xFFE8C470),
        );
      }
    }

    spawnLoot(this, m);

    // 多场妖王战（如「三打白骨精」）：打完一场增强再战，末场进伏诛抉择
    // 羁绊双杀由配对状态机统一触发结束，跳过此处避免单只先行伏诛。
    if (bossFlow && m == boss && !_ended) {
      // 大血条由每帧 syncBossHud 按存活妖王收起；末场伏诛后罗盘与妖王点
      // 一并熄灭，多场战重生时再置回 true。
      controller.hud.bossPresent.value = false;
      // 逐战编排有行时以编排行数为准，避免漏配 boss_fights 导致后半段
      // 编排场次不生效；无编排则沿用关卡原字段，行为与改造前一致。
      final fightRows = level.id.isEmpty
          ? const <JourneyLevelBossFightModel>[]
          : config?.bossFightsOf(level.id) ?? const <JourneyLevelBossFightModel>[];
      final totalFights =
          fightRows.isNotEmpty ? fightRows.length : (level.bossFights > 1 ? level.bossFights : 1);
      if (_bossStage < totalFights - 1) {
        _bossStage++;
        // 妖王阵亡→复活/新妖王降临冷却：罗盘位展示倒计时常显，归零由
        // tickBossRespawnCountdown 触发据点重生（如「三打白骨精」击败一场
        // 后冷却再刷新，避免瞬间满血重现打断节奏）
        _bossRespawnCountdown =
            (config?.bossRespawnCdSec ?? kJourneyBossRespawnCdSec).toDouble();
        final secs = _bossRespawnCountdown.round();
        controller.hud.bossSpawnIn.value = secs;
        controller.hud.banner.value = '妖王兵解 · $secs 秒后重现';
      } else {
        _onBossFinalKill();
      }
    }
    // 接战妖王阵亡即退出交战态；其横幅由每帧 syncBossHud 收起，
    // 队列中其余妖王顺位上移（多妖王同场语义）。
    if (m.model.isBoss && m._aggro) {
      m._aggro = false;
    }
    // 无尽妖潮：天赋点按**波内首杀妖王**掷 1 次（talent_drop_rate 可配），
    // 后续妖王击杀不再重复掷——配额制下单波妖王可达数十只，逐只掷率
    // 会使天赋点期望随配额线性膨胀。首杀判定=宝葫/掉落结算后波内击杀
    // 计数恰为 1（spawnLoot 先于本段递增 _endlessBossKilled）。
    if (_isEndless(this) && m.model.isBoss && !_ended) {
      if (_endlessBossKilled == 1) {
        final rate = config?.talentDropRate ?? kJourneyTalentDropRate;
        if (rng.nextDouble() < rate) {
          dart_async.unawaited(
            JourneyProgressService.instance.grantTalentDrop().then((granted) {
              if (_ended) return;
              if (granted) {
                spawnFloatText(
                  m.position, '天赋点掉落 +1', const Color(0xFFE8C470));
              }
            }),
          );
        }
      }
    }
  }

  /// 满足通关条件（末场妖王伏诛/西行功成/无尽末波）：**不主动结算**——
  /// 置标记亮出「结算」按钮，游玩照常；是否结算由玩家决定。
  void _markClearedAvailable(String bannerText, {bool showSettleHint = true}) {
    _bossDefeated = true;
    controller.hud.bossDefeated.value = true;
    controller.hud.banner.value =
        showSettleHint ? '$bannerText · 可随时结算' : bannerText;
  }

  /// 末场妖王伏诛：按 journey_globals.talent_drop_rate 概率掉落天赋点
  /// （全账号共享天赋点池 +1，入账异步不阻塞横幅）；横幅按实际入账结果
  /// 定稿（未入账时不虚报掉落）。
  void _onBossFinalKill() {
    final rate = config?.talentDropRate ?? kJourneyTalentDropRate;
    if (rng.nextDouble() >= rate) {
      _markClearedAvailable('妖王已伏诛');
      return;
    }
    dart_async.unawaited(
        JourneyProgressService.instance.grantTalentDrop().then((granted) {
      if (_ended) return;
      if (granted) {
        _markClearedAvailable('妖王已伏诛 · 天赋点 +1', showSettleHint: false);
      } else {
        _markClearedAvailable('妖王已伏诛');
      }
    }));
    _markClearedAvailable('妖王已伏诛');
  }

  /// 主动结算（「结算」按钮/暂停面板「提前结算」）：走通关结算路径。
  void settleNow() => _finish(cleared: true);

  /// 基础属性卡单卡结算：常规升级卡与幻影进场自选共用此口径，保证选卡
  /// 数值、生命复利与攻击封顶两处完全一致（table 值优先、内置兜底）。
  /// 批量注入时传 refreshGrade=false，由调用方在循环结束后统一刷新品阶。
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

  /// 浮动文字（暴击会心/功德/还魂/炼化等关键事件），渲染见 fx part。
  void spawnFloatText(Vector2 pos, String text, Color color) {
    fxLayer.spawnFloatText(pos, text, color);
  }

  /// 致盲未命中提示：颜色取负面态色表中的致盲项，按间隔节流防刷屏。
  void spawnBlindMissText(Vector2 pos) {
    if (_elapsed - _lastBlindMissTextAt < 0.8) return;
    _lastBlindMissTextAt = _elapsed;
    spawnFloatText(pos, '未命中', JourneyTheme.debuffBlind);
  }

  /// 局内功德支出（三选一刷新）：只动本局功德，不触碰全局功德余额。
  /// 余额不足返回 false，不扣款；成功同步 HUD 后返回 true。
  bool spendMeritCoins(int cost) {
    if (cost <= 0 || _meritCoins < cost) return false;
    _meritCoins -= cost;
    controller.hud.meritCoins.value = _meritCoins;
    return true;
  }

  void addMeritCoins(int coins) {
    // 每日游历局内功德上限：达 meritCap 后停止增长（仍可继续割草），
    // 与局内角色等级 99 满级停涨同源；其余模式按实际获取累计。
    if (level.kind == 'daily') {
      final cap = config?.meritCap ?? 9999;
      final next = _meritCoins + coins;
      _meritCoins = next > cap ? cap : next;
    } else {
      _meritCoins += coins;
    }
    controller.hud.meritCoins.value = _meritCoins;
  }

  /// 汲取入账：按最近 1s 滑动窗口把合计回复钳到最大生命 10%，
  /// 禁疗/满血时不占用窗口额度，避免额度被无效回复消耗。
  void addLifestealHeal(double amount) {
    if (amount <= 0) return;
    if (player.healBlockTimer > 0 || player.hp >= player.maxHp) return;
    final cutoff = _elapsed - 1.0;
    while (_lifestealHeals.isNotEmpty &&
        _lifestealHeals.first.$1 <= cutoff) {
      _lifestealHeals.removeAt(0);
    }
    var used = 0.0;
    for (final entry in _lifestealHeals) {
      used += entry.$2;
    }
    final cap = player.maxHp *
        battleNum('weapon', 'lifesteal_sec_cap', kJourneyLifestealSecCapRatio);
    final room = math.max(player.maxHp - player.hp, 0.0);
    final granted = math.min(
      amount,
      math.min(math.max(cap - used, 0.0), room),
    );
    if (granted <= 0) return;
    _lifestealHeals.add((_elapsed, granted));
    player.heal(granted);
  }

  /// 乾坤获盾入账：全局冷却节流，每次获盾后冷却内不再获盾，
  /// 回盾速率=单次点数/冷却，与扇叶数、命中频率解耦。满盾不占用冷却，
  /// 冷却时刻与 _elapsed 同源、暂停期同步冻结。
  void addQiankunShield(double amount) {
    if (amount <= 0) return;
    if (player.shield >= player.maxHp) return;
    final cd = battleNum('weapon', 'qiankun_shield_cd', kJourneyQiankunShieldCd);
    if (cd <= 0) {
      player.gainShield(amount);
      return;
    }
    if (_elapsed < _qiankunShieldReadyAt) return;
    _qiankunShieldReadyAt = _elapsed + cd;
    player.gainShield(amount);
  }

  /// 终局清场：撤除在途技能实体与幻影，停更并解除接管等待。
  void _closeRuntime() {
    _ended = true;
    bossSkillLayer.clearAll();
    clearBossArrivalPhantom(this);
    _endlessBossArrival = null;
    controller.hud.debuffs.reset();
    _resumeOnJoystick = false;
    controller.hud.awaitingJoystick.value = false;
    pauseEngine();
  }

  /// 主动放弃：标记终局并清场，不弹结算浮层；
  /// 由对局页按失败口径补记西行记录后退出。
  void markAbandoned() {
    if (_ended) return;
    _closeRuntime();
  }

  void _finish({required bool cleared}) {
    if (_ended) return;
    _closeRuntime();
    // 首通判定基准=进关时最远记录
    final firstClear = level.levelNo > controller.farthestAtStart;
    // 通关奖励：首通发 firstClearMerit；重复通关也发——
    // boss 关(firstClearMerit>0)给首通 30%，普通关(firstClearMerit=0)给固定 10；
    // 无尽/游历(levelNo<=0)不重复发（首通本就不计）。
    final clearBonus = !cleared
        ? 0
        : firstClear
            ? level.firstClearMerit
            : (level.levelNo <= 0
                ? 0
                : (level.firstClearMerit > 0
                    ? (level.firstClearMerit *
                            battleNum('economy', 'repeat_clear_ratio', 0.3))
                        .round()
                    : battleNum('economy', 'repeat_clear_flat', 10)
                        .round()));
    controller.onFinished(
      cleared: cleared,
      kills: _kills,
      meritFromCoins: _meritCoins,
      meritClearBonus: clearBonus,
      durationSec: _elapsed.round(),
    );
  }
}
