part of 'journey_progress_service.dart';

/// 天赋等级解析：v4 分支键直读；v3/v2 旧键按系聚合后由 core 承接 min8，
/// 与 SQL 迁移同口径，防止旧档写回远端破坏 v4 结构（退点由迁移负责）。
Map<String, Map<String, int>> _parseTalentLevels(dynamic raw) {
  if (raw is! Map<String, dynamic>) return const <String, Map<String, int>>{};
  final parsed = <String, Map<String, int>>{};
  raw.forEach((char, tree) {
    if (tree is! Map<String, dynamic>) return; // 旧扁平行：整体忽略
    final out = <String, int>{};
    final legacyTotals = <String, int>{};
    tree.forEach((key, value) {
      final lv = value is num ? value.toInt() : 0;
      if (lv <= 0) return;
      final parts = key.split('_');
      final last = parts.isNotEmpty ? parts.last : '';
      if (kJourneyTalentBranchTypes.contains(last)) {
        out[key] = lv; // v4 分支键直读
      } else if (key == kJourneyTalentEnhanceKey) {
        out[key] = 1; // 加强点钳 1
      } else if (parts.length >= 2) {
        // v2 分支编码 {char}_{elem}_{词}：聚合到系
        final e = parts[1];
        legacyTotals[e] = (legacyTotals[e] ?? 0) + lv;
      } else if (kJourneyTalentElements.contains(key)) {
        // v3 系键 {char:{element:lv}}
        legacyTotals[key] = (legacyTotals[key] ?? 0) + lv;
      }
    });
    // 旧结构 → v4：本源枝承接 min(8)（已有 v4 core 键取较大值防覆盖）
    legacyTotals.forEach((e, total) {
      final code = journeyBranchCode(char, e, 'core');
      final carried = total > 8 ? 8 : total;
      out[code] =
          carried > (out[code] ?? 0) ? carried : (out[code] ?? carried);
    });
    parsed[char] = out;
  });
  return parsed;
}

/// 天赋点池解析：优先全局列 talent_pool；旧 per-char jsonb 求和兼容；
/// 两列都缺返回 null 由调用侧回落本地值，避免空列覆盖存档。
int? _parseTalentPool(dynamic raw) {
  if (raw is! Map<String, dynamic>) return null;
  final direct = raw['talent_pool'];
  if (direct is num) return direct.toInt();
  final old = raw['talent_pools'];
  if (old is Map) {
    var sum = 0;
    for (final v in old.values) {
      if (v is num) sum += v.toInt();
    }
    return sum;
  }
  return null;
}

/// 本地记录解析：截断为 [JourneyProgressService._recordLimit] 条（旧脏数据自动丢弃）。
List<T> _parseRecords<T>(
  dynamic raw,
  T Function(Map<String, dynamic>) fromJson,
) {
  if (raw is! List<dynamic>) return <T>[];
  return raw
      .whereType<Map<String, dynamic>>()
      .map(fromJson)
      .take(JourneyProgressService._recordLimit)
      .toList();
}
