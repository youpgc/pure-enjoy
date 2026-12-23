/// 关卡配置解析：种子键即引擎实读键，零别名。
library;
import 'dart:math';

import 'link_models.dart';

int _asInt(dynamic value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim()) ?? fallback;
  return fallback;
}

double _asDouble(dynamic value, [double fallback = 0]) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim()) ?? fallback;
  return fallback;
}

/// 把关卡 config 解析为引擎配置。
///
/// 目标由 play_kind 决定；合成关无 play_kind 时按 config 中唯一的非零目标键推断。
/// 时限、限步、目标分三选一，其余归零，避免别名键互相串线。
/// [fallbackTimeLimit] 供无 DB 配置的合成关兜底，仅作用于非限步模式。
LinkConfig parseLinkConfig(
  Map<String, dynamic> raw, {
  String? playKind,
  int fallbackTimeLimit = 0,
}) {
  final int rows = _asInt(raw['rows'], 15).clamp(2, 20).toInt();
  int cols = _asInt(raw['cols'], 8).clamp(2, 20).toInt();
  if ((rows * cols).isOdd) {
    cols = cols > 2 ? cols - 1 : cols + 1;
  }
  final int types = _asInt(raw['types'], 6).clamp(2, 12).toInt();
  final int rawTime = max(0, _asInt(raw['time_limit'] ?? raw['timeLimit']));
  final int rawMoves = max(0, _asInt(raw['max_moves'] ?? raw['maxMoves']));
  final int rawGoal = max(0, _asInt(raw['goal_score'] ?? raw['goalScore']));
  final String kind = playKind ??
      (raw['play_kind'] is String ? raw['play_kind'] as String : '');

  final LinkGoal goal;
  if (kind == 'link_timed') {
    goal = LinkGoal.score;
  } else if (kind == 'link_challenge' && rawMoves > 0) {
    goal = LinkGoal.moves;
  } else if (kind.isEmpty && rawGoal > 0) {
    goal = LinkGoal.score;
  } else if (kind.isEmpty && rawMoves > 0) {
    goal = LinkGoal.moves;
  } else {
    goal = LinkGoal.clear;
  }

  int timeLimit = goal == LinkGoal.moves ? 0 : rawTime;
  if (goal != LinkGoal.moves && timeLimit <= 0 && fallbackTimeLimit > 0) {
    timeLimit = fallbackTimeLimit;
  }
  final int maxMoves = goal == LinkGoal.moves ? rawMoves : 0;
  final int goalScore = goal == LinkGoal.score ? rawGoal : 0;
  final int defaultWindow = goal == LinkGoal.score ? 2500 : 3000;
  final int configuredWindow = _asInt(raw['combo_window_ms'], defaultWindow);
  final int comboWindowMs = configuredWindow > 0 ? configuredWindow : defaultWindow;

  final double lockedRatio =
      _asDouble(raw['locked_ratio']).clamp(0.0, 1.0).toDouble();
  final double fogRatio =
      _asDouble(raw['fog_ratio']).clamp(0.0, 1.0).toDouble();
  final Map<String, int> propUnlock = <String, int>{};
  final dynamic unlockRaw = raw['propUnlock'];
  if (unlockRaw is Map) {
    unlockRaw.forEach((dynamic key, dynamic value) {
      final int count = _asInt(value);
      if (count > 0) propUnlock[key.toString()] = count;
    });
  }

  return LinkConfig(
    rows: rows,
    cols: cols,
    types: min(types, rows * cols ~/ 2),
    timeLimit: timeLimit,
    maxMoves: maxMoves,
    goalScore: goalScore,
    lockedRatio: lockedRatio,
    fogRatio: fogRatio,
    maxHints: max(0, _asInt(raw['max_hints'], 3)),
    maxShuffles: max(0, _asInt(raw['max_shuffles'], 3)),
    comboWindowMs: comboWindowMs,
    propUnlock: propUnlock,
    goal: goal,
  );
}
