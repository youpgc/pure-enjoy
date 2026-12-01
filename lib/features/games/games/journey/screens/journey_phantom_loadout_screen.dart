import 'package:flutter/material.dart';

import 'journey_battle_screen.dart';
import '../models/journey_models.dart';
import '../services/journey_config_service.dart';
import '../services/journey_progress_service.dart';
import '../widgets/journey_theme.dart';
import '../widgets/journey_widgets.dart';

/// 试炼幻影·进场自选页：按场次配额自选维度槽与法宝，展示进场属性提升。
///
/// 维度槽取已解锁定义、法宝取已解锁的被动/特效类（主动法宝由出战角色自带，
/// 不参与自选）；选中项以 Lv1 维度槽 / 被动加持 / 特效法宝形式预置进对局，
/// 不消耗局内升级次数。难度越高配额越多（后台 journey_phantom_stages 配）。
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
      title: '进场自选 · ${stage.name}',
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          JourneyPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '第 ${stage.tier} 层 · 第 ${widget.cycle} 周目',
                  style: JourneyTheme.title,
                ),
                const SizedBox(height: 6),
                Text(
                  '进场属性提升 +${(stage.attrBoostPct * 100).round()}%'
                  '（生命 / 护甲 / 攻击 / 增伤）',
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
            text: '维度槽（${_slots.length}/${stage.slotPickCount}）',
          ),
          if (stage.slotPickCount == 0)
            const JourneyPanel(
              child: Text('本层不提供维度槽自选', style: JourneyTheme.caption),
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
            text: '法宝（${_selectedWeapons.length}/${stage.weaponPickCount}）',
          ),
          if (stage.weaponPickCount == 0)
            const JourneyPanel(
              child: Text('本层不提供法宝自选', style: JourneyTheme.caption),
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
            text: '入 场 挑 战',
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
              title: '试炼幻影·${stage.name}',
              regionCode: regionCode,
              kind: 'phantom',
              bossCode: stage.phantomCode,
              phantomStageCode: stage.code,
              phantomCycle: widget.cycle,
              bossFights: 0,
              durationTargetSec: stage.durationTargetSec,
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
