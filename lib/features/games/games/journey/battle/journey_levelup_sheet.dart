import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../widgets/journey_theme.dart';
import 'journey_battle_controller.dart';
import 'journey_battle_overlays.dart';
import 'journey_sprites.dart';

/// 局内升级三选一弹窗（全宽竖排卡牌，金色品质光效）。
///
/// 竖排全宽而非三列横排：真机窄屏下每列仅 ~100dp，长文案必然截断；
/// 全宽卡文案区 ~270dp，标题与描述不限行完整展示。
/// 右上角刷新按钮按局内功德重抽本轮候选，消耗逐次翻倍并封顶。
class JourneyLevelUpSheet extends StatefulWidget {
  const JourneyLevelUpSheet({
    super.key,
    required this.level,
    required this.choices,
    required this.onPick,
    required this.meritCoins,
    required this.choiceRefreshTimes,
    required this.canChoiceRefresh,
    required this.onRefresh,
  });

  final int level;
  final List<JourneyUpgradeChoice> choices;
  final ValueChanged<JourneyUpgradeChoice> onPick;

  /// 局内功德余额（非全局功德）：刷新按钮禁用判定与确认弹窗展示同源。
  final ValueListenable<int> meritCoins;

  /// 本局累计刷新次数（引擎侧权威）：费用跨选卡弹窗保持、随新局归零。
  final ValueListenable<int> choiceRefreshTimes;

  /// 当前候选是否还能刷新（引擎侧权威）：不足三张候选时灰掉刷新按钮。
  final ValueListenable<bool> canChoiceRefresh;

  /// 刷新回调：返回 null=功德不足未扣款，调用方保持原候选；
  /// 非 null=已扣局内功德的新候选集。
  final List<JourneyUpgradeChoice>? Function(
    int cost,
    List<JourneyUpgradeChoice> current,
  ) onRefresh;

  static Future<void> show(
    BuildContext context, {
    required int level,
    required List<JourneyUpgradeChoice> choices,
    required ValueChanged<JourneyUpgradeChoice> onPick,
    required ValueListenable<int> meritCoins,
    required ValueListenable<int> choiceRefreshTimes,
    required ValueListenable<bool> canChoiceRefresh,
    required List<JourneyUpgradeChoice>? Function(
      int cost,
      List<JourneyUpgradeChoice> current,
    ) onRefresh,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      // 拦截系统返回键关闭弹窗（must pick）：返回键路径走 doNotPop 不触
      // Navigator 过渡断言；选卡按钮的命令式 pop 不受 PopScope 影响
      builder: (_) => PopScope(
        canPop: false,
        child: JourneyLevelUpSheet(
          level: level,
          choices: choices,
          onPick: onPick,
          meritCoins: meritCoins,
          choiceRefreshTimes: choiceRefreshTimes,
          canChoiceRefresh: canChoiceRefresh,
          onRefresh: onRefresh,
        ),
      ),
    );
  }

  @override
  State<JourneyLevelUpSheet> createState() => _JourneyLevelUpSheetState();
}

class _JourneyLevelUpSheetState extends State<JourneyLevelUpSheet> {
  late List<JourneyUpgradeChoice> _choices = widget.choices;
  bool _refreshing = false;

  /// 费用按引擎侧本局累计次数实时计算，跨选卡弹窗保持。
  int get _cost => journeyChoiceRefreshCost(widget.choiceRefreshTimes.value);

