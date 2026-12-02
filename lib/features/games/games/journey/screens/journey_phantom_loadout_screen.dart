import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'journey_battle_screen.dart';
import '../models/journey_models.dart';
import '../services/journey_config_service.dart';
import '../services/journey_progress_service.dart';
import '../services/journey_seed.dart';
import '../widgets/journey_theme.dart';
import '../widgets/journey_widgets.dart';

part 'journey_phantom_loadout_base_cards.dart';
part 'journey_phantom_loadout_sections.dart';

/// 幻影试炼进场自选页：在选卡次数预算内自由分配维度槽等级，另按配额选法宝。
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
  /// 维度槽 code→分配等级（每张卡=1级）；法宝 code 集合；
  /// 基础属性卡 code→分配次数（每张卡=1次）。
  final Map<String, int> _slots = <String, int>{};
  final Set<String> _selectedWeapons = <String>{};
  final Map<String, int> _baseCards = <String, int>{};
  bool _starting = false;

  /// 本场选卡次数预算：配置缺失时按入场等级兜底，显式 0 即为不分配。
  int get _cardBudget => widget.stage.slotCardBudget(_initialLevel);

  /// 基础属性卡预算：配置缺失时按入场等级扣除维度槽与法宝次数推算。
  int get _baseBudget =>
      widget.stage.baseCardBudget(_initialLevel, _cardBudget);

  /// 已用卡数=各槽等级合计。
  int get _usedCards =>
      _slots.values.fold<int>(0, (sum, level) => sum + level);

  /// 基础属性卡已用次数合计。
  int get _usedBaseCards =>
      _baseCards.values.fold<int>(0, (sum, times) => sum + times);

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

  /// 入场成型等级：与配置快照、战斗引擎共用同一换算口径。
  int get _initialLevel {
    final cached = JourneyConfigService.instance.cached;
    return journeyPhantomEntryLevel(
      widget.stage.difficulty,
      cached?.battleNum('phantom', 'level_per_difficulty',
              kJourneyPhantomLevelPerDifficulty) ??
          kJourneyPhantomLevelPerDifficulty,
      cached?.charLevelCap ?? kJourneyCharLevelCap,
    );
  }

  bool _weaponSelected(String code) => _selectedWeapons.contains(code);

  int _slotLevel(String code) => _slots[code] ?? 0;

  int _slotMaxLevel(String code) =>
      JourneyConfigService.instance.cached?.slotDefMap()[code]?.maxLevel ?? 9;

  void _toggleSlot(String code) {
    setState(() {
      if (_slots.containsKey(code)) {
        _slots.remove(code);
      } else if (_slots.length < widget.stage.slotPickCount &&
          _usedCards < _cardBudget) {
        _slots[code] = 1;
      }
    });
  }

  void _adjustSlotLevel(String code, int delta) {
    setState(() {
      final cur = _slots[code] ?? 0;
      if (cur <= 0) return;
      final next = cur + delta;
      if (next < 1) {
        _slots.remove(code);
      } else if (next <= _slotMaxLevel(code) &&
          _usedCards - cur + next <= _cardBudget) {
        _slots[code] = next;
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
          _summaryPanel(),
          const SizedBox(height: 12),
          ..._slotSection(),
          ..._baseSection(),
          ..._weaponSection(),
          const SizedBox(height: 16),
          JourneyButton(
            text: '开始挑战',
            onTap: _start,
          ),
        ],
      ),
    );
  }

  /// 维度槽选择行：未选中时点击占 1 张卡习得；选中后可用 +/- 调整等级，
  /// 每级消耗 1 张卡，受预算与槽自身等级上限约束。
  Widget _slotRow({
    required String code,
    required String name,
    required String desc,
    required int maxLevel,
    required int level,
    required bool canAddSlot,
  }) {
    final selected = level > 0;
    final canLevelUp = selected &&
        level < maxLevel &&
        _usedCards < _cardBudget;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: JourneyCard(
        onTap: selected ? null : (canAddSlot ? () => _toggleSlot(code) : null),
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
            if (selected) ...<Widget>[
              _levelButton(
                icon: Icons.remove,
                enabled: true,
                onTap: () => _adjustSlotLevel(code, -1),
              ),
              SizedBox(
                width: 28,
                child: Text(
                  'Lv$level',
                  textAlign: TextAlign.center,
                  style: JourneyTheme.body,
                ),
              ),
              _levelButton(
                icon: Icons.add,
                enabled: canLevelUp,
                onTap: () => _adjustSlotLevel(code, 1),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _levelButton({
    required IconData icon,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: 32,
      height: 32,
      child: IconButton(
        padding: EdgeInsets.zero,
        icon: Icon(icon, size: 18),
        color: enabled ? JourneyTheme.gold : JourneyTheme.textFaint,
        onPressed: enabled ? onTap : null,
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
              title: '幻影试炼 · '
                  '${JourneyConfigService.instance.phantomOpponentName(stage.phantomCode)}',
              regionCode: regionCode,
              kind: 'phantom',
              bossCode: stage.phantomCode,
              phantomStageCode: stage.code,
              phantomCycle: widget.cycle,
              bossFights: 0,
              difficulty: stage.difficulty,
            ),
            phantomPresetSlots: Map<String, int>.from(_slots),
            phantomPresetPassives: passives,
            phantomPresetEffects: effects,
            phantomPresetBaseCards: Map<String, int>.from(_baseCards),
          ),
        ),
      );
    } finally {
      _starting = false;
    }
  }
}
