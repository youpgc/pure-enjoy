// part 内的分配方法仍由 State 宿主调用，setState 只刷新本页表单状态。
// ignore_for_file: invalid_use_of_protected_member

part of 'journey_phantom_loadout_screen.dart';

/// 基础属性卡的取值、分配与展示：与常规三选一同源，停用卡不参与分配。
extension _JourneyPhantomLoadoutBaseCards
    on _JourneyPhantomLoadoutScreenState {
  /// 基础卡单卡数值：与常规选卡弹窗同源（表值>0 优先，否则 globals 兜底）。
  double _baseCardValue(String code, double fallback) {
    final config = JourneyConfigService.instance.cached;
    final table = config?.upgradeCardMap()[code]?.value ?? 0;
    if (table > 0) return table;
    switch (code) {
      case 'attack':
        return config?.upgradeAttack ?? kJourneyUpgradeAttack;
      case 'max_hp':
        return config?.upgradeHp ?? 20;
      case 'move_speed':
        return config?.upgradeMove ?? kJourneyUpgradeMovePx;
      case 'regen':
        return config?.upgradeRegen ?? 1.0;
      case 'pickup_range':
        return config?.upgradePickup ?? 18;
      default:
        return fallback;
    }
  }

  int _baseCardTimes(String code) => _baseCards[code] ?? 0;

  /// 攻击加成累计上限：与引擎共用同一配置口径。
  double get _attackCap =>
      JourneyConfigService.instance.cached?.attackUpgradeCap ??
      kJourneyAttackUpgradeCap;

  /// 攻击卡可分配的最大次数：最后一次允许只吃到剩余额度。
  int get _maxAttackTimes {
    final step = _baseCardValue('attack', kJourneyUpgradeAttack);
    if (step <= 0) return 0;
    return math.max(0, (_attackCap / step).ceil());
  }

  /// 当前启用的基础属性卡编码：表中缺行按启用处理，只有显式停用才剔除。
  Set<String> get _enabledBaseCodes {
    const allCodes = <String>{
      'attack',
      'max_hp',
      'move_speed',
      'regen',
      'pickup_range',
    };
    final disabled = JourneyConfigService.instance.cached
            ?.upgradeCardMap()
            .entries
            .where((e) => !e.value.enabled)
            .map((e) => e.key)
            .toSet() ??
        const <String>{};
    return allCodes.difference(disabled);
  }

  void _adjustBaseCard(String code, int delta) {
    setState(() {
      final cur = _baseCardTimes(code);
      final next = cur + delta;
      if (next < 0) return;
      if (next == 0) {
        _baseCards.remove(code);
        return;
      }
      if (_usedBaseCards - cur + next > _baseBudget) return;
      if (code == 'attack' && next > _maxAttackTimes) return;
      _baseCards[code] = next;
    });
  }

  /// 一键均摊：把基础属性预算轮流分给启用卡；攻击卡达上限后，
  /// 剩余次数自动落到其他卡，避免分配了却不产生收益。
  void _distributeBaseCardsEvenly() {
    setState(() {
      final codes = _baseCardDefs.map((d) => d.$1).toList(growable: false);
      if (codes.isEmpty) return;
      final next = <String, int>{for (final code in codes) code: 0};
      var remaining = _baseBudget;
      while (remaining > 0) {
        var placed = false;
        for (final code in codes) {
          if (remaining <= 0) break;
          if (code == 'attack' && next[code]! >= _maxAttackTimes) continue;
          next[code] = next[code]! + 1;
          remaining--;
          placed = true;
        }
        if (!placed) break;
      }
      _baseCards
        ..clear()
        ..addEntries(next.entries
            .where((e) => e.value > 0)
            .map((e) => MapEntry<String, int>(e.key, e.value)));
    });
  }

  /// 基础属性卡定义（code / 名称 / 每卡数值文案），停用的卡不参与分配。
  List<(String, String, String)> get _baseCardDefs {
    final enabled = _enabledBaseCodes;
    return <(String, String, String)>[
      ('attack', '伏魔真力',
          '攻击 +${_baseCardValue('attack', kJourneyUpgradeAttack).round()}'
          ' · 累计上限 +${_attackCap.round()}'),
      ('max_hp', '蟠桃益气',
          '生命 +${_baseCardValue('max_hp', 20).round()}'),
      ('move_speed', '筋斗云气',
          '移速 +${_baseCardValue('move_speed', kJourneyUpgradeMovePx).round()}'),
      ('regen', '木灵回春',
          '回复 +${_baseCardValue('regen', 1.0).toStringAsFixed(1)}/秒'),
      ('pickup_range', '紫金磁引',
          '拾取范围 +${_baseCardValue('pickup_range', 18).round()}'),
    ].where((d) => enabled.contains(d.$1)).toList(growable: false);
  }

  /// 基础属性卡行：点击 +/- 分配次数，每卡=1次，受基础属性卡预算约束。
  Widget _baseCardRow({
    required String code,
    required String name,
    required String desc,
  }) {
    final times = _baseCardTimes(code);
    final atCap = code == 'attack' && times >= _maxAttackTimes;
    final canAdd = _usedBaseCards < _baseBudget && !atCap;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: JourneyCard(
        child: Row(
          children: <Widget>[
            const SizedBox(width: 30),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(name, style: JourneyTheme.body),
                  Text(desc, style: JourneyTheme.caption),
                  if (atCap)
                    const Text('已达上限，再加不再提升',
                        style: JourneyTheme.caption),
                ],
              ),
            ),
            _levelButton(
              icon: Icons.remove,
              enabled: times > 0,
              onTap: () => _adjustBaseCard(code, -1),
            ),
            SizedBox(
              width: 28,
              child: Text(
                '×$times',
                textAlign: TextAlign.center,
                style: JourneyTheme.body,
              ),
            ),
            _levelButton(
              icon: Icons.add,
              enabled: canAdd,
              onTap: () => _adjustBaseCard(code, 1),
            ),
          ],
        ),
      ),
    );
  }
}
