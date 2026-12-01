import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'journey_battle_screen.dart';
import '../models/journey_models.dart';
import '../services/journey_config_service.dart';
import '../services/journey_progress_service.dart';
import '../services/journey_seed.dart';
import '../widgets/journey_theme.dart';
import '../widgets/journey_widgets.dart';

/// 试炼幻影进场自选页：按场次配额选择维度槽与法宝，进场时预置到对局。
class JourneyPhantomLoadoutScreen extends StatefulWidget {
  const JourneyPhantomLoadoutScreen({
    super.key,
    required this.stage,
    required this.cycle,
  });

  final JourneyPhantomStageModel stage;
  final int cycle;

  @override
  State<JourneyPhantomLoadoutScreen> createState() =>
      _JourneyPhantomLoadoutScreenState();
}

class _JourneyPhantomLoadoutScreenState
    extends State<JourneyPhantomLoadoutScreen> {
  final Set<String> _slots = <String>{};
  final Set<String> _selectedWeapons = <String>{};
  bool _starting = false;

  List<JourneySlotDefModel> get _slotDefs {
    final snapshot = JourneyConfigService.instance.cached;
    if (snapshot == null) return const <JourneySlotDefModel>[];
    final progress = JourneyProgressService.instance;
    return snapshot.slotDefMap().values
        .where((d) => progress.isUnlockGranted('slot', d.code))
        .toList(growable: false);
  }

  List<JourneyWeaponModel> get _weapons {
    final snapshot = JourneyConfigService.instance.cached;
    if (snapshot == null) return const <JourneyWeaponModel>[];
    final progress = JourneyProgressService.instance;
    return snapshot.weapons.where((w) {
      if (w.category == 'active') return false;
      if (!progress.isUnlockGranted('passive', w.code)) return false;
      return progress.state.weaponUnlocked(w.code) ||
          progress.isUnlockGranted('weapon', w.code);
    }).toList(growable: false);
  }

  /// 入场成型等级：与引擎同源读取幻影换算参数，离线时用内置兜底值。
  double _phantomNum(String code, double fallback) =>
      JourneyConfigService.instance.cached?.battleNum('phantom', code, fallback) ??
      fallback;

  int get _initialLevel {
    final cap = JourneyConfigService.instance.cached?.charLevelCap ??
        kJourneyCharLevelCap;
    final per = _phantomNum(
        'level_per_difficulty', kJourneyPhantomLevelPerDifficulty);
    return math.max(
        1, (widget.stage.difficulty * per).round().clamp(1, cap).toInt());
  }

  int get _initialSlotLevel {
    final divisor = _phantomNum('slot_divisor', kJourneyPhantomSlotDivisor);
    final target = math.max(1, (widget.stage.difficulty / divisor).ceil());
    final defs = _slotDefs;
    if (defs.isEmpty) return target;
    var highest = 1;
    for (final def in defs) {
      highest = math.max(highest, math.min(target, def.maxLevel));
    }
    return highest;
  }

  bool _slotSelected(String code) => _slots.contains(code);
  bool _weaponSelected(String code) => _selectedWeapons.contains(code);

  void _toggleSlot(String code) {
    setState(() {
      if (_slots.contains(code)) {
        _slots.remove(code);
      } else if (_slots.length < widget.stage.slotPickCount) {
        _slots.add(code);
      }
    });
  }

  void _toggleWeapon(String code) {
    setState(() {
      if (_selectedWeapons.contains(code)) {
        _selectedWeapons.remove(code);
      } else if (_selectedWeapons.length < widget.stage.weaponPickCount) {
        _selectedWeapons.add(code);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final stage = widget.stage;
    return JourneyPageScaffold(
      title: '选择进场加成 · '
          '${JourneyConfigService.instance.phantomOpponentName(stage.phantomCode)}',
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          JourneyPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '第 ${stage.tier} 层 · 第 ${widget.cycle} 轮',
                  style: JourneyTheme.title,
                ),
                const SizedBox(height: 6),
                Text(
                  '入场等级 Lv$_initialLevel · 槽位最高 Lv$_initialSlotLevel',
                  style: JourneyTheme.body,
                ),
                const SizedBox(height: 6),
                Text(
                  '本场属性加成 +${(stage.attrBoostPct * 100).round()}%：'
                  '生命、护甲、攻击和伤害同步提升',
                  style: JourneyTheme.body,
                ),
                if (stage.description.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 6),
                  Text(stage.description, style: JourneyTheme.caption),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          JourneySectionTitle(
            text: '可选槽位（${_slots.length}/${stage.slotPickCount}）',
          ),
          if (stage.slotPickCount == 0)
            const JourneyPanel(
              child: Text('本层无需选择槽位', style: JourneyTheme.caption),
            )
          else
            for (final def in _slotDefs)
              _pickRow(
                code: def.code,
                name: def.name,
                desc: def.effectPerLevel,
                selected: _slotSelected(def.code),
                enabled: _slotSelected(def.code) ||
                    _slots.length < stage.slotPickCount,
                onTap: () => _toggleSlot(def.code),
              ),
          const SizedBox(height: 12),
          JourneySectionTitle(
            text: '可选法宝（${_selectedWeapons.length}/${stage.weaponPickCount}）',
          ),
          if (stage.weaponPickCount == 0)
            const JourneyPanel(
              child: Text('本层无需选择法宝', style: JourneyTheme.caption),
            )
          else
            for (final w in _weapons)
              _pickRow(
                code: w.code,
                name: w.name,
                desc: w.desc,
                selected: _weaponSelected(w.code),
                enabled: _weaponSelected(w.code) ||
                    _selectedWeapons.length < stage.weaponPickCount,
                onTap: () => _toggleWeapon(w.code),
              ),
          const SizedBox(height: 16),
          JourneyButton(
            text: '开始挑战',
            onTap: _start,
          ),
        ],
      ),
    );
  }

  Widget _pickRow({
    required String code,
    required String name,
    required String desc,
    required bool selected,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: JourneyCard(
        onTap: enabled ? onTap : null,
        child: Row(
          children: <Widget>[
            Icon(
              selected ? Icons.check_circle : Icons.radio_button_unchecked,
              color: selected ? JourneyTheme.gold : JourneyTheme.textFaint,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(name, style: JourneyTheme.body),
                  if (desc.isNotEmpty)
                    Text(desc, style: JourneyTheme.caption),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _start() async {
    if (_starting || !mounted) return;
    _starting = true;
    try {
      final config = JourneyConfigService.instance.cached;
      final regionCode = (config != null && config.regions.isNotEmpty)
          ? config.regions.first.code
          : 'wuxingshan';
      final stage = widget.stage;
      // 被动/特效分流：与 _grantPassiveWeapon / effectWeapons 两类消费对齐。
      final passives = <String>[];
      final effects = <String>[];
      for (final code in _selectedWeapons) {
        final w = config?.weaponOf(code);
        if (w?.category == 'effect') {
          effects.add(code);
        } else {
          passives.add(code);
        }
      }
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => JourneyBattleScreen(
            level: JourneyLevelModel(
              levelNo: 0,
              title: '试炼幻影 · '
                  '${JourneyConfigService.instance.phantomOpponentName(stage.phantomCode)}',
              regionCode: regionCode,
              kind: 'phantom',
              bossCode: stage.phantomCode,
              phantomStageCode: stage.code,
              phantomCycle: widget.cycle,
              bossFights: 0,
              difficulty: stage.difficulty,
            ),
            phantomPresetSlots: _slots.toList(growable: false),
            phantomPresetPassives: passives,
            phantomPresetEffects: effects,
          ),
        ),
      );
    } finally {
      _starting = false;
    }
  }
}
