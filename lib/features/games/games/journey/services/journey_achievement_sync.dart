import 'package:flutter/foundation.dart';

import '../../../../../services/api_client.dart';
import '../../../../../services/error_reporter.dart';
import '../models/journey_models.dart';
import 'journey_progress_queries.dart';

/// 成就条件阈值：数值型条件 value 为数字，build_used 等编码型条件
/// value 为方案 code（字符串）；后者不参与阈值判定，统一归零。
int _conditionValueInt(Object? value) {
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

/// 西行·成就远端体系：条件判定、按码解锁、成就定义缓存与轻量模型。
/// 从进度同步助手拆出，独立承载 game_achievements / user_game_achievements
/// 的拉取与写入，全部 best-effort（失败静默/仅调试输出，不抛出）。
class JourneyAchievementSync {
  JourneyAchievementSync._();

  /// 西行成就解锁判定（game_achievements，game_id 过滤 + enabled）。
  ///
  /// condition.type：level_cleared=远端 value≤最远关 / total_kills=≤累计
  /// 击杀 / merit_earned=≤累计获得功德（进度行 total_merit_earned 真源）/
  /// revived=≤本局还魂次数（[revivedCount]）。满足且未解锁则 best-effort
  /// 写 user_game_achievements，返回本次新解锁 code 列表；单次拉取失败
  /// 静默返回空。
  static Future<List<String>> evaluateAchievements({
    required JourneyProgressModel state,
    required String gameId,
    required String userId,
    int revivedCount = 0,
  }) async {
    if (gameId.isEmpty) return const <String>[];
    try {
      final defs = await ApiClient.get(
        'game_achievements',
        filters: <String, String>{'game_id': 'eq.$gameId', 'enabled': 'eq.true'},
        select: 'id,code,condition',
        // 与 fetchUnlockedAchievementCodes 的成就上限同口径（200）。
        limit: 200,
        note: 'journey:achievements',
      );
      if (!defs.isSuccess) return const <String>[];
      final defRows = defs.data ?? const <Map<String, dynamic>>[];
      if (defRows.isEmpty) return const <String>[];
      // 已解锁集合（远端记录；本地缓存 code 由调用方合并）
      final ids = <String>[
        for (final row in defRows)
          if (row['id'] is String) row['id'] as String,
      ];
      final unlockedRes = await ApiClient.get(
        'user_game_achievements',
        filters: <String, String>{
          'user_id': 'eq.$userId',
          'achievement_id': 'in.(${ids.join(',')})',
        },
        select: 'achievement_id',
        limit: 200,
        note: 'journey:unlocked_achievements',
      );
      if (!unlockedRes.isSuccess) return const <String>[];
      final unlockedIds = <String>{
        for (final row in unlockedRes.data ?? const <Map<String, dynamic>>[])
          if (row['achievement_id'] is String) row['achievement_id'] as String,
      };
      // 累计获得功德：进度行累计列（服务端真源，清缓存/分页不影响）
      final meritEarned = state.totalMeritEarned;
      final newly = <String>[];
      for (final row in defRows) {
        final id = row['id'] as String? ?? '';
        final code = row['code'] as String? ?? '';
        final condition = (row['condition'] as Map<String, dynamic>?) ??
            const <String, dynamic>{};
        final value = _conditionValueInt(condition['value']);
        final satisfied = switch (condition['type']?.toString()) {
          'level_cleared' => value <= state.farthestLevelNo,
          'total_kills' => value <= state.totalKills,
          'merit_earned' => value <= meritEarned,
          'revived' => value <= revivedCount,
          _ => false,
        };
        if (!satisfied || id.isEmpty || code.isEmpty) continue;
        if (unlockedIds.contains(id) ||
            state.unlockedAchievements.contains(code)) {
          continue; // 已解锁（远端或本地已记），幂等跳过
        }
        final posted = await ApiClient.post(
          'user_game_achievements',
          <String, dynamic>{'user_id': userId, 'achievement_id': id},
          returnRepresentation: false,
          note: 'journey:achievement_unlock',
        );
        if (posted.isSuccess) newly.add(code);
      }
      return newly;
    } catch (e, st) {
      if (kDebugMode) debugPrint('journey 成就判定异常: $e');
      ErrorReporter.report(e, st, module: 'games.journey', level: 'warning');
      return const <String>[];
    }
  }

  /// 按成就 code 直接解锁（幻影通关等由场次配置指定的成就）。
  /// 与 [evaluateAchievements] 的条件型判定并列：先按 game_id+code 取成就 id，
  /// 再查本用户是否已有解锁行，未解锁才 best-effort 写 user_game_achievements。
  /// 未登录/未配置/成就未配置/请求失败均静默返回 false，不阻断发奖。
  static Future<bool> unlockAchievementByCode({
    required String gameId,
    required String userId,
    required String code,
  }) async {
    if (gameId.isEmpty || userId.isEmpty || code.isEmpty) return false;
    try {
      final defs = await ApiClient.get(
        'game_achievements',
        filters: <String, String>{
          'game_id': 'eq.$gameId',
          'code': 'eq.$code',
          'enabled': 'eq.true',
        },
        select: 'id',
        limit: 1,
        note: 'journey:achievement_unlock_def',
      );
      if (!defs.isSuccess) return false;
      final rows = defs.data ?? const <Map<String, dynamic>>[];
      final id = rows.isEmpty ? '' : (rows.first['id'] as String? ?? '');
      if (id.isEmpty) return false;
      final existing = await ApiClient.get(
        'user_game_achievements',
        filters: <String, String>{
          'user_id': 'eq.$userId',
          'achievement_id': 'eq.$id',
        },
        select: 'id',
        limit: 1,
        note: 'journey:achievement_unlock_check',
      );
      if (existing.isSuccess &&
          (existing.data ?? const <dynamic>[]).isNotEmpty) {
        return false;
      }
      final posted = await ApiClient.post(
        'user_game_achievements',
        <String, dynamic>{'user_id': userId, 'achievement_id': id},
        returnRepresentation: false,
        note: 'journey:achievement_unlock_post',
      );
      return posted.isSuccess;
    } catch (e, st) {
      if (kDebugMode) debugPrint('journey 成就解锁异常: $e');
      ErrorReporter.report(e, st, module: 'games.journey');
      return false;
    }
  }

  /// 拉取本游戏已解锁成就 code（远端 user_game_achievements 为真源）。
  static Future<Set<String>> fetchUnlockedAchievementCodes(
    String gameId,
    String userId,
  ) =>
      JourneyProgressQueries.fetchUnlockedAchievementCodes(gameId, userId);

  /// 西行成就定义行（game_achievements 轻量视图）内存缓存：
  /// 图鉴解锁条件 / 记录页成就 Tab 共用，按 gameId 区分并带有效期；
  /// 过期后重新拉取使后台调整生效，拉取失败沿用上次结果避免展示退化。
  static List<JourneyAchievementDef>? _achievementDefsCache;
  static DateTime? _achievementDefsCachedAt;
  static String? _achievementDefsGameId;
  static const Duration _achievementDefsCacheTtl = Duration(minutes: 5);

  /// 拉取成就定义行（code/name/description/condition；带内存缓存）。
  /// 未配置 gameId 返回空表；拉取失败沿用同 gameId 的缓存结果。
  static Future<List<JourneyAchievementDef>> fetchAchievements(
    String gameId,
  ) async {
    if (gameId.isEmpty) return const <JourneyAchievementDef>[];
    final cached = _achievementDefsCache;
    final cachedAt = _achievementDefsCachedAt;
    final cacheMatched =
        cached != null && cachedAt != null && _achievementDefsGameId == gameId;
    final fallback = cacheMatched ? cached : const <JourneyAchievementDef>[];
    if (cacheMatched &&
        DateTime.now().difference(cachedAt) < _achievementDefsCacheTtl) {
      return fallback;
    }
    try {
      final result = await ApiClient.get(
        'game_achievements',
        filters: <String, String>{'game_id': 'eq.$gameId', 'enabled': 'eq.true'},
        select: 'code,name,description,condition',
        limit: 200,
        note: 'journey:achievement_defs',
      );
      if (!result.isSuccess) return fallback;
      final rows = result.data ?? const <Map<String, dynamic>>[];
      final defs = <JourneyAchievementDef>[
        for (final row in rows) JourneyAchievementDef.fromJson(row),
      ];
      _achievementDefsCache = defs;
      _achievementDefsCachedAt = DateTime.now();
      _achievementDefsGameId = gameId;
      return defs;
    } catch (e, st) {
      if (kDebugMode) debugPrint('journey 成就定义拉取异常: $e');
      ErrorReporter.report(e, st, module: 'games.journey', level: 'warning');
      return fallback;
    }
  }
}

/// 西行成就定义行（game_achievements 轻量只读模型）：
/// 图鉴解锁条件展示与记录页成就 Tab 共用。
class JourneyAchievementDef {
  final String code;
  final String name;
  final String description;
  final String conditionType;
  final int conditionValue;

  const JourneyAchievementDef({
    required this.code,
    this.name = '',
    this.description = '',
    this.conditionType = '',
    this.conditionValue = 0,
  });

  factory JourneyAchievementDef.fromJson(Map<String, dynamic> json) {
    final condition = (json['condition'] as Map<String, dynamic>?) ??
        const <String, dynamic>{};
    return JourneyAchievementDef(
      code: json['code'] as String? ?? '',
      name: json['name'] as String? ?? '',
      description: json['description'] as String? ?? '',
      conditionType: condition['type']?.toString() ?? '',
      conditionValue: _conditionValueInt(condition['value']),
    );
  }
}
