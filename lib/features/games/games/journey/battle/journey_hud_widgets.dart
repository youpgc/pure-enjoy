import 'dart:async';

import 'package:flutter/material.dart';

import '../widgets/journey_theme.dart';
import 'journey_battle_controller.dart';
import 'journey_hp_bar_fx.dart';
import 'journey_hud_slots.dart';

/// 妖王大血条组：槽栏/角标条下方居中，自上而下叠加当前交战妖王，
/// 一妖一条、最多三条。血条满宽，顺序由引擎维护稳定序，
/// 横幅以妖王实体为 ValueKey，顺位变化时受击/回血动画不串台。
class JourneyBossHpBar extends StatelessWidget {
  const JourneyBossHpBar({super.key, required this.controller});

  /// 相邻血条上下间距。
  static const double gap = 4;

  /// 血条左右各留边距，条宽 = 屏宽 − 2×本值（满宽观感）。
  static const double sideInset = 12;

  final JourneyBattleController controller;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<JourneyBossHudBar>>(
      valueListenable: controller.hud.bossBars,
      builder: (context, bars, _) {
        if (bars.isEmpty) return const SizedBox.shrink();
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (var i = 0; i < bars.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(height: gap),
              JourneyBossHpBarItem(
                key: ValueKey<Object>(bars[i].key),
                bar: bars[i],
              ),
            ],
          ],
        );
      },
    );
  }
}

/// 单条妖王血条：金框暗底、左侧妖王名 + 红金渐变填充 + 条内右端绝对血量；
/// 条体复用 [JourneyHpBarFx] 的受击/回血双向动画。
class JourneyBossHpBarItem extends StatelessWidget {
  const JourneyBossHpBarItem({super.key, required this.bar});

  final JourneyBossHudBar bar;