  /// 二次确认后扣局内功德重抽；余额不足或放弃时保持原候选。
  /// 次数由引擎在扣费成功后递增，弹窗不另存计数，避免跨弹窗漂移。
  Future<void> _refresh() async {
    if (_refreshing) return;
    if (!widget.canChoiceRefresh.value) return;
    final cost = _cost;
    final balance = widget.meritCoins.value;
    if (balance < cost) return;
    _refreshing = true;
    try {
      final confirmed = await JourneyPromptSheets.showChoiceRefresh(
        context,
        cost: cost,
        meritBalance: balance,
      );
      if (!confirmed || !mounted) return;
      final next = widget.onRefresh(cost, _choices);
      if (next == null || next.isEmpty || !mounted) return;
      setState(() => _choices = next);
    } finally {
      _refreshing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
        child: Container(
          margin: const EdgeInsets.all(14),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: JourneyTheme.bgDeep.withValues(alpha: 0.97),
            borderRadius: BorderRadius.circular(JourneyTheme.radiusPanel),
            border: Border.all(color: JourneyTheme.gold, width: 1.4),
          ),
          // 弹窗内容（竖排三卡）在矮屏×窄屏组合下可能越过 bottom sheet
          // 默认上限（屏高×9/16，isScrollControlled:false），滚动兜底防溢出
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Align(
                  alignment: AlignmentDirectional.topEnd,
                  child: _RefreshButton(
                    meritCoins: widget.meritCoins,
                    choiceRefreshTimes: widget.choiceRefreshTimes,
                    canChoiceRefresh: widget.canChoiceRefresh,
                    onTap: _refresh,
                  ),
                ),
                const SizedBox(height: 4),
                Center(
                  child: Text('第 ${widget.level} 层 · 神通三选一',
                      style: JourneyTheme.titleLg.copyWith(
                          color: JourneyTheme.gold)),
                ),
                const SizedBox(height: 12),
                for (var i = 0; i < _choices.length; i++) ...<Widget>[
                  if (i > 0) const SizedBox(height: 8),
                  _ChoiceCard(
                    choice: _choices[i],
                    onPick: () {
                      Navigator.of(context).pop();
                      widget.onPick(_choices[i]);
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
    );
  }
}

/// 刷新按钮：按钮文案实时显示本次消耗，功德不足或候选不足时禁用。
/// 同时监听功德余额、累计刷新次数与候选可刷状态：次数跨弹窗累计费用递增；
/// 排除本轮候选后不足三张时灰掉按钮并提示「候选不足」，避免二选一。
class _RefreshButton extends StatelessWidget {
  const _RefreshButton({
    required this.meritCoins,
    required this.choiceRefreshTimes,
    required this.canChoiceRefresh,
    required this.onTap,
  });

  final ValueListenable<int> meritCoins;
  final ValueListenable<int> choiceRefreshTimes;
  final ValueListenable<bool> canChoiceRefresh;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: canChoiceRefresh,
      builder: (context, canRefresh, _) {
        return ValueListenableBuilder<int>(
          valueListenable: choiceRefreshTimes,
          builder: (context, times, _) {
            final cost = journeyChoiceRefreshCost(times);
            return ValueListenableBuilder<int>(
              valueListenable: meritCoins,
              builder: (context, balance, _) {
                final enabled = canRefresh && balance >= cost;
                final color =
                    enabled ? JourneyTheme.gold : JourneyTheme.textFaint;
                final label = canRefresh ? '刷新 $cost' : '候选不足';
                return InkWell(
                  onTap: enabled ? onTap : null,
                  borderRadius:
                      BorderRadius.circular(JourneyTheme.radiusButton),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                    decoration: BoxDecoration(
                      color: JourneyTheme.panelRaised,
                      borderRadius:
                          BorderRadius.circular(JourneyTheme.radiusButton),
                      border:
                          Border.all(color: color.withValues(alpha: 0.7)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(Icons.refresh, size: 14, color: color),
                        const SizedBox(width: 3),
                        Text(label,
                            style: TextStyle(fontSize: 11, color: color)),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}

class _ChoiceCard extends StatelessWidget {
  final JourneyUpgradeChoice choice;
  final VoidCallback onPick;

  const _ChoiceCard({required this.choice, required this.onPick});

  /// 通用成长项 → Material 图标：被动 盾、触发 ⚡、攻击 火、移速 风、
  /// 生命 心、回复 十、磁引 罗盘；一眼区分成长类别。
  /// 带 code 的维度/法宝卡不用本表，改用与 HUD 槽位同源的 SVG。
  static IconData _iconOf(JourneyUpgradeKind kind) => switch (kind) {
        JourneyUpgradeKind.slotLearn ||
        JourneyUpgradeKind.slotUpgrade =>
          Icons.auto_awesome,
        JourneyUpgradeKind.passiveGrant => Icons.shield,
        JourneyUpgradeKind.effectGrant => Icons.bolt,
        JourneyUpgradeKind.attack => Icons.local_fire_department,
        JourneyUpgradeKind.moveSpeed => Icons.air,
        JourneyUpgradeKind.maxHp => Icons.favorite,
        JourneyUpgradeKind.regen => Icons.healing,
        JourneyUpgradeKind.pickupRange => Icons.explore,
      };

  /// 卡面图标：维度卡取 HUD 武器维度槽的 icon_slot SVG，被动/特效法宝卡
  /// 取 HUD 被动槽与图鉴同源的 weapon SVG，保证选卡图标与入槽后显示一致；
  /// 无载荷的通用成长项仍用 Material 图标，素材缺失时回落同表图标。
  Widget _icon() {
    final fallback =
        Icon(_iconOf(choice.kind), color: JourneyTheme.gold, size: 21);
    if (choice.code.isEmpty) return fallback;
    final isSlot = choice.kind == JourneyUpgradeKind.slotLearn ||
        choice.kind == JourneyUpgradeKind.slotUpgrade;
    final isWeapon = choice.kind == JourneyUpgradeKind.passiveGrant ||
        choice.kind == JourneyUpgradeKind.effectGrant;
    if (!isSlot && !isWeapon) return fallback;
    final size = isSlot ? 22.0 : 24.0;
    return SvgPicture.asset(
      isSlot
          ? JourneySprites.slotIcon(choice.code)
          : JourneySprites.weapon(choice.code),
      width: size,
      height: size,
      errorBuilder: (_, __, ___) => fallback,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPick,
        borderRadius: BorderRadius.circular(JourneyTheme.radiusCard),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: JourneyTheme.panel,
            borderRadius: BorderRadius.circular(JourneyTheme.radiusCard),
            border: Border.all(color: JourneyTheme.goldDeep, width: 1.2),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: JourneyTheme.gold.withValues(alpha: 0.18),
                blurRadius: 12,
              ),
            ],
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: JourneyTheme.bgBase,
                  border: Border.all(
                      color: JourneyTheme.gold.withValues(alpha: 0.85),
                      width: 1.2),
                ),
                child: _icon(),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      choice.title,
                      style: JourneyTheme.title.copyWith(fontSize: 15),
                    ),
                    Text(
                      choice.desc,
                      style: JourneyTheme.faint,
                      // 不限行数：描述完整展示（竖排全宽卡空间充足）
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.chevron_right,
                  color: JourneyTheme.gold, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
