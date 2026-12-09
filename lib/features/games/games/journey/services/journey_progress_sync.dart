import 'package:flutter/foundation.dart';

import '../../../../../services/api_client.dart';
import '../../../../../services/error_reporter.dart';
import '../../../../../services/supabase_service.dart';
import '../models/journey_talent_models.dart';
import 'journey_progress_queries.dart';

/// 西行·进度远端同步助手（全部 best-effort：失败静默/仅调试输出，不抛出）。
///
/// 承载 journey_merit_records / journey_runs 追加写入、journey_progress
/// 行的拉取与 upsert（PATCH 未命中→POST 补插）与西行成就解锁判定，
/// 使 JourneyProgressService 聚焦本地状态机（单文件 ≤500 行拆分）。
class JourneyProgressSync {
  JourneyProgressSync._();

  /// 功德流水上报（journey_merit_records；未登录跳过）。
  static Future<void> syncMeritRecord(JourneyMeritRecordModel r) async {
    final userId = AuthService.instance.currentUserId;
    if (userId == null) return;
    try {
      final result = await ApiClient.post(
        'journey_merit_records',
        <String, dynamic>{
          'id': r.id,
          'user_id': userId,
          'delta': r.delta,
          'balance_after': r.balanceAfter,
          'source_type': r.sourceType,
          'ref_type': r.refType,
          'ref_id': r.refId,
          'remark': r.remark,
        },
        returnRepresentation: false,
        note: 'journey:merit_record',
      );
      if (!result.isSuccess) {
        if (kDebugMode) {
          debugPrint('journey 功德流水同步失败: ${result.errorMessage}');
        }
        ErrorReporter.reportMessage(
          'journey 功德流水同步失败: ${result.errorMessage}',
          module: 'games.journey',
        );
      }
    } catch (e, st) {
      if (kDebugMode) debugPrint('journey 功德流水同步异常: $e');
      ErrorReporter.report(e, st, module: 'games.journey');
    }
  }

  /// 西行记录上报（journey_runs；未登录跳过）。
  /// type/name 为渐进式加列：DDL 未执行时整行写入报未知列，逐个剔除后
  /// 重试，保证基础对局记录不被可选字段拖垮。
  static const List<String> _optionalRunColumns = <String>['type', 'name'];

  static Future<void> syncRunRecord(JourneyRunRecordModel r) async {
    final userId = AuthService.instance.currentUserId;
    if (userId == null) return;
    final body = <String, dynamic>{
      'id': r.id,
      'user_id': userId,
      'level_no': r.levelNo,
      'kills': r.kills,
      'merit_gained': r.meritGained,
      'duration_ms': r.durationMs,
      'cleared': r.cleared,
      // type 为模式真源（后续新增模式沿用该字段）；name 按 type 带名称。
      'type': r.kind,
      'name': r.levelTitle,
      if (r.runDetail != null) 'run_detail': r.runDetail,
    };
    try {
      if (await _postRunOnce(body)) return;
      final bare = Map<String, dynamic>.from(body);
      for (final column in _optionalRunColumns) {
        if (!bare.containsKey(column)) continue;
        bare.remove(column);
        if (await _postRunOnce(bare)) return;
      }
    } catch (e, st) {
      if (kDebugMode) debugPrint('journey 西行记录同步异常: $e');
      ErrorReporter.report(e, st, module: 'games.journey');
    }
  }

  /// 单次西行记录写入；返回是否成功（失败仅调试输出）。
  static Future<bool> _postRunOnce(Map<String, dynamic> body) async {
    final result = await ApiClient.post(
      'journey_runs',
      body,
      returnRepresentation: false,
      note: 'journey:run_record',
    );
    if (!result.isSuccess) {
      if (kDebugMode) {
        debugPrint('journey 西行记录同步失败: ${result.errorMessage}');
      }
      ErrorReporter.reportMessage(
        'journey 西行记录同步失败: ${result.errorMessage}',
        module: 'games.journey',
      );
    }
    return result.isSuccess;
  }

  /// 分页拉取功德流水（journey_merit_records，按时间倒序）。
  static Future<List<JourneyMeritRecordModel>?> fetchMeritRecordsPage(
    String userId, {
    required int limit,
    required int offset,
  }) =>
      JourneyProgressQueries.fetchMeritRecordsPage(
        userId,
        limit: limit,
        offset: offset,
      );