  @override
  Widget build(BuildContext context) {
    final ratio = bar.ratio;
    final label = bar.name.isEmpty ? '妖王' : bar.name;
    final hpText = bar.maxHp > 0 ? '${bar.hp}/${bar.maxHp}' : '';
    final screenW = MediaQuery.of(context).size.width;
    final barWidth = screenW - 2 * JourneyBossHpBar.sideInset;
    return Container(
      width: barWidth,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      decoration: BoxDecoration(
        color: JourneyTheme.bgDeep.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: JourneyTheme.gold, width: 1.4),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // 名字按容器可用宽度定上限：超长妖王名才会走 ellipsis，
          // 血条才能拿到剩余全部空间；不设上限时 Row 的非弹性子项
          // 拿到无限宽，长名会挤空血条并溢出横幅。
          final nameMaxWidth = constraints.maxWidth.isFinite
              ? constraints.maxWidth * 0.32
              : double.infinity;
          return Row(
            children: <Widget>[
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: nameMaxWidth),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: JourneyTheme.faint.copyWith(
                    color: JourneyTheme.goldSoft,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 14,
                  child: Stack(
                    children: <Widget>[
                      Positioned.fill(
                        child: JourneyHpBarFx(
                          value: ratio,
                          height: 14,
                          radius: 999,
                          foregroundGradient: const LinearGradient(
                            colors: <Color>[
                              Color(0xFFB93A4A),
                              Color(0xFFE8C470),
                            ],
                          ),
                          lagColor: const Color(0xFFFFD08A),
                        ),
                      ),
                      if (hpText.isNotEmpty)
                        Align(
                          alignment: Alignment.centerRight,
                          child: Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: Text(
                              hpText,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                shadows: <Shadow>[
                                  Shadow(color: Colors.black, blurRadius: 3),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// 小地图点阵窗（节点11）：右上角；半透明暗底金环；CustomPaint 直读
/// notifier 画怪点/妖王/玩家朝向箭头，无 setState。点击整窗打开大地图。
class JourneyMinimapWindow extends StatelessWidget {
  const JourneyMinimapWindow({
    super.key,
    required this.controller,
    this.onTap,
  });

  /// 点阵窗边长上限（宽屏保持的原尺寸）。
  static const double maxSize = 178;

  /// 点阵窗边长下限：再窄怪点难以分辨。
  static const double minSize = 120;

  /// HUD 横向几何：信息列左间距、小地图右缘距屏边、槽栏与小地图最小间隙。
  /// 与覆盖层共用同一真相源，避免窄屏收缩计算与布局定位漂移。
  static const double leftInset = 10;
  static const double rightInset = 12;
  static const double slotClearance = 8;

  /// 随屏宽自适应边长：保证小地图左缘始终在 6×3 槽栏右缘之外并留出间隙，
  /// 避免窄屏上固定 178 的小地图压住 204 宽的槽栏；宽屏封顶、窄屏保底。
  static double sizeFor(double screenW) => (screenW -
          leftInset -
          JourneyHudSlotBar.barWidth -
          slotClearance -
          rightInset)
      .clamp(minSize, maxSize)
      .toDouble();

  final JourneyBattleController controller;

  /// 点击小地图打开西行舆图（大地图查看弹窗）。
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final edge = sizeFor(MediaQuery.of(context).size.width);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: ValueListenableBuilder<JourneyMinimapData?>(
        valueListenable: controller.hud.minimap,
        builder: (context, data, _) => SizedBox(
          width: edge,
          height: edge,
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(painter: _MinimapPainter(data)),
              ),
              Center(
                // 玩家标记：恒向上白箭头（input.vector 为普通字段非 notifier，
                // 逐帧读取需轮询，口径取规格允许的恒向上）
                child: Icon(
                  Icons.navigation,
                  size: 18,
                  color: Colors.white.withValues(alpha: 0.92),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 点阵画笔：暗底金环；红点=怪（offset/span×半径，钳在环内），
/// 红大点白描边=妖王（超范围时贴环缘示方向）。
class _MinimapPainter extends CustomPainter {
  const _MinimapPainter(this.data);

  final JourneyMinimapData? data;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final bg = Paint()
      ..color = const Color(0x9916121F)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, r, bg);
    final ring = Paint()
      ..color = JourneyTheme.gold.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    canvas.drawCircle(center, r, ring);

    final d = data;
    if (d == null) return;
    final span = d.span <= 0 ? 1000.0 : d.span;
    final k = (r - 5) / span;

    final monsterPaint = Paint()..color = const Color(0xFFD4593F);
    for (final off in d.monsterOffsets) {
      final p = _clampInside(center, center + Offset(off.x, off.y) * k, r - 4);
      canvas.drawCircle(p, 2.5, monsterPaint);
    }

    // 妖王大红点（全部存活妖王，含妖王潮多妖王）：双环样式突出位置
    final bossPaint = Paint()..color = const Color(0xFF8E2F3C);
    final bossRing = Paint()
      ..color = Colors.white.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    for (final bp in d.bossPositions) {
      final p = _clampInside(center, center + Offset(bp.x, bp.y) * k, r - 6);
      canvas.drawCircle(p, 5, bossPaint);
      canvas.drawCircle(p, 5, bossRing);
    }
  }

  /// 点钳在圆内（方向不变，长度贴缘）。
  Offset _clampInside(Offset center, Offset p, double maxR) {
    final v = p - center;
    final len = v.distance;
    if (len <= maxR) return p;
    return center + v / len * maxR;
  }

  @override
  bool shouldRepaint(covariant _MinimapPainter old) => old.data != data;
}

/// 对局降临通知轨：开场难名/妖王降临/伏诛/里程碑逐条排队播报，
/// 挂在妖王血条下方，同屏只显示一条紧凑通知，避免大卡堆叠遮挡战斗区；
/// 每条展示 [showDuration]（末段 [fadeDuration] 淡出）后移除，
/// 超出 [maxEntries] 条淘汰最旧，条身份用递增序号。
class JourneyBattleBanner extends StatefulWidget {
  const JourneyBattleBanner({super.key, required this.controller});

  /// 通知轨与上方妖王血条的间距。
  static const double topGap = 4;

  /// 排队上限，超出淘汰最旧条。
  static const int maxEntries = 4;

  /// 单条横幅总展示时长。
  static const Duration showDuration = Duration(milliseconds: 2400);

  /// 到期淡出时长，计入 [showDuration]。
  static const Duration fadeDuration = Duration(milliseconds: 240);

  final JourneyBattleController controller;

  @override
  State<JourneyBattleBanner> createState() => _JourneyBattleBannerState();
}

/// 一条横幅：序号作稳定身份；到期先标记淡出、淡完才移除，
/// 到期计时器与淡出计时器各自只作用于本条。
class _BannerEntry {
  _BannerEntry(this.id, this.text);

  final int id;
  final String text;
  bool fading = true; // 新条目首帧透明，帧尾翻起触发淡入；到期另置 expiring 淡出
  bool expiring = false;
  Timer? timer;
  Timer? fadeTimer;
}

class _JourneyBattleBannerState extends State<JourneyBattleBanner> {
  final List<_BannerEntry> _entries = <_BannerEntry>[];
  int _nextId = 0;
  bool _rebuildScheduled = false;

  @override
  void initState() {
    super.initState();
    widget.controller.hud.banner.addListener(_onBanner);
    widget.controller.hud.milestoneText.addListener(_onMilestone);
    // 挂载前已写入的开场横幅补播一次，并清回槽位供后续同文事件触发
    _consumeBanner();
  }

  void _onBanner() => _consumeBanner();

  /// 读横幅槽位入列并清回 null——槽位留空，下次写入相同文本才会再触发通知
  void _consumeBanner() {
    final text = widget.controller.hud.banner.value;
    if (text == null || text.isEmpty) return;
    _add(text);
    // 清槽调度到帧尾——引擎可能在构建期写入（防 markNeedsBuild during build）
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.controller.hud.banner.value = null;
    });
  }

  void _onMilestone() {
    final text = widget.controller.hud.milestoneText.value;
    if (text == null || text.isEmpty) return;
    _add(text);
    // 里程碑只播一次：清回 null 调度到帧尾——引擎可能在构建期写入
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.controller.hud.milestoneText.value = null;
    });
  }

  void _add(String text) {
    while (_entries.length >= JourneyBattleBanner.maxEntries) {
      _drop(_entries.first);
    }
    _entries.add(_BannerEntry(_nextId++, text));
    _ensureFrontRunning();
    _scheduleRebuild();
  }

  /// 仅有队首启动展示计时，队列其余条目等待；一条播完移除后接力下一条，
  /// 保证同屏单条、按序播报，等待中的条目不会提前过期。
  void _ensureFrontRunning() {
    if (_entries.isEmpty) return;
    final front = _entries.first;
    if (front.timer != null || front.expiring) return;
    front.timer = Timer(
      JourneyBattleBanner.showDuration - JourneyBattleBanner.fadeDuration,
      () {
        front.expiring = true;
        _scheduleRebuild();
        front.fadeTimer = Timer(JourneyBattleBanner.fadeDuration, () {
          _drop(front);
          _ensureFrontRunning();
          _scheduleRebuild();
        });
      },
    );
  }

  void _drop(_BannerEntry entry) {
    entry.timer?.cancel();
    entry.fadeTimer?.cancel();
    _entries.removeWhere((item) => item.id == entry.id);
  }

  /// 帧尾统一重建——引擎在 tick / build 期均可能写入 notifier；
  /// 顺带翻起新入列条目的淡入标记（首帧透明、下一帧起渐变到不透明）
  void _scheduleRebuild() {
    if (_rebuildScheduled) return;
    _rebuildScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _rebuildScheduled = false;
      if (!mounted) return;
      setState(() {
        for (final entry in _entries) {
          if (!entry.expiring) entry.fading = false;
        }
      });
    });
  }

  @override
  void dispose() {
    for (final entry in _entries) {
      entry.timer?.cancel();
      entry.fadeTimer?.cancel();
    }
    widget.controller.hud.banner.removeListener(_onBanner);
    widget.controller.hud.milestoneText.removeListener(_onMilestone);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 同屏只显示最新一条紧凑通知，其余在队列等待依次播报，避免大卡堆叠。
    // IgnorePointer 让手势穿透到摇杆；空态零高不占位。
    final current = _entries.isEmpty ? null : _entries.first;
    return IgnorePointer(
      child: current == null
          ? const SizedBox.shrink()
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                const SizedBox(height: JourneyBattleBanner.topGap),
                AnimatedOpacity(
                  key: ValueKey<int>(current.id),
                  opacity: current.fading || current.expiring ? 0 : 1,
                  duration: JourneyBattleBanner.fadeDuration,
                  child: _CompactNotice(text: current.text),
                ),
              ],
            ),
    );
  }
}

/// 单行紧凑通知条：与血条同宽、金边暗底，替代原大卡横幅。
class _CompactNotice extends StatelessWidget {
  const _CompactNotice({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final screenW = MediaQuery.of(context).size.width;
    return Container(
      width: screenW - 2 * JourneyBossHpBar.sideInset,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: JourneyTheme.bgDeep.withValues(alpha: 0.86),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: JourneyTheme.gold.withValues(alpha: 0.9),
          width: 1,
        ),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: JourneyTheme.gold,
          decoration: TextDecoration.none,
        ),
      ),
    );
  }
}
