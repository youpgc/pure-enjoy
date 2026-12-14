import 'package:flutter/material.dart';

import '../../../constants/pet.dart';
import '../models/pet_rpc_models.dart';

/// 历险页卡片组件
///
/// 承载属性要求行与「为你匹配」推荐卡，保证历险页行数在 500 以内。
/// 语义对齐服务端
/// - 等级 = 硬门槛（不达标 UI 灰置，start 校验 PET_LEVEL_TOO_LOW）；
/// - 属性 = 结算判据（不达标仍可出发）；普通图按指定属性逐项达标，
///   秘境按「任一属性达到任一门槛」判定安全（与 claim 结算同构）→
///   未达标红显「有风险」而非禁止；秘境属性行只显示统一门槛数值
///   （不显示属性名，属性名不参与判定），普通图逐项显示「属性 N」。

/// 属性要求摘要行：普通图逐项展示（智力 20 · 力量 15），未达标项红显加粗；
/// 秘境展示统一门槛（任一属性 ≥ N），不绑定具体属性名
class PetAttrReqText extends StatelessWidget {
  const PetAttrReqText({
    super.key,
    required this.reqs,
    required this.attrs,
    this.hidden = false,
  });

  /// spot.attr_requirements：[{attr, value}]
  final List<Map<String, dynamic>> reqs;

  /// 当前宠物四维属性（键与 PetAttrKey.code 对齐）
  final Map<String, int> attrs;

  /// 秘境：任一属性达到任一门槛即安全；普通图按指定属性逐项判定
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    // 秘境安全判定只认数值、不认属性名（服务端 claim/match 同构），
    // 故展示统一门槛而非逐条属性名：取最低门槛，满足它即安全
    if (hidden) {
      final values = reqs
          .map((r) => (r['value'] as num?)?.toInt())
          .whereType<int>()
          .toList();
      if (values.isEmpty) return const SizedBox.shrink();
      final threshold = values.reduce((a, b) => a < b ? a : b);
      final maxAttr = PetAttrKey.values
          .map((k) => attrs[k.code] ?? 0)
          .fold<int>(0, (a, b) => a > b ? a : b);
      final ok = maxAttr >= threshold;
      return Text(
        '任一属性 ≥ $threshold',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 11,
          fontWeight: ok ? FontWeight.w400 : FontWeight.w700,
          color: ok ? cs.onSurfaceVariant : cs.error,
        ),
      );
    }
    // 普通图：按指定属性逐项展示、逐项判定，未达标项红显加粗
    final spans = <InlineSpan>[];
    for (final r in reqs) {
      final key = PetAttrKey.fromCode(r['attr'] as String?);
      final value = (r['value'] as num?)?.toInt();
      if (key == null || value == null) continue;
      final ok = (attrs[key.code] ?? 0) >= value;
      spans.add(TextSpan(
        text: '${key.label} $value',
        style: TextStyle(
          fontSize: 11,
          fontWeight: ok ? FontWeight.w400 : FontWeight.w700,
          color: ok ? cs.onSurfaceVariant : cs.error,
        ),
      ));
      spans.add(const TextSpan(text: '  ', style: TextStyle(fontSize: 11)));
    }
    if (spans.isEmpty) return const SizedBox.shrink();
    return Text.rich(
      TextSpan(children: spans),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}

/// 「为你匹配」推荐卡（rpc_pet_adventure_match 随机标推荐的历险地；
///  可一键展开档位选择，也可忽略自行挑）
class PetMatchBanner extends StatelessWidget {
  const PetMatchBanner({super.key, required this.spotName, this.onTap});

  final String spotName;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: cs.primaryContainer,
      child: ListTile(
        dense: true,
        leading: Icon(Icons.auto_awesome_outlined, color: cs.primary),
        title: Text('为你匹配 · $spotName',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        subtitle: const Text('根据宠物当前条件推荐，点击查看游历时长',
            style: TextStyle(fontSize: 11)),
        trailing: const Icon(Icons.chevron_right, size: 18),
        onTap: onTap,
      ),
    );
  }
}

/// 历险地卡片：等级硬门槛灰置（服务端 start 同校验）；属性要求 = 遇险开关
///
/// 普通图逐项显示「属性 N」、未达标红显；秘境显示「任一属性 ≥ N」
/// （红显按四维最大值判定，与服务端 claim 同口径）
Widget petSpotCard(
  BuildContext context, {
  Key? key,
  required PetSpotModel spot,
  required int petLevel,
  required Map<String, int> petAttrs,
  required VoidCallback onTap,
  bool highlight = false,
}) {
  final cs = Theme.of(context).colorScheme;
  final req = spot.requiredLevel;
  final locked = req != null && petLevel < req;
  final hasReq = spot.attrRequirements.isNotEmpty;
  return Card(
    key: key,
    // 推荐地图高亮边框:与普通卡视觉区分
    color: highlight ? cs.primaryContainer.withValues(alpha: 0.35) : null,
    shape: highlight
        ? RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: cs.primary, width: 2))
        : null,
    child: ListTile(
      // 左侧统一导航图标（锁定态由右侧锁标示，不换锁图标）
      leading: Icon(Icons.explore_outlined,
          color: highlight ? cs.primary : null),
      title: Text(spot.name),
      subtitle: (req != null || hasReq)
          ? Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (req != null)
                    Text(
                      locked ? 'Lv.$req 解锁' : '等级达标 Lv.$req',
                      style: TextStyle(
                          fontSize: 11,
                          color: locked ? cs.error : cs.onSurfaceVariant),
                    ),
                  if (hasReq)
                    PetAttrReqText(
                        reqs: spot.attrRequirements,
                        attrs: petAttrs,
                        hidden: spot.hidden),
                ],
              ),
            )
          : null,
      isThreeLine: req != null && hasReq,
      trailing: locked
          ? const Icon(Icons.lock_outline, size: 18)
          : const Icon(Icons.chevron_right),
      onTap: locked ? null : onTap,
    ),
  );
}
