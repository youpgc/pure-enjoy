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
///   未达标红显「有风险」而非禁止。

/// 属性要求摘要行（智力 20 · 力量 15）：未达标项红显加粗（风险提示）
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
    // 秘境：四维最大值 >= 任一 req.value 即整行安全（与 claim v_attr_ok 同构）
    final maxAttr = PetAttrKey.values
        .map((k) => attrs[k.code] ?? 0)
        .fold<int>(0, (a, b) => a > b ? a : b);
    final hiddenSafe = hidden &&
        reqs.any((r) => maxAttr >= ((r['value'] as num?)?.toInt() ?? 1 << 30));
    final spans = <InlineSpan>[];
    for (final r in reqs) {
      final key = PetAttrKey.fromCode(r['attr'] as String?);
      final value = (r['value'] as num?)?.toInt();
      if (key == null || value == null) continue;
      final ok = hidden
          ? hiddenSafe
          : (attrs[key.code] ?? 0) >= value;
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
/// 普通图未达标项红显；秘境按任一属性达标判定安全（红显同口径）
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
