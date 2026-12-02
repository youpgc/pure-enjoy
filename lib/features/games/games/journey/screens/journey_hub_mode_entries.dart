import 'package:flutter/material.dart';

import '../widgets/journey_widgets.dart';

/// 幻影试炼入口：未解锁时置灰，按钮文案直接说明解锁条件。
Widget buildJourneyPhantomEntry({
  required bool unlocked,
  required int unlockLevel,
  required VoidCallback onTap,
}) {
  return SizedBox(
    width: double.infinity,
    child: JourneyButton(
      text: unlocked ? '幻影试炼' : '幻影试炼 · 通关$unlockLevel难解锁',
      secondary: true,
      enabled: unlocked,
      onTap: onTap,
    ),
  );
}

/// 模式入口行：无尽妖潮与每日游历并列，每日已功成时置灰。
Widget buildJourneyModeButtons({
  required String dailyLabel,
  required bool dailyPlayed,
  required VoidCallback onEndless,
  required VoidCallback onDaily,
}) {
  return Row(
    children: <Widget>[
      Expanded(
        child: JourneyButton(
          text: '无尽妖潮',
          onTap: onEndless,
        ),
      ),
      const SizedBox(width: 16),
      Expanded(
        child: JourneyButton(
          text: dailyLabel,
          enabled: !dailyPlayed,
          onTap: onDaily,
        ),
      ),
    ],
  );
}
