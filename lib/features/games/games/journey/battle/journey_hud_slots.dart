import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../widgets/journey_theme.dart';
import '../services/journey_config_service.dart';
import 'journey_battle_controller.dart';
import 'journey_sprites.dart';

/// 法宝槽栏（HUD 覆盖层子组件，独立文件避免主文件超行限）：
/// 上排=武器维度槽 6（金框：维度图标 + 等级角标——初始武器特效槽 +
/// 习得维度）；中排=被动加持槽 6（蓝框）；下排=触发型法宝槽 6（紫框，
/// 命中/受击/暴击/周期触发）。槽位结构随 slotsRevision 重建，冷却蒙层由
/// 各槽独立监听，只有冷却变化的槽重建蒙层，静态图标保持复用。
class JourneyHudSlotBar extends StatelessWidget {
  const JourneyHudSlotBar({super.key, required this.controller});

  /// 槽栏宽度：6 格 ×（30 槽宽 + 4 格间距），供下方负面态角标条同宽对齐。
  static const double barWidth = 6 * 34;

  final JourneyBattleController controller;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: controller.hud.slotsRevision,
      builder: (context, _, __) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _dimensionRow(controller.activeSlots),
          const SizedBox(height: 4),
          _slotRow(controller.passiveSlots, JourneyTheme.slotPassive),
          const SizedBox(height: 4),
          _slotRow(controller.effectSlots, JourneyTheme.slotEffect),
        ],
      ),
    );
  }

  /// 单槽冷却包装：每格独立监听冷却快照，只有自身 code 的快照对象变化
  /// 才重建；静态槽体按冷却中/就绪两态缓存，持续倒计时只重绘蒙层。
  Widget _cooldownSlot({
    required Key key,
    required String code,
    required Widget Function(bool cooling) builder,
    Widget Function()? foregroundBuilder,
    bool hasCoolingVisual = true,
  }) {
    return _CooldownSlot(
      key: key,
      code: code,
      notifier: controller.hud.slotCooldowns,
      builder: builder,
      foregroundBuilder: foregroundBuilder,
      hasCoolingVisual: hasCoolingVisual,
    );
  }

  /// 维度槽：6 格，每格显示维度图标 + 右下角等级角标。
  Widget _dimensionRow(List<JourneyWeaponSlot> slots) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (var i = 0; i < 6; i++)
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: i < slots.length
                ? _cooldownSlot(
                    key: ValueKey<String>('dim-$i'),
                    code: slots[i].code,
                    hasCoolingVisual: false,
                    builder: (_) => _dimensionSlot(slots[i]),
                    foregroundBuilder: () => _dimensionBadges(slots[i]),
                  )
                : _emptySlot(JourneyTheme.gold),
          ),
      ],
    );
  }

  Widget _dimensionSlot(JourneyWeaponSlot slot) {
    return Container(
      width: 30,
      height: 30,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: JourneyTheme.bgDeep.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(
          color: _isSlotMax(slot)
              ? JourneyTheme.slotMax
              : JourneyTheme.slotDimension,
          width: 1.6,
        ),
      ),
      child: Center(
        child: SvgPicture.asset(
          JourneySprites.slotIcon(slot.code),
          width: 16,
          height: 16,
          // 图标缺失回落两字简称，槽位语义不丢
          errorBuilder: (_, __, ___) => Text(
            _slotAbbr(slot.code),
            style: const TextStyle(
              fontSize: 11,
              height: 1.0,
              color: JourneyTheme.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }

  /// 满级判定：journey_weapon_slots.max_level 配置驱动（缺省回落 9）
  bool _isSlotMax(JourneyWeaponSlot slot) {
    final maxLv =
        JourneyConfigService.instance.cached
            ?.slotDefMap()[slot.code]
            ?.maxLevel ??
        9;
    return slot.level >= maxLv;
  }

  /// 角标置于冷却蒙层之上，回元/护体冷却期间不被扇形压暗。
  Widget _dimensionBadges(JourneyWeaponSlot slot) {
    final isMax = _isSlotMax(slot);
    return Stack(
      children: <Widget>[
        // 满级标识：左下角 max（槽位达上限，不再出现在三选一）
        if (isMax)
          const Positioned(
            left: 1,
            bottom: 0,
            child: Text(
              'max',
              style: TextStyle(
                fontSize: 8,
                height: 1.0,
                color: JourneyTheme.slotMax,
                fontWeight: FontWeight.w800,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
        Positioned(
          right: 1,
          bottom: 0,
          child: Text(
            '${slot.level}',
            style: const TextStyle(
              fontSize: 9,
              height: 1.0,
              color: JourneyTheme.gold,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }

  Widget _slotRow(List<String> codes, Color stroke) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (var i = 0; i < 6; i++)
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: i < codes.length
                ? _cooldownSlot(
                    key: ValueKey<String>('relic-$i'),
                    code: codes[i],
                    builder: (cooling) =>
                        _filledSlot(codes[i], stroke, cooling),
                  )
                : _emptySlot(stroke),
          ),
      ],
    );
  }

  Widget _emptySlot(Color stroke) {
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: stroke.withValues(alpha: 0.35), width: 1),
      ),
    );
  }

  Widget _filledSlot(String code, Color stroke, bool cooling) {
    final icon = SvgPicture.asset(
      JourneySprites.weapon(code),
      width: 22,
      height: 22,
      errorBuilder: (_, __, ___) =>
          Icon(Icons.auto_awesome, color: stroke, size: 16),
    );
    return Container(
      width: 30,
      height: 30,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: JourneyTheme.bgDeep.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(
          color: cooling ? stroke.withValues(alpha: 0.4) : stroke,
          width: 1.6,
        ),
      ),
      child: Center(child: icon),
    );
  }

  /// 维度槽简称（SVG 缺失回落用，取两字简称；全名见维度定义表）。
  String _slotAbbr(String code) {
    const names = <String, String>{
      'radius': '臂展',
      'speed': '转速',
      'damage': '伤害',
      'knockback': '击退',
      'lifesteal': '汲取',
      'pierce': '穿刺',
      'magnet': '磁吸',
      'burn': '灼烧',
      'clone': '分身',
      'crit_rate': '暴击',
      'crit_damage': '暴伤',
      'armor': '护甲',
      'vitality': '生机',
      'cloud': '腾云',
      'ward': '金刚',
      'reflect': '金钟罩',
      'execute': '处决',
      'recovery': '回元',
      'shield': '护体',
      'slow': '缚灵',
      'bloodlust': '嗜血',
      'desperation': '背水',
      'supersonic': '超音',
      'heavy_strike': '重击',
      'burden': '负重',
      'qiankun': '乾坤',
      'poison': '淬毒',
    };
    final name = names[code] ?? code;
    return name.length > 2 ? name.substring(0, 2) : name;
  }
}

/// 计时槽时钟蒙层：缺口自 12 点起顺时针扩展，剩余部分以半透明扇形压暗，
/// 圆心叠加剩余整秒文案。progress=剩余/周期，随倒计时推进蒙层收缩至消失。
Widget _buildCooldownOverlay(JourneySlotCooldown cd) {
  return Positioned.fill(
    child: RepaintBoundary(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(7),
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              child: CustomPaint(painter: _CooldownPainter(cd.progress)),
            ),
            Center(
              child: Text(
                '${cd.secs}',
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.0,
                  color: JourneyTheme.cooldownSec,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// 单槽冷却监听：冷却快照整体替换时只比对自身 code，无变化不重建；
/// 静态槽体按冷却中/就绪两态缓存，持续倒计时只重建蒙层。
/// 前景层（维度槽角标）置于蒙层之上，保持冷却前的视觉层级。
class _CooldownSlot extends StatefulWidget {
  const _CooldownSlot({
    super.key,
    required this.code,
    required this.notifier,
    required this.builder,
    this.foregroundBuilder,
    this.hasCoolingVisual = true,
  });

  final String code;
  final ValueNotifier<Map<String, JourneySlotCooldown>> notifier;
  final Widget Function(bool cooling) builder;
  final Widget Function()? foregroundBuilder;

  /// 槽体本身是否随冷却改变外观；维度槽边框恒定，只需缓存一份静态体。
  final bool hasCoolingVisual;

  @override
  State<_CooldownSlot> createState() => _CooldownSlotState();
}

class _CooldownSlotState extends State<_CooldownSlot> {
  JourneySlotCooldown? _cd;
  Widget? _coolingSlot;
  Widget? _readySlot;
  Widget? _foregroundSlot;

  @override
  void initState() {
    super.initState();
    _cd = widget.notifier.value[widget.code];
    widget.notifier.addListener(_onCooldownChanged);
  }

  @override
  void didUpdateWidget(covariant _CooldownSlot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.notifier != widget.notifier) {
      oldWidget.notifier.removeListener(_onCooldownChanged);
      widget.notifier.addListener(_onCooldownChanged);
    }
    // 槽位结构变化后旧缓存可能对应别的法宝，按新槽重建静态体与前景层
    _coolingSlot = null;
    _readySlot = null;
    _foregroundSlot = null;
    final next = widget.notifier.value[widget.code];
    if (!identical(next, _cd)) setState(() => _cd = next);
  }

  void _onCooldownChanged() {
    // 快照由引擎按 0.05s 量化并复用未变化项，identical 即可过滤无关槽
    final next = widget.notifier.value[widget.code];
    if (identical(next, _cd)) return;
    setState(() => _cd = next);
  }

  Widget _staticSlot(bool cooling) {
    if (!widget.hasCoolingVisual) return _readySlot ??= widget.builder(false);
    if (cooling) return _coolingSlot ??= widget.builder(true);
    return _readySlot ??= widget.builder(false);
  }

  @override
  void dispose() {
    widget.notifier.removeListener(_onCooldownChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cd = _cd;
    return Stack(
      alignment: Alignment.center,
      children: <Widget>[
        _staticSlot(cd != null),
        if (cd != null) _buildCooldownOverlay(cd),
        if (widget.foregroundBuilder != null)
          Positioned.fill(
            child: _foregroundSlot ??= widget.foregroundBuilder!(),
          ),
      ],
    );
  }
}

/// 时钟冷却扇形蒙层：缺口自 12 点（−90°）起顺时针扩展 (1-progress)×360°，
/// 剩余 progress×360° 为蒙层压暗槽图标；半径取槽对角线确保覆盖到四角，外层 ClipRRect 裁圆角。
class _CooldownPainter extends CustomPainter {
  const _CooldownPainter(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final center = size.center(Offset.zero);
    final radius = size.width * math.sqrt2;
    // 缺口随倒计时从 12 点顺时针扩大，蒙层始终终止于 12 点。
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2 + (1 - progress) * math.pi * 2,
      progress * math.pi * 2,
      true,
      Paint()..color = JourneyTheme.cooldownMask,
    );
  }

  @override
  bool shouldRepaint(covariant _CooldownPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
