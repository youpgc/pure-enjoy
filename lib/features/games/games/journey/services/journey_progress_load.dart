part of 'journey_progress_service.dart';

extension JourneyProgressLoad on JourneyProgressService {
  Future<void> _loadProgress() async {
    final raw = await CacheHelper.instance.loadMap(JourneyProgressService._storeKey);
    if (raw != null) {
      selectedCharacterCode =
          raw['selected_character'] as String? ?? selectedCharacterCode;
      // 天赋等级读档：新结构 talent_levels={char:{branch:lv}}（角色专属树）。
      // 旧扁平行（value 为数字，改版前全局树）与更旧的 'talent_points'
      // （element:seq 结构）一并整体忽略视为空——旧投入清零，功德返还由
      // SQL 迁移侧远端执行，本地新者胜后采纳远端行。
      _state = JourneyProgressModel(
        meritBalance: (raw['merit_balance'] as num?)?.toInt() ?? 0,
        farthestLevelNo: (raw['farthest_level_no'] as num?)?.toInt() ?? 0,
        totalKills: (raw['total_kills'] as num?)?.toInt() ?? 0,
        talentPool: _parseTalentPool(raw) ?? 0,
        talentLevels: _parseTalentLevels(raw['talent_levels']),
        meritRecords: _parseRecords(
            raw['merit_records'], JourneyMeritRecordModel.fromJson),
        runRecords:
            _parseRecords(raw['run_records'], JourneyRunRecordModel.fromJson),
        unlockedCharacters: ((raw['unlocked_characters'] as List<dynamic>?) ??
                const <dynamic>[])
            .cast<String>()
            .toSet(),
        unlockedWeapons:
            ((raw['unlocked_weapons'] as List<dynamic>?) ?? const <dynamic>[])
                .cast<String>()
                .toSet(),
        unlockedEntries:
            ((raw['unlocked_entries'] as List<dynamic>?) ?? const <dynamic>[])
                .cast<String>()
                .toSet(),
        unlockedAchievements:
            ((raw['unlocked_achievements'] as List<dynamic>?) ??
                    const <dynamic>[])
                .cast<String>()
                .toSet(),
        lastDailyDate: raw['last_daily_date'] as String? ?? '',
        totalMeritEarned: (raw['total_merit_earned'] as num?)?.toInt() ?? 0,
        buildRunCounts: _parseBuildRunCounts(raw['build_run_counts']),
        grantedBuildPresets:
            ((raw['granted_build_presets'] as List<dynamic>?) ??
                    const <dynamic>[])
                .cast<String>()
                .toSet(),
        phantomCycle: (raw['phantom_cycle'] as num?)?.toInt() ?? 1,
        phantomTierCleared: (raw['phantom_tier_cleared'] as num?)?.toInt() ?? 0,
        phantomLastClearDate: raw['phantom_last_clear_date'] as String? ?? '',
      );
      _updatedAt = DateTime.tryParse(raw['updated_at'] as String? ?? '');
    }
    await _pullRemoteProgress();
    _loaded = true;
  }

}
