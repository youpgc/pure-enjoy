part of 'journey_flame_game.dart';

/// 车迟三仙同场：虎力、鹿力、羊力绑定出场、位置相近，各自独立结算收益；
/// 无相互复活羁绊，关卡须三只全灭才通关。
const Set<String> kJourneyTriadCodes = <String>{
  'huli_daxian',
  'luli_daxian',
  'yangli_daxian',
};

/// 三仙伙伴编码（另两只）：非三仙返回 null。
List<String>? journeyTriadCompanionsOf(String code) {
  if (!kJourneyTriadCodes.contains(code)) return null;
  return kJourneyTriadCodes.where((c) => c != code).toList();
}

/// 三仙伙伴落点：本体居中，另两只分列左前/右前，间距由 boss.triad_pair_offset 配置。
Vector2 journeyTriadSlotPos(JourneyFlameGame game, Vector2 base, int slot) {
  final offset =
      game.battleNum('boss', 'triad_pair_offset', kJourneyTriadPairOffset);
  final dx = slot == 1 ? -offset : offset;
  return Vector2(
    (base.x + dx).clamp(60.0, game.worldSize - 60),
    (base.y - offset * 0.6).clamp(60.0, game.worldSize - 60),
  );
}

/// 三仙同场状态：三只成员引用（倒下仍保留），全灭后整组清空。
class JourneyTriadState {
  final Map<String, JourneyMonsterComponent> members =
      <String, JourneyMonsterComponent>{};

  bool get allDown =>
      members.isNotEmpty && members.values.every((m) => m.isDead);
}

/// 三仙同场流程（extension，同 library 访问宿主私有成员）。
extension JourneyTriadFlow on JourneyFlameGame {
  /// 登记一只三仙成员；同码覆盖。
  void trackTriadSpawn(JourneyMonsterComponent m) {
    if (!kJourneyTriadCodes.contains(m.model.code)) return;
    _triad ??= JourneyTriadState();
    _triad!.members[m.model.code] = m;
  }

  /// m 属三仙组且三只全灭：由最后一只统一触发通关。
  bool isTriadAllDown(JourneyMonsterComponent m) {
    final triad = _triad;
    if (triad == null || !triad.members.containsKey(m.model.code)) return false;
    return triad.allDown;
  }
}
