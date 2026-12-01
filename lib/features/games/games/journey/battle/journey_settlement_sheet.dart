import 'package:flutter/material.dart';

import '../widgets/journey_theme.dart';
import '../widgets/journey_widgets.dart';
import 'journey_battle_controller.dart';

/// 西行·对局结算弹窗（功德单明细：铜钱拾取+通关奖励，复用卡牌语言）。
class JourneySettlementSheet extends StatelessWidget {
  const JourneySettlementSheet({
    super.key,
    required this.result,
    required this.meritGranted,
    required this.firstClear,
    required this.onRetry,
    required this.onExit,
    this.phantomMerit = 0,
    this.phantomTalent = 0,
    this.phantomAchievement = '',
    this.allowRetry = true,
  });

  final JourneyRunResult result;
  final int meritGranted;
  final bool firstClear;
  final VoidCallback onRetry;
  final VoidCallback onExit;
  /// 试炼幻影通关额外奖励：功德与天赋点（普通对局为 0，不展示）。
  final int phantomMerit;
  final int phantomTalent;
  /// 本次幻影通关实际关联的成就 code（普通对局为空，不展示）。
  final String phantomAchievement;

  /// 每日游历不提供「再战此难」（进入即计次，次数有限）。
  final bool allowRetry;

  static Future<void> show(
    BuildContext context, {
    required JourneyRunResult result,
    required int meritGranted,
    required bool firstClear,
    required VoidCallback onRetry,
    required VoidCallback onExit,
    int phantomMerit = 0,
    int phantomTalent = 0,
    String phantomAchievement = '',
    bool allowRetry = true,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      // 拦截系统返回键关闭弹窗（must choose button）：返回键路径走 doNotPop
      // 不触 Navigator 过渡断言；出口按钮的命令式 pop 不受 PopScope 影响
      builder: (_) => PopScope(
        canPop: false,
        child: JourneySettlementSheet(
          result: result,
          meritGranted: meritGranted,
          firstClear: firstClear,
          onRetry: onRetry,
          onExit: onExit,
          phantomMerit: phantomMerit,
          phantomTalent: phantomTalent,
          phantomAchievement: phantomAchievement,
          allowRetry: allowRetry,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cleared = result.cleared;
    return SafeArea(
      child: Container(
        margin: const EdgeInsets.all(14),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: JourneyTheme.bgDeep.withValues(alpha: 0.97),
          borderRadius: BorderRadius.circular(JourneyTheme.radiusPanel),
          border: Border.all(
            color: cleared ? JourneyTheme.gold : JourneyTheme.danger,
            width: 1.4,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: Text(
                cleared ? '功德圆满' : '此难未过',
                style: JourneyTheme.titleLg.copyWith(
                  color: cleared ? JourneyTheme.gold : JourneyTheme.danger,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Center(
              child: Text(
                // levelTitle 已统一带关号（battle screen 结算入参拼接）
                result.levelTitle,
                style: JourneyTheme.caption,
              ),
            ),
            const SizedBox(height: 14),
            JourneyPanel(
              child: Column(
                children: <Widget>[
                  _row('击杀妖怪', '${result.kills}'),
                  _row('功德铜钱', '+${result.meritFromCoins}'),
                  _row('通关奖励', '+${result.meritClearBonus}'),
                  if (firstClear)
                    _row('首通天赋点', '+1'),
                  if (phantomMerit > 0)
                    _row('试炼通关功德', '+$phantomMerit'),
                  if (phantomTalent > 0)
                    _row('试炼天赋点', '+$phantomTalent'),
                  if (phantomAchievement.isNotEmpty)
                    _row('试炼成就', '已解锁'),
                  const Divider(color: JourneyTheme.panelStroke, height: 18),
                  _row(
                    '实际入账功德',
                    '+${meritGranted + phantomMerit}',
                    highlight: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                if (allowRetry)
                  Expanded(
                    child: JourneyButton(
                      text: '再战此难',
                      secondary: true,
                      onTap: onRetry,
                    ),
                  ),
                if (allowRetry) const SizedBox(width: 10),
                Expanded(
                  child: JourneyButton(
                    text: cleared ? '继续西行' : '返回',
                    onTap: onExit,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value, {bool highlight = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: <Widget>[
          Expanded(child: Text(label, style: JourneyTheme.body)),
          Text(
            value,
            style: highlight
                ? JourneyTheme.title.copyWith(color: JourneyTheme.gold)
                : JourneyTheme.body,
          ),
        ],
      ),
    );
  }
}