  /// 指定妖王击杀数（journey_kill_stats.kills）：boss_killed 解锁条件真源。
  /// 失败/无行返回 0（条件不满足，不误发放解锁）。
  static Future<int> fetchBossKills(String userId, String monsterCode) async {
    if (userId.isEmpty || monsterCode.isEmpty) return 0;
    try {
      final result = await ApiClient.get(
        'journey_kill_stats',
        filters: <String, String>{
          'user_id': 'eq.$userId',
          'monster_code': 'eq.$monsterCode',
        },
        select: 'kills',
        limit: 1,
        note: 'journey:boss_kills',
      );
      if (!result.isSuccess) return 0;
      final rows = result.data ?? const <Map<String, dynamic>>[];
      if (rows.isEmpty) return 0;
      return (rows.first['kills'] as num?)?.toInt() ?? 0;
    } catch (e, st) {
      if (kDebugMode) debugPrint('journey 妖王击杀数拉取异常: $e');
      ErrorReporter.report(e, st, module: 'games.journey', level: 'warning');
      return 0;
    }
  }

  /// 分页拉取西行记录（journey_runs，按时间倒序）。
  static Future<List<JourneyRunRecordModel>?> fetchRunRecordsPage(
    String userId, {
    required int limit,
    required int offset,
  }) =>
      JourneyProgressQueries.fetchRunRecordsPage(
        userId,
        limit: limit,
        offset: offset,
      );

  /// 拉取用户进度行（journey_progress；失败/无行返回 null）。
  static Future<Map<String, dynamic>?> fetchProgressRow(String userId) async {
    try {
      final result = await ApiClient.get(
        'journey_progress',
        filters: <String, String>{'user_id': 'eq.$userId'},
        limit: 1,
        note: 'journey:progress',
      );
      if (!result.isSuccess) return null;
      final rows = result.data ?? const <Map<String, dynamic>>[];
      return rows.isEmpty ? null : rows.first;
    } catch (e, st) {
      if (kDebugMode) debugPrint('journey 进度拉取异常: $e');
      ErrorReporter.report(e, st, module: 'games.journey', level: 'warning');
      return null;
    }
  }

  /// 进度行 upsert：ApiClient.post 不支持 upsert 头（Prefer
  /// resolution=merge-duplicates），先 PATCH 过滤更新（PostgREST 未命中
  /// 行返回 404），失败再 POST 补插；失败静默。
  /// 渐进式加列的可选字段：DDL 未执行时整行 upsert 会报未知列，
  /// 逐个剔除后重试，保证功德/天赋等主进度不被可选字段拖垮。
  static const List<String> _optionalProgressColumns = <String>[
    'last_daily_date',
    'total_merit_earned',
    'unlocked_entries',
    'build_run_counts',
    'phantom_cycle',
    'phantom_tier_cleared',
    'phantom_last_clear_date',
  ];

  static Future<void> upsertProgressRow(
    String userId,
    Map<String, dynamic> row,
  ) async {
    try {
      if (await _upsertOnce(userId, row)) return;
      final bare = Map<String, dynamic>.from(row);
      for (final column in _optionalProgressColumns) {
        if (!bare.containsKey(column)) continue;
        bare.remove(column);
        if (await _upsertOnce(userId, bare)) return;
      }
    } catch (e, st) {
      if (kDebugMode) debugPrint('journey 进度同步异常: $e');
      ErrorReporter.report(e, st, module: 'games.journey');
    }
  }

  /// 单次进度行 upsert（PATCH 过滤更新，未命中再 POST 补插）；返回是否成功。
  static Future<bool> _upsertOnce(
    String userId,
    Map<String, dynamic> row,
  ) async {
    final patched = await ApiClient.patchByFilter(
      'journey_progress',
      filters: <String, String>{'user_id': 'eq.$userId'},
      body: row,
      note: 'journey:progress',
    );
    // PostgREST PATCH 零行命中仍返回 200+空数组（非 404）：以命中行数
    // 为准，未命中才 POST 补插——否则首行永远无法创建，上行同步静默失效
    final patchedRows = patched.data ?? const <Map<String, dynamic>>[];
    if (patched.isSuccess && patchedRows.isNotEmpty) return true;
    final inserted = await ApiClient.post(
      'journey_progress',
      row,
      returnRepresentation: false,
      note: 'journey:progress',
    );
    if (!inserted.isSuccess) {
      if (kDebugMode) {
        debugPrint('journey 进度同步失败: ${inserted.errorMessage}');
      }
      ErrorReporter.reportMessage(
        'journey 进度同步失败: ${inserted.errorMessage}',
        module: 'games.journey',
      );
    }
    return inserted.isSuccess;
  }

}
