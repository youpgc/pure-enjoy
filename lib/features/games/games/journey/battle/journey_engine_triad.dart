part of 'journey_flame_game.dart';

/// 同场组：组内妖王绑定出场、位置相近，各自独立结算收益；
/// 无相互复活羁绊，关卡须整组全灭才通关。多组并存时各组独立判定。
const Map<String, Set<String>> kJourneyTriadGroups = <String, Set<String>>{
  'chechi': <String>{'huli_daxian', 'luli_daxian', 'yangli_daxian'},
  'shituoling': <String>{'qingshi_jing', 'baixiang_jing', 'dapeng'},
  'jinpingfu': <String>{'pihan_dawang', 'bishu_dawang', 'bichen_dawang'},
};

/// 全部同场组妖王编码：由分组表派生，避免分组与全集两份清单漂移。
final Set<String> kJourneyTriadCodes = <String>{
  for (final group in kJourneyTriadGroups.values) ...group,
};

/// 妖王所属同场组 id；非同场组返回 null。
String? journeyTriadGroupOf(String code) {
  for (final entry in kJourneyTriadGroups.entries) {
    if (entry.value.contains(code)) return entry.key;
  }
  return null;
}

/// 同场伙伴编码（同组其余妖王）：非同场组返回 null。
List<String>? journeyTriadCompanionsOf(String code) {
  final groupId = journeyTriadGroupOf(code);
  if (groupId == null) return null;
  return kJourneyTriadGroups[groupId]!
      .where((c) => c != code)
      .toList(growable: false);
}

/// 一屏可视跨度（世界单位）：取相机可见区域的短边，两侧各扣体型留白，
/// 使落在本体两侧的同场妖王完整入屏、彼此同屏可见。取短边而非宽度，
/// 避免横屏时正多边形的垂直跨度超过屏高、伙伴出屏；视口未就绪或过窄
/// 时用兜底屏宽推得的可视跨度。
double journeyBossVisibleSpan(JourneyFlameGame game) {
  final visible = game.camera.visibleWorldRect;
  final screen = visible.isEmpty
      ? 0.0
      : math.min(visible.width, visible.height);
  final span = screen > 0
      ? screen - 2 * kJourneyBossArrivalEdgeInset
      : 0.0;
  return span > 0
      ? span
      : kJourneyBossArrivalScreenSpanFallback -
          2 * kJourneyBossArrivalEdgeInset;
}

/// 妖王降临落点的最小间距（世界单位）：以一屏可视跨度为下限，
/// 既便于逐个拉扯击杀、不被群引，又保证同场组能同屏看到完整妖王；
/// 视口尚未就绪（首帧/无尺寸）时用兜底值。配置值更大时以配置为准。
double journeyBossArrivalSpacing(
  JourneyFlameGame game,
  String param,
  double fallback,
) {
  return math.max(
    game.battleNum('boss', param, fallback),
    journeyBossVisibleSpan(game),
  );
}

/// 同场伙伴落点：本体占正多边形顶点 0，伙伴按 slot 依次取后续顶点；
/// 相邻成员间距取一屏可视跨度（[journeyBossArrivalSpacing]），配置值更大从配置。
Vector2 journeyTriadSlotPos(
  JourneyFlameGame game, Vector2 base, int slot, int groupSize,
) {
  final side = journeyBossArrivalSpacing(
      game, 'triad_pair_offset', kJourneyTriadPairOffset);
  final n = groupSize < 2 ? 2 : groupSize;
  final radius = side / (2 * math.sin(math.pi / n));
  // 本体固定在 base。默认伙伴朝上；上方放不下且下方够时整组翻转朝下，
  // 避免边缘钳制把正多边形压扁、破坏可视跨度。
  final flip = base.y - 2 * radius < 60 &&
      base.y + 2 * radius <= game.worldSize - 60;
  final baseAngle = flip ? -math.pi / 2 : math.pi / 2;
  final angle = baseAngle + slot * 2 * math.pi / n;
  return Vector2(
    (base.x + (math.cos(angle) - math.cos(baseAngle)) * radius)
        .clamp(60.0, game.worldSize - 60),
    (base.y + (math.sin(angle) - math.sin(baseAngle)) * radius)
        .clamp(60.0, game.worldSize - 60),
  );
}

/// 单组同场状态：组内成员引用（倒下仍保留），全灭后整组清空。
class JourneyTriadState {
  final Map<String, JourneyMonsterComponent> members =
      <String, JourneyMonsterComponent>{};

  bool get allDown =>
      members.isNotEmpty && members.values.every((m) => m.isDead);
}

/// 同场组流程（extension，同 library 访问宿主私有成员）。
extension JourneyTriadFlow on JourneyFlameGame {
  /// 登记一只同场成员；同码覆盖，按所属组分别归集。
  void trackTriadSpawn(JourneyMonsterComponent m) {
    final groupId = journeyTriadGroupOf(m.model.code);
    if (groupId == null) return;
    final group = _triads.putIfAbsent(groupId, JourneyTriadState.new);
    group.members[m.model.code] = m;
  }

  /// m 所属组已全灭：由最后一只统一触发通关。
  bool isTriadAllDown(JourneyMonsterComponent m) {
    final groupId = journeyTriadGroupOf(m.model.code);
    if (groupId == null) return false;
    final group = _triads[groupId];
    if (group == null || !group.members.containsKey(m.model.code)) return false;
    return group.allDown;
  }

  /// 全灭后清空该组状态，避免去重集合继续挡重刷。
  void clearTriadGroup(JourneyMonsterComponent m) {
    final groupId = journeyTriadGroupOf(m.model.code);
    if (groupId != null) _triads.remove(groupId);
  }
}
