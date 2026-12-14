part of 'journey_progress_service.dart';

/// 推荐组合累计通关局数解析：本地/远端 jsonb 均为 code→次数。
/// 结构异常时返回空映射，不污染既有进度。
Map<String, int> _parseBuildRunCounts(dynamic raw) {
  if (raw is! Map<String, dynamic>) return const <String, int>{};
  final parsed = <String, int>{};
  raw.forEach((code, value) {
    final count = value is num ? value.toInt() : 0;
    if (code.isNotEmpty && count > 0) parsed[code] = count;
  });
  return parsed;
}

/// 结算快照的法宝列表转编码集合；结构异常返回空集。
Set<String> _codeSet(dynamic raw) => raw is List
    ? raw.map((e) => e.toString()).toSet()
    : const <String>{};

/// 西行·推荐组合玩法结算：按本局持有的三类必带判定方案达成，
/// 达成后解锁成就、发一次性功德并免功德解锁目标。
/// 独立 part 访问宿主私有进度状态，避免第二份真源。
extension JourneyProgressBuild on JourneyProgressService {
  /// 通关结算后调用：先累加命中方案的通关局数，再逐条判定附加条件。
  /// 未通关不计数、不判定；未登录/配置未就绪静默返回。
  Future<void> settleBuildPresets({
    required Map<String, dynamic>? runDetail,
    required bool cleared,
  }) async {
    if (!cleared || runDetail == null) return;
    await ensureLoaded();
    final presets = JourneyConfigService.instance.cached?.buildPresets ??
        const <JourneyBuildPresetModel>[];
    if (presets.isEmpty) return;
    final slots = runDetail['weapon_slots'];
    if (slots is! Map) return;
    final heldSlots = slots.keys.map((k) => k.toString()).toSet();
    final heldPassives = _codeSet(runDetail['passives']);
    final heldEffects = _codeSet(runDetail['effects']);
    final usedCharacter = runDetail['character_code']?.toString() ?? '';

    final counts = <String, int>{..._state.buildRunCounts};
    final hits = <JourneyBuildPresetModel>[];
    for (final preset in presets) {
      // 三类必带各自子集匹配；空类自动满足（空集合 every 恒真）。
      // 三类全空且无附加条件的方案无区分度，跳过避免白送奖励。
      if (preset.requiredSlots.isEmpty &&
          preset.requiredPassives.isEmpty &&
          preset.requiredEffects.isEmpty &&
          preset.extraConditions.isEmpty) {
        continue;
      }
      if (!preset.requiredSlots.every(heldSlots.contains)) continue;
      if (!preset.requiredPassives.every(heldPassives.contains)) continue;
      if (!preset.requiredEffects.every(heldEffects.contains)) continue;
      // 出战角色可选项：填了才要求本局角色一致，空则不限制。
      if (preset.requiredCharacter.isNotEmpty &&
          preset.requiredCharacter != usedCharacter) {
        continue;
      }
      hits.add(preset);
      counts[preset.code] = (counts[preset.code] ?? 0) + 1;
    }
    if (hits.isEmpty) return;
    _state = _copyState(buildRunCounts: counts);
    await _persist();

    final userId = AuthService.instance.currentUserId;
    final gameId = JourneyConfigService.instance.cached?.gameId ?? '';
    if (userId == null || gameId.isEmpty) return;
    await syncUnlockedAchievements();
    for (final preset in hits) {
      await _tryGrantPreset(preset, userId: userId, gameId: gameId);
    }
  }

  /// 单方案判定与发奖：附加条件全满足且成就未点亮才推进。
  /// 先发奖落盘、后点亮成就；点亮失败时重入凭发奖标记跳过发奖只补点亮，
  /// 避免「点亮成功但发奖中断」造成功德永久漏发。
  Future<void> _tryGrantPreset(
    JourneyBuildPresetModel preset, {
    required String userId,
    required String gameId,
  }) async {
    // 成就码为非空时以远端点亮态为幂等真源（发奖前已 syncUnlockedAchievements
    // 回拉）；成就码为空时无点亮态可依，退回本地发奖标记判重，避免静默漏发。
    if (preset.achievementCode.isEmpty
        ? _state.grantedBuildPresets.contains(preset.code)
        : _state.unlockedAchievements.contains(preset.achievementCode)) {
      return;
    }
    for (final condition in preset.extraConditions) {
      if (!await _buildConditionMet(condition, preset.code, userId)) return;
    }
    await _grantBuildReward(preset, userId);
    final unlocked = await JourneyAchievementSync.unlockAchievementByCode(
      gameId: gameId,
      userId: userId,
      code: preset.achievementCode,
    );
    if (!unlocked) return;
    _state = _copyState(
      unlockedAchievements: <String>{
        ..._state.unlockedAchievements,
        preset.achievementCode,
      },
    );
    await _persist();
  }

  /// 附加条件判定：未知类型一律不满足，后台误配不会白送奖励。
  /// boss_kills 需远端真源，未指定妖王编码时也不满足。
  Future<bool> _buildConditionMet(
    JourneyBuildCondition condition,
    String presetCode,
    String userId,
  ) async {
    final value = condition.value;
    switch (condition.type) {
      case 'total_kills':
        return value <= _state.totalKills;
      case 'level_cleared':
        return value <= _state.farthestLevelNo;
      case 'build_runs':
        return value <= (_state.buildRunCounts[presetCode] ?? 0);
      case 'boss_kills':
        if (condition.code.isEmpty) return false;
        final kills = await JourneyProgressSync.fetchBossKills(
          userId,
          condition.code,
        );
        return value <= kills;
      default:
        return false;
    }
  }

  /// 一次性功德奖励：写流水并同步远端，发奖标记与功德同批落盘，
  /// 点亮失败重入时据此跳过，避免重复发放。
  Future<void> _grantBuildReward(
    JourneyBuildPresetModel preset,
    String userId,
  ) async {
    if (_state.grantedBuildPresets.contains(preset.code)) return;
    final reward = preset.meritReward;
    JourneyMeritRecordModel? record;
    var newBalance = _state.meritBalance;
    var newTotalEarned = _state.totalMeritEarned;
    List<JourneyMeritRecordModel> newRecords = _state.meritRecords;
    if (reward > 0) {
      newBalance = _state.meritBalance + reward;
      newTotalEarned = _state.totalMeritEarned + reward;
      record = JourneyMeritRecordModel(
        id: const Uuid().v4(),
        delta: reward,
        balanceAfter: newBalance,
        sourceType: 'build_achievement',
        refType: 'build_preset',
        refId: preset.code,
        remark: '推荐组合达成·${preset.name}',
        createdAt: journeyBjNow(),
      );
      newRecords = <JourneyMeritRecordModel>[
        record,
        ..._state.meritRecords,
      ].take(JourneyProgressService._recordLimit).toList();
    }

    _state = _copyState(
      meritBalance: newBalance,
      totalMeritEarned: newTotalEarned,
      meritRecords: newRecords,
      grantedBuildPresets: <String>{
        ..._state.grantedBuildPresets,
        preset.code,
      },
    );
    await _persist();
    if (record != null) await JourneyProgressSync.syncMeritRecord(record);
  }
}
