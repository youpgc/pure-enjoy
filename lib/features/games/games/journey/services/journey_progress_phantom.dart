part of 'journey_progress_service.dart';

/// 西行·幻影试炼进度：分层跨天 gate、周目推进与通关额外奖励。
/// 以 part 形式访问宿主私有进度状态，与天赋/解锁扩展同范式。
extension JourneyProgressPhantom on JourneyProgressService {
  /// 当前周目已通过的最高层序（0..11）。
  int get phantomTierCleared => _state.phantomTierCleared;

  /// 当前周目（从 1 起）。
  int get phantomCycle => _state.phantomCycle;

  /// 今日（北京日期）是否已通关过一层幻影：通过后当日不可再挑战下一层。
  bool get phantomClearedToday =>
      _state.phantomLastClearDate == journeyBjDateKey();

  /// 下一个可挑战层序：从已启用层序集合中取大于已清层的最小层，没有更大层
  /// 则回第 1 层。后台若禁用中间层，不能用「已清层+1」推算——那会指向
  /// 不存在的层，导致选场页没有任何可挑战卡片而永久卡死。
  /// 真正能否进入还要过跨天 gate（[phantomClearedToday]）。
  int phantomNextTier(List<int> availableTiers) {
    final tiers = availableTiers.where((t) => t > 0).toList()..sort();
    if (tiers.isEmpty) return 1;
    for (final tier in tiers) {
      if (tier > _state.phantomTierCleared) return tier;
    }
    return tiers.first;
  }

  /// 通关一层幻影后推进进度：写入通过层序与当日日期，通满 [totalTiers]
  /// 层则周目 +1、层序归零（自动回第 1 层，强度随周目递增）。
  /// 功德/天赋点由 [settlePhantomRewards] 发放，这里只推进 gate 与周目状态。
  Future<void> advancePhantomTier(int clearedTier, int totalTiers) async {
    await ensureLoaded();
    // 通满末层：必须无条件归零并重开周目。归零后的 0 不能被下面「只推进
    // 更深层」的 max 守卫吞掉——否则层序停在满层、下一周目又从末层起算，
    // 玩家会永远卡在最后一层反复刷周目。
    if (totalTiers > 0 && clearedTier >= totalTiers) {
      _state = _copyState(
        phantomCycle: _state.phantomCycle + 1,
        phantomTierCleared: 0,
        phantomLastClearDate: journeyBjDateKey(),
      );
      await _persist();
      return;
    }
    // 同周目内只推进更深层；重复刷已过层不回退进度，但当日 gate 仍写入。
    final nextCleared = clearedTier > _state.phantomTierCleared
        ? clearedTier
        : _state.phantomTierCleared;
    _state = _copyState(
      phantomTierCleared: nextCleared,
      phantomLastClearDate: journeyBjDateKey(),
    );
    await _persist();
  }

  /// 幻影试炼通关奖励：功德按底值×周目系数发放，天赋点按场次配置入池，
  /// 场次关联的成就 code 同时写本地缓存与远端 user_game_achievements。
  /// 与 [settleRun] 的对局功德分开，本方法只处理「通关额外奖励」，
  /// 调用方先完成常规对局结算。
  /// 返回 (实际发放功德, 实际发放天赋点)。
  Future<(int, int)> settlePhantomRewards({
    required int rewardMerit,
    required int rewardTalent,
    double cycleFactor = 1.0,
    String achievementCode = '',
  }) async {
    await ensureLoaded();
    final merit = (rewardMerit * cycleFactor).round().clamp(0, 1 << 30);
    final talent = rewardTalent.clamp(0, 100);
    final newBalance = _state.meritBalance + merit;
    final record = JourneyMeritRecordModel(
      id: const Uuid().v4(),
      delta: merit,
      balanceAfter: newBalance,
      sourceType: 'phantom_clear',
      refType: 'phantom',
      refId: achievementCode.isEmpty ? 'trial' : achievementCode,
      remark: '幻影试炼通关奖励',
      createdAt: journeyBjNow(),
    );
    final unlocked = achievementCode.isEmpty
        ? _state.unlockedAchievements
        : Set<String>.of(_state.unlockedAchievements)
      ..add(achievementCode);
    _state = _copyState(
      meritBalance: newBalance,
      totalMeritEarned: _state.totalMeritEarned + (merit > 0 ? merit : 0),
      talentPool: _state.talentPool + talent,
      meritRecords: <JourneyMeritRecordModel>[record, ..._state.meritRecords]
          .take(JourneyProgressService._recordLimit)
          .toList(),
      unlockedAchievements: unlocked,
    );
    await _persist();
    JourneyProgressSync.syncMeritRecord(record);
    // 成就远端落库：本地缓存只是离线可见的镜像，user_game_achievements
    // 才是跨设备真源。未登录/成就未配置时静默跳过，不影响本次发奖。
    if (achievementCode.isNotEmpty) {
      final userId = AuthService.instance.currentUserId;
      final gameId = JourneyConfigService.instance.cached?.gameId ?? '';
      if (userId != null && gameId.isNotEmpty) {
        await JourneyAchievementSync.unlockAchievementByCode(
          gameId: gameId,
          userId: userId,
          code: achievementCode,
        );
      }
    }
    return (merit, talent);
  }
}
