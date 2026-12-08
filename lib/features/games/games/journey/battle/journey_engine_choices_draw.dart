part of 'journey_flame_game.dart';

/// 按类权重轮盘抽 [count] 张：每轮先按「有剩余候选的类」的类权重选类别，
/// 再在该类内均匀随机抽一张。候选被抽空（含槽满后该类无新卡）的类
/// 权重剔除，不再参与后续轮盘——即「槽满不占权重」。类权重取后台 economy
/// 组 choice_weight_*，缺省 1；全部退化为均匀随机。
/// 四类一次各最多取 2 张，避免三选一被单一类别占满；仅剩该类时为抽满
/// 仍保留，保证候选耗尽时仍能出满。
List<JourneyUpgradeChoice> _drawWeightedByCategory(
  List<JourneyUpgradeChoice> pool,
  int count,
  JourneyFlameGame game,
) {
  final rng = game.rng;
  final remaining = List<JourneyUpgradeChoice>.from(pool);
  final picked = <JourneyUpgradeChoice>[];

  const categories = <JourneyChoiceCategory>[
    JourneyChoiceCategory.slot,
    JourneyChoiceCategory.passive,
    JourneyChoiceCategory.effect,
    JourneyChoiceCategory.base,
  ];
  double categoryWeight(JourneyChoiceCategory c) {
    final key = switch (c) {
      JourneyChoiceCategory.slot => 'choice_weight_slot',
      JourneyChoiceCategory.passive => 'choice_weight_passive',
      JourneyChoiceCategory.effect => 'choice_weight_effect',
      JourneyChoiceCategory.base => 'choice_weight_base',
    };
    return game.battleNum('economy', key, 1);
  }

  // 四类一次三选一各最多取 2 张，避免单一类别（含基础值）占满选项。
  const maxPerCategoryPerDraw = 2;
  const limitedCategories = <JourneyChoiceCategory>{
    JourneyChoiceCategory.slot,
    JourneyChoiceCategory.passive,
    JourneyChoiceCategory.effect,
    JourneyChoiceCategory.base,
  };

  while (picked.length < count && remaining.isNotEmpty) {
    // 候选被抽空的类不参与本轮（槽满/耗尽即权重剔除）。
    var available =
        categories.where((c) => remaining.any((x) => x.category == c)).toList();
    if (available.isEmpty) break;

    // 已达上限的类别在有其它类候选时剔除；若仅剩该类则保留，
    // 保证仍能抽满（例如图鉴未解锁导致其它类无候选）。
    final overLimit = limitedCategories
        .where((c) =>
            picked.where((x) => x.category == c).length >=
            maxPerCategoryPerDraw)
        .toList();
    if (overLimit.isNotEmpty) {
      final others = available.where((c) => !overLimit.contains(c)).toList();
      if (others.isNotEmpty) available = others;
    }

    var total = 0.0;
    for (final c in available) {
      final w = categoryWeight(c);
      if (w > 0) total += w;
    }
    JourneyChoiceCategory chosen;
    if (total <= 0) {
      // 类权重全部<=0：退化为在有候选的类之间均匀选类，保证仍出满。
      chosen = available[rng.nextInt(available.length)];
    } else {
      var ticket = rng.nextDouble() * total;
      chosen = available.last;
      for (final c in available) {
        final w = categoryWeight(c);
        if (w <= 0) continue;
        ticket -= w;
        if (ticket <= 0) {
          chosen = c;
          break;
        }
      }
    }

    // 类内均匀随机抽一张（权重只在类别层配置，类内不设单项权重）。
    final inClass = remaining.where((x) => x.category == chosen).toList();
    final take = inClass[rng.nextInt(inClass.length)];
    picked.add(take);
    remaining.remove(take);
  }
  return picked;
}
