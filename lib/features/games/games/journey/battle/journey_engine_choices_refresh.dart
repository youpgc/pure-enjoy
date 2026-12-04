part of 'journey_flame_game.dart';

/// 本轮展示的候选是否还能刷新：排除当前展示卡后剩余候选不少于三张才允许。
/// 复用 _buildChoicePool 的同一口径（含轮空与保底），确保按钮禁用判定与
/// 刷新实际重抽结果一致；候选不足时刷新只会得到二选一/单选，故直接禁刷。
bool canRefreshChoices(
  JourneyFlameGame game,
  List<JourneyUpgradeChoice> current,
) {
  if (current.isEmpty) return true;
  final excluded = {for (final c in current) _refreshChoiceKey(c)};
  // 只读判定：保底卡用固定身份，不推进随机数序列。
  return _buildChoicePool(
    game,
    excludeKeys: excluded,
    useRandomFallbackCode: false,
  ).length >= 3;
}

/// 三选一刷新：扣局内功德并把本次展示的卡整轮排除后重抽。
/// 返回 null 表示功德不足（未扣款、卡池不变），调用方据此保持弹窗原状。
/// 刷新次数在引擎侧按本局累计（跨选卡弹窗），消耗见 journeyChoiceRefreshCost。
List<JourneyUpgradeChoice>? refreshUpgradeChoices(
  JourneyFlameGame game,
  int cost,
  List<JourneyUpgradeChoice> current,
) {
  // 候选不足时禁止刷新：避免扣费后只抽到二选一/单选。
  // 与按钮灰掉判定同源于 canRefreshChoices，此处为引擎侧最后一道防线。
  if (!canRefreshChoices(game, current)) return null;
  if (!game.spendMeritCoins(cost)) return null;
  game.controller.hud.choiceRefreshTimes.value++;
  // 被刷掉的当前展示卡并入本会话已展示集合，选卡时一并转入下一轮轮空，
  // 避免下一轮三选一再次遇到被刷新过却没选的卡。
  game._currentShownNonBase.addAll({
    for (final c in current)
      if (c.category != JourneyChoiceCategory.base) _choiceKey(c),
  });
  final excluded = {for (final c in current) _refreshChoiceKey(c)};
  return drawChoices(game, excludeKeys: excluded);
}
