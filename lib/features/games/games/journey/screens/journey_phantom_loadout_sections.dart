part of 'journey_phantom_loadout_screen.dart';

extension _JourneyPhantomLoadoutSections
    on _JourneyPhantomLoadoutScreenState {
  Widget _summaryPanel() {
    final stage = widget.stage;
    return JourneyPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            '第 ${stage.tier} 层 · 第 ${widget.cycle} 轮',
            style: JourneyTheme.title,
          ),
          const SizedBox(height: 6),
          Text(
            '入场等级 Lv$_initialLevel',
            style: JourneyTheme.body,
          ),
          const SizedBox(height: 6),
          Text(
            '进场前统一分配，入场后不再逐次选卡：'
            '维度槽 $_cardBudget 次 · 基础属性 $_baseBudget 次 · '
            '法宝 ${stage.weaponPickCount} 件',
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
    );
  }

  List<Widget> _slotSection() {
    final stage = widget.stage;
    return <Widget>[
      JourneySectionTitle(
        text: '维度槽 · 已分配 $_usedCards/$_cardBudget 次'
            '（${_slots.length}/${stage.slotPickCount} 槽）',
      ),
      if (stage.slotPickCount == 0)
        const JourneyPanel(
          child: Text('本层无需选择槽位', style: JourneyTheme.caption),
        )
      else
        for (final def in _slotDefs)
          _slotRow(
            code: def.code,
            name: def.name,
            desc: def.effectPerLevel,
            maxLevel: def.maxLevel,
            level: _slotLevel(def.code),
            canAddSlot: _slots.length < stage.slotPickCount &&
                _usedCards < _cardBudget,
          ),
      const SizedBox(height: 12),
    ];
  }

  List<Widget> _baseSection() {
    return <Widget>[
      Row(
        children: <Widget>[
          JourneySectionTitle(
            text: '基础属性 · 已分配 $_usedBaseCards/$_baseBudget 次',
          ),
          const Spacer(),
          TextButton(
            onPressed: _baseBudget > 0 && _baseCardDefs.isNotEmpty
                ? _distributeBaseCardsEvenly
                : null,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              '一键均摊',
              style: JourneyTheme.caption.copyWith(color: JourneyTheme.gold),
            ),
          ),
        ],
      ),
      if (_baseBudget == 0)
        const JourneyPanel(
          child: Text('本层无需分配基础属性', style: JourneyTheme.caption),
        )
      else if (_baseCardDefs.isEmpty)
        const JourneyPanel(
          child: Text('本层基础属性卡已停用', style: JourneyTheme.caption),
        )
      else ...<Widget>[
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            '可点 +/- 微调，或一键均摊；未分配 '
            '${_baseBudget - _usedBaseCards} 次',
            style: JourneyTheme.caption,
          ),
        ),
        for (final def in _baseCardDefs)
          _baseCardRow(
            code: def.$1,
            name: def.$2,
            desc: def.$3,
          ),
      ],
      const SizedBox(height: 12),
    ];
  }

  List<Widget> _weaponSection() {
    final stage = widget.stage;
    return <Widget>[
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
    ];
  }
}
