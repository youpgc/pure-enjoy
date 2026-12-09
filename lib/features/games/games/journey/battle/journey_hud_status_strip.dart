import 'package:flutter/material.dart';

import '../widgets/journey_theme.dart';
import 'journey_battle_controller.dart';

/// 估算角标宽度：文字宽度 + 左右内边距 + 描边。
double _badgeWidth(String label) {
  final painter = TextPainter(
    text: TextSpan(
      text: label,
      style: const TextStyle(
        fontSize: JourneyTheme.badgeFontSize,
        fontWeight: FontWeight.w700,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  return painter.width + 9.6;
}

/// 模拟 Wrap 排列返回占用行数，供折叠决策使用。
int _badgeRows(List<double> widths, double maxWidth) {
  if (widths.isEmpty) return 0;
  var rows = 1;
  var rowWidth = 0.0;
  for (final width in widths) {
    final need = rowWidth <= 0 ? width : rowWidth + 4 + width;
    if (need <= maxWidth) {
      rowWidth = need;
    } else {
      rows++;
      rowWidth = width;
    }
  }
  return rows;
}

/// 按可用宽度折叠角标：最多保留两行，超出部分汇总为 +N。
List<(String, Color)> _foldBadges(
  List<(String, Color)> badges,
  double maxWidth,
) {
  if (badges.isEmpty) return badges;
  final badgeWidths = <double>[
    for (final badge in badges) _badgeWidth(badge.$1)
  ];
  for (var keep = badges.length; keep > 0; keep--) {
    final hidden = badges.length - keep;
    final visible = <(String, Color)>[...badges.take(keep)];
    final widths = <double>[...badgeWidths.take(keep)];
    if (hidden > 0) {
      final fold = '+$hidden';
      visible.add((fold, JourneyTheme.textFaint));
      widths.add(_badgeWidth(fold));
    }
    if (_badgeRows(widths, maxWidth) <= 2) return visible;
  }
  return <(String, Color)>[];
}

/// 追加计时类角标：剩余秒数向上取整，0 时不占位。
void _addTimeBadge(
  List<(String, Color)> badges,
  String label,
  double remain,
  Color color,
) {
  if (remain > 0) badges.add(('$label ${remain.ceil()}s', color));
}

/// 玩家负面态角标条：血条行下方独占一行，按优先级 Wrap 排列；
/// 固定预留两行高度，空态也占位，状态变化不挤压面板其他行。
/// 角标数按面板实际可用宽度折叠，保证任意状态组合不超出预留高度。
/// 秒数向上取整，叠层状态直接显示层数。
class JourneyStatusStrip extends StatelessWidget {
  const JourneyStatusStrip({super.key, required this.controller});

  /// 角标胶囊固定高度：由字号派生，避免平台字体行高差异撑破预留高度。
  static const double badgeHeight = JourneyTheme.badgeFontSize + 8;

  /// 两行角标预留高度：两行胶囊 + 行距 3px + 顶部间距 3px。
  static const double reservedHeight = badgeHeight * 2 + 6;

  final JourneyBattleController controller;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: controller.hud.debuffs.statusRevision,
      builder: (context, _, __) {
        final hud = controller.hud.debuffs;
        final badges = <(String, Color)>[];

        _addTimeBadge(
            badges, '中毒', hud.poisonRemain.value, JourneyTheme.debuffPoison);
        _addTimeBadge(
            badges, '持续', hud.dotRemain.value, JourneyTheme.debuffDot);
        _addTimeBadge(
            badges, '定身', hud.rootRemain.value, JourneyTheme.debuffRoot);
        _addTimeBadge(badges, '禁疗', hud.healBlockRemain.value,
            JourneyTheme.debuffHealBlock);
        _addTimeBadge(badges, '困形', hud.imprisonedRemain.value,
            JourneyTheme.debuffImprison);
        _addTimeBadge(badges, '混乱', hud.confuseRemain.value,
            JourneyTheme.debuffConfuse);
        _addTimeBadge(
            badges, '致盲', hud.blindRemain.value, JourneyTheme.debuffBlind);
        _addTimeBadge(
            badges, '减速', hud.chillRemain.value, JourneyTheme.debuffChill);
        _addTimeBadge(badges, '破甲', hud.armorBreakRemain.value,
            JourneyTheme.debuffArmorBreak);
        _addTimeBadge(
            badges, '封印', hud.sealRemain.value, JourneyTheme.debuffSeal);
        _addTimeBadge(
            badges, '套取', hud.drainRemain.value, JourneyTheme.debuffDrain);
        if (hud.stingStacks.value > 0) {
          badges
              .add(('毒刺 ${hud.stingStacks.value}层', JourneyTheme.debuffSting));
        }
        if (hud.silkStacks.value > 0) {
          badges.add(('情丝 ${hud.silkStacks.value}层', JourneyTheme.debuffSilk));
        }
        return LayoutBuilder(
          builder: (context, constraints) {
            final visible = _foldBadges(badges, constraints.maxWidth);
            return SizedBox(
              height: reservedHeight,
              child: Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Wrap(
                  spacing: 4,
                  runSpacing: 3,
                  children: <Widget>[
                    for (final badge in visible) _badge(badge.$1, badge.$2),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  /// 紧凑胶囊：颜色统一取自负面态色表；角色光效与 DOT 飘字复用其中对应项。
  /// 宽度按内容自适应（Row mainAxisSize.min），不用 alignment——后者会被
  /// 包成 Expand 的 Align，在 Wrap 的宽松约束下撑满整行，退化成一行一个。
  Widget _badge(String label, Color color) {
    return Container(
      height: badgeHeight,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.7), width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            label,
            style: TextStyle(
              fontSize: JourneyTheme.badgeFontSize,
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
