part of 'pet_home_screen.dart';

// 本文件是 State 的 part + extension，其中的 setState 运行期完全合法（同库、
// 就是 _PetHomeScreenState 的实例方法），但 @protected 规则不识别 extension 成员
// 会误报 invalid_use_of_protected_member。搬回 State 类会顶破 500 行拆分，故整文件豁免。
// ignore_for_file: invalid_use_of_protected_member

/// 宠物主页交互动作（part）：统一动作包装 `_run`、喂食/抚摸回调、孵化流程、
/// 子页跳转、属性面板、历险四态（分流/领取/召回）。浮层构建见 `_PetHomeLayout`。
extension _PetHomeActions on _PetHomeScreenState {
  Future<void> _run(Future<String?> Function() action,
      {String? successMsg, PetAction? anim}) async {
    if (_busy) return;
    setState(() => _busy = true);
    final err = await action();
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) {
      showPetToast(context, petRpcErrorText(err));
      return;
    }
    if (anim != null) _playAction(anim);
    if (successMsg != null) {
      showPetToast(context, successMsg);
    }
    _load();
    // 照料动作成功的插叙事件（§3.6 action_done；喂食/抚摸走本包装）
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _maybeShowEvent(kPetEventContextActionDone));
  }

  /// 播放一次性动作（动作机按优先级/防抖裁决，被拒时静默跳过不打断当前演出）
  void _playAction(PetAction action) {
    if (!_machine.request(action)) return;
    _cue(action);
    setState(() {});
  }

  /// 动作 → 舞台演出（粒子 + 音效 + 触感；进化给光柱+光环双特效）
  ///
  /// 粒子色与音效是表现层固定选择（爱心必须粉、进食必须咀嚼声），不跟随
  /// App 主题，与"数值/阈值一律读 pet_config"的口径无关。
  void _cue(PetAction action) {
    final primary = Theme.of(context).colorScheme.primary;
    switch (action) {
      case PetAction.petted:
        _fx.emit(PetFxKind.hearts, const Color(0xFFFF7D9F));
        PetAudio.instance.petted();
      case PetAction.eat:
        _fx.emit(PetFxKind.crumbs, const Color(0xFFC99A5B));
        PetAudio.instance.eat();
      case PetAction.happy:
        _fx.emit(PetFxKind.stars, const Color(0xFFFFC94D));
        PetAudio.instance.happy();
      case PetAction.sleep:
        _fx.emit(PetFxKind.zzz, Colors.white);
      case PetAction.evolve:
        _fx.emit(PetFxKind.beam, primary);
        _fx.emit(PetFxKind.ring, primary);
        PetAudio.instance.evolve();
      case PetAction.idle:
      case PetAction.walk:
      case PetAction.sad:
        break;
    }
  }

  /// 动作播完回落环境态（由 [PetLivingArt] 计时回调）
  void _onActionEnd(PetAction action) {
    _machine.finish(action);
    if (mounted) setState(() {});
  }

  /// 批量喂养（§6.3 高级食盆解锁后）：长按喂食键触发——逐宠分流
  /// （免费额度优先 → 额度尽落口粮；冷却中/已饱跳过防误触烧粮）。
  /// 未解锁时服务端拒绝并引导商城。结果以摘要 Toast 呈现。
  Future<void> _onFeedAllTap() async {
    if (_busy) return;
    setState(() => _busy = true);
    final (data, err) = await PetRpc.feedAll();
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null || data == null) {
      showPetToast(context, petRpcErrorText(err));
      return;
    }
    int n(String k) => (data[k] as num?)?.toInt() ?? 0;
    final parts = <String>[];
    if (n('free') > 0) parts.add('已喂食 ${n('free')}');
    if (n('item') > 0) parts.add('口粮 ${n('item')}');
    if (n('full') > 0) parts.add('已饱 ${n('full')}');
    if (n('cooldown') > 0) parts.add('刚喂过 ${n('cooldown')}');
    if (n('no_food') > 0) parts.add('口粮不足 ${n('no_food')}');
    if (n('error') > 0) parts.add('失败 ${n('error')}');
    showPetToast(context,
        parts.isEmpty ? '没有需要喂养的伙伴' : '一键喂养：${parts.join(' · ')}');
    _load();
  }

  // ---------- 喂食（免费额度 与 背包口粮 分流） ----------

  /// 喂食钮统一入口
  ///
  /// 免费额度可用（无冷却 + 当日次数未尽）→ 走免费档；否则弹口粮浮层改吃背包
  /// 道具（服务端 `rpc_pet_feed` 道具档：不占免费次数、不受冷却限制）。
  /// 只有"吃饱了"（`pet_config.feed_full_hunger`）才置灰，见 `_budget.isFull`。
  Future<void> _onFeedTap() async {
    final pet = _currentPet;
    // 历险中静默阻断（按钮已禁用，此处防口粮浮层等旁路；不弹提示
    //）
    if (pet == null || _busy || pet.status == PetPetStatus.adventuring) return;
    if (_budget.feedFreeAvailable) {
      await _run(() => PetRpc.feed(pet.id),
          successMsg: _feedMsg, anim: PetAction.eat);
      return;
    }
    if (await showPetFeedSheet(context, pet.id, full: _budget.isFull) &&
        mounted) {
      _playAction(PetAction.eat);
      _load();
      // 道具喂养成功同样是照料动作（§3.6 action_done）
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _maybeShowEvent(kPetEventContextActionDone));
    }
  }

  // ---------- 孵化（诞生弹窗 + 刷新） ----------

  /// 即开首颗蛋 → 诞生弹窗（基础型形象大图）→ 确认后刷新宠物信息
  ///
  /// 全程持 `_busy`：本流程含两次 await（取蛋列表 + 孵化 RPC），无防重入会
  /// 在慢网下被连点成"对同一颗蛋发起两次孵化"。
  Future<void> _hatchFirstEgg() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await _hatchFirstEggInner();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _hatchFirstEggInner() async {
    final (eggs, err) = await PetRpc.fetchEggs();
    if (err != null) {
      if (mounted) {
        showPetToast(context, petRpcErrorText(err));
      }
      return;
    }
    PetEggModel? target;
    for (final e in eggs) {
      if (e.isInstant) {
        target = e;
        break;
      }
    }
    if (target == null) {
      if (!mounted) return;
      // P2：只剩等待型蛋（传说蛋需计时）时不再死路一条，转孵蛋页处理
      if (eggs.isEmpty) {
        showPetToast(context, '背包里还没有蛋');
        return;
      }
      _openEggs();
      return;
    }
    // 初始蛋自选种属：选系孵化，未开启自选走固定产出原路
    PetHatchResultModel? result;
    if (target.poolCode == 'initial_ssr') {
      result = await hatchInitialEggWithChoice(context, eggId: target.id);
      if (!mounted) return;
      if (result == null) return; // 用户取消或孵化失败（已提示）
    } else {
      final (r, hatchErr) = await PetRpc.hatchEgg(target.id);
      if (!mounted) return;
      if (hatchErr != null || r == null) {
        showPetToast(context, petRpcErrorText(hatchErr));
        return;
      }
      result = r;
    }
    // 图片权重：展示基础型形象大图（idle 首帧透明底，未登记种属回退静态底图）
    await showPetBirthDialog(
      context,
      img: petPortraitArt(result.speciesCode),
      result: result,
    );
    if (!mounted) return;
    // 弹窗关闭后再演出正向反馈（§11.3：happy 并入 petted，单槽位）
    _playAction(PetAction.petted);
    // 点击确认后刷新宠物信息
    _load();
  }

  // ---------- 页面跳转（统一 _push 返回后刷新总览） ----------

  void _push(Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page))
        .then((_) => _load());
  }

  void _openBag() => _push(PetBagScreen(petId: _currentPet?.id));

  void _openShop() => _push(PetShopScreen(
      goldBalance: _summary?.wallet.goldBalance ?? 0,
      petId: _currentPet?.id));

  void _openQuests() => _push(const PetQuestsScreen());

  /// 签到弹窗（历险地图弹窗同款形态）：宠物模块独享签到，返回后刷新总览（金币可能变化）
  void _openCheckin() {
    if (_sheetOpen) return;
    _sheetOpen = true;
    showPetCheckinSheet(context).whenComplete(() {
      _sheetOpen = false;
      if (mounted) _load();
    });
  }

  /// 道具快捷弹层（右列抚摸下入口）：只列可用消耗品、点击即用；
  /// 每次使用经 onChanged 失效总览（金币/饱食/心情都可能变化）。
  /// 弹层内自带使用级防重（_busyId），此处闸的是入口重复点击防叠层。
  void _showQuickItems() {
    if (_sheetOpen) return;
    _sheetOpen = true;
    showPetQuickItemsSheet(context, petId: _currentPet?.id, onChanged: () {
      PetService.instance.invalidateSummary();
    }).whenComplete(() {
      _sheetOpen = false;
      if (mounted) _load();
    });
  }

  void _openWallet() => _push(const PetWalletScreen());

  /// 寄养仓库（养育格 <-> 寄养格搬运；寄养格未开启时页内引导商城扩容）
  void _openFoster() => _push(const PetFosterScreen());

  /// 成就（P2）：进入即幂等对齐一次服务端进度
  void _openAchievements() => _push(const PetAchievementsScreen());

  /// 图鉴（§收集）：收集总览，只读
  void _openDex() => _push(const PetDexScreen());

  /// 繁育（P2）：未开通时页内给商城直达，不在主页做二次判断
  void _openBreed() => _push(const PetBreedScreen());

  /// 场景主题面板（§11.1）：自取数 + 购买/切换，返回最新激活码
  Future<void> _openThemes() async {
    final active = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => PetThemeSheet(active: _activeScene),
    );
    if (active != null && active != _activeScene && mounted) {
      // 先解码后切码：新主题首帧不闪旧图/白屏（与初载门禁同一约束）
      await _ensureSceneReady(active);
      if (!mounted) return;
      setState(() => _activeScene = active);
      _load(); // 购买扣了金币，首页金币徽章需要新余额
    }
  }

  /// 孵蛋（P2：即开 + 等待孵化双通道；入口亦在背包的蛋行）
  void _openEggs() => _push(const PetEggScreen());

  /// 养成（P2：进化 + 特性洗练），带上当前展示的这只
  void _openGrowth() => _push(PetGrowthScreen(petId: _currentPet?.id));

  /// 属性面板（四维/健康/性格/加点；加点成功回调刷新总览，面板内另给养成直达）
  void _openAttributes() {
    final pet = _currentPet;
    if (pet == null) return;
    showPetAttributesSheet(context,
        pet: pet,
        config: _summary?.config,
        onChanged: _load,
        onGrowth: _openGrowth);
  }

  /// 历险改浮卡弹窗：不再整页跳转,弹窗关闭后刷新总览
  void _openAdventure() {
    final pet = _currentPet;
    if (pet == null) {
      showPetToast(context, '先孵化一只宠物才能游历');
      return;
    }
    showPetAdventureSheet(
      context,
      petId: pet.id,
      petName: pet.name,
      petSpeciesCode: pet.speciesCode,
      petStage: pet.stage,
      adventure: _currentAdventure,
      tiers: _tierList(),
      petLevel: pet.level,
      petAttrs: pet.attributes,
      petHealth: pet.health,
      healthThreshold: _budget.cfg('adventure_health_threshold'),
      petHunger: pet.hunger,
      petMood: pet.mood,
      hungerThreshold: _budget.cfg('adventure_hunger_threshold'),
      moodThreshold: _budget.cfg('adventure_mood_threshold'),
    ).then((_) => _load());
  }

  // ---------- 主页历险交互（helper 见 pet_home_adventure.dart） ----------

  // 横幅点击分流：待救助 → 跳历险页救助视图（endAt 已过
  // 不能再走 claim——服务端拒 PET_ADV_NOT_ONGOING，原逻辑在此卡死）；历险结束
  // （到点未领）→ 领取奖励弹窗；仍在历险中 → 跳历险详情页查看进度/归来倒计时
  VoidCallback _bannerTap() {
    final adv = _currentAdventure;
    if (adv == null) return _openAdventure;
    if (adv.status == PetAdventureStatus.awaitingRescue) return _openAdventure;
    final finished =
        adv.endAt != null && !DateTime.now().isBefore(adv.endAt!);
    return finished ? () => _runAdventure(claimAdventureResult) : _openAdventure;
  }

  /// 历险动作统一入口：归来领取（弹窗）/ 召回确认（无奖励中断），完成后刷新
  Future<void> _runAdventure(AdventureAction run) async {
    final adv = _currentAdventure; // 与按钮同源（per-pet），防陈旧校验保留
    if (adv == null || _busy) return;
    // 归属防陈旧校验保留（id 须与当前宠一致）：点击到执行之间 summary 可能
    // 已被刷新，该宠历险可能已结束/易主，不一致即忽略本次触发
    final pet = _currentPet;
    if (pet != null && adv.petId != pet.id) return;
    if (!adv.usable) {
      showPetToast(context, '游历信息走丢了，刷新一下再试试');
      return;
    }
    if (await run(context, adv.id) && mounted) _load();
  }

  /// 右列历险钮四态（历险/召回/领取/救助，分支逻辑见 petAdventureRailButton）；
  /// adv 按当前宠过滤——B 宠在场时不再显示 A 宠历险的召回/领取态
  Widget _adventureButton() => petAdventureRailButton(
      adv: _currentAdventure,
      openAdventure: _openAdventure,
      claimResult: () => _runAdventure(claimAdventureResult),
      recall: () => _runAdventure(recallAdventureConfirmed));

  List<Map<String, dynamic>> _tierList() {
    final raw = _summary?.config['adventure_tiers'];
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return const [];
  }
}
