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

/// 同场伙伴落点：本体占正多边形顶点 0，伙伴按 slot 依次取后续顶点；
/// 相邻成员间距由 boss.triad_pair_offset 配置。
Vector2 journeyTriadSlotPos(
  JourneyFlameGame game, Vector2 base, int slot, int groupSize,
) {
  final side =
      game.battleNum('boss', 'triad_pair_offset', kJourneyTriadPairOffset);
  final n = groupSize < 2 ? 2 : groupSize;
  final radius = side / (2 * math.sin(math.pi / n));
  final angle = math.pi / 2 + slot * 2 * math.pi / n;
  return Vector2(
    (base.x + math.cos(angle) * radius).clamp(60.0, game.worldSize - 60),
    (base.y - radius + math.sin(angle) * radius)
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
