part of 'journey_flame_game.dart';

/// 无尽妖潮降临预约：幻影期间先定下妖王与落点，倒计时归零再落真身，
/// 让预告位置与真身刷新位置严格一致。
class _EndlessBossArrival {
  _EndlessBossArrival({
    required this.model,
    required this.position,
    required this.wave,
    required this.buff,
    required this.tideStart,
    required this.remaining,
  });

  final JourneyMonsterModel model;
  final Vector2 position;
  final int wave;
  final double buff;
  final int? tideStart;
  double remaining;
}

/// 降临幻影预告时长（秒）；0 表示关闭预告、妖王按原方式直接降临。
double bossArrivalPhantomSec(JourneyFlameGame game) => game
    .battleNum('boss', 'arrival_phantom_sec', kJourneyBossArrivalPhantomSec)
    .clamp(0.0, 20.0);

/// 确保落点已有该妖王的幻影；同场只留一只，换妖王时先撤旧影。
void ensureBossArrivalPhantom(
  JourneyFlameGame game,
  JourneyMonsterModel model,
  Vector2 position,
  double duration,
) {
  if (duration <= 0) return;
  final existing = game.bossArrivalPhantom;
  if (existing != null && existing.model.code == model.code) return;
  clearBossArrivalPhantom(game);
  final phantom = JourneyBossArrivalPhantom(
    game: game,
    model: model,
    duration: duration,
  )..position = position.clone();
  game.bossArrivalPhantom = phantom;
  game.world.add(phantom);
}

/// 撤回幻影：真身降临、换妖王或关卡结束前调用，避免虚影残留。
void clearBossArrivalPhantom(JourneyFlameGame game) {
  final phantom = game.bossArrivalPhantom;
  if (phantom == null) return;
  game.bossArrivalPhantom = null;
  phantom.removeFromParent();
}

/// 妖王降临前的半透明虚影：复用该妖王精灵，随倒计时渐浓并伴地面聚拢环，
/// 归零后由降临逻辑在原位替换为真身。纯预告表现，不进怪物列表、空间网格、
/// 碰撞与结算，也不显示血条或状态环。
class JourneyBossArrivalPhantom extends PositionComponent {
  JourneyBossArrivalPhantom({
    required this.game,
    required this.model,
    required this.duration,
  })  : _left = duration,
        _countdown = TextPainter(textDirection: TextDirection.ltr),
        _label = TextPainter(textDirection: TextDirection.ltr) {
    _label.text = const TextSpan(
      text: '妖王将至',
      style: TextStyle(
        color: Color(0xFFF2D898),
        fontSize: 15,
        fontWeight: FontWeight.bold,
        shadows: [
          Shadow(offset: Offset(1, 1), blurRadius: 3, color: Color(0xCC000000)),
        ],
      ),
    );
    _label.layout();
  }

  final JourneyFlameGame game;
  final JourneyMonsterModel model;
  final double duration;

  /// 剩余预告时间（秒），由主循环统一推进，归零后由降临逻辑替换真身。
  double _left;
  double get remaining => _left;

  final TextPainter _countdown;
  final TextPainter _label;
  int _shownSec = -1;

  // 绘制画笔复用：虚影仅 5 秒生命，但渲染帧每帧都画，避免逐帧新建 Paint
  final Paint _ringPaint = Paint()..style = PaintingStyle.stroke;
  final Paint _layerPaint = Paint();
  final Paint _bodyPaint = Paint();
  final Paint _outlinePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2;

  double get _progress =>
      duration <= 0 ? 1 : (1 - _left / duration).clamp(0.0, 1.0);

  double get _radius => JourneyMonsterComponent._baseRadius * model.sizeScale;

  @override
  void update(double dt) {
    if (dt <= 0) return;
    _left -= dt;
  }

  @override
  void onRemove() {
    _countdown.dispose();
    _label.dispose();
    super.onRemove();
  }

  @override
  void render(Canvas canvas) {
    final progress = _progress;
    final radius = _radius;

    // 地面聚拢环：随预告推进由大收小，提示真身即将落在圈心。
    _ringPaint
      ..color = const Color(0xFFE8C470)
          .withValues(alpha: 0.12 + 0.55 * progress)
      ..strokeWidth = 1.2 + 2.4 * progress;
    canvas.save();
    canvas.translate(0, radius * 1.1);
    canvas.scale(1, 0.38);
    canvas.drawCircle(
        Offset.zero, radius * (2.6 - 1.5 * progress), _ringPaint);
    canvas.restore();

    // 妖王虚影：精灵按 alpha 渐浓，轻微呼吸；缺素材时回落几何剪影。
    final size = radius * 3.6;
    final alpha = 0.10 + 0.50 * progress;
    final breath = 1 + 0.05 * math.sin(_left * 5);
    final dst = Rect.fromCenter(
      center: Offset(0, radius * 0.35),
      width: size * breath,
      height: size * breath,
    );
    final pic = JourneySprites.get(JourneySprites.monster(model.code));
    if (pic != null) {
      _layerPaint.colorFilter = ui.ColorFilter.mode(
        const Color(0xFFFFFFFF).withValues(alpha: alpha),
        ui.BlendMode.modulate,
      );
      canvas.saveLayer(dst, _layerPaint);
      JourneySprites.draw(
        canvas,
        pic,
        dstRect: dst,
        srcWidth: 64,
        srcHeight: 64,
      );
      canvas.restore();
    } else {
      _bodyPaint.color =
          const Color(0xFF8E2F3C).withValues(alpha: alpha);
      _outlinePaint.color =
          const Color(0xFFE8C470).withValues(alpha: alpha);
      canvas.drawCircle(Offset.zero, radius * breath, _bodyPaint);
      canvas.drawCircle(Offset.zero, radius * breath, _outlinePaint);
    }

    // 读秒只在秒数变化时重排，渲染帧只做贴图绘制。
    final sec = _left.ceil().clamp(0, 60);
    if (sec != _shownSec) {
      _shownSec = sec;
      _countdown.text = TextSpan(
        text: '$sec',
        style: const TextStyle(
          color: Color(0xFFFFF3D0),
          fontSize: 22,
          fontWeight: FontWeight.bold,
          shadows: [
            Shadow(offset: Offset(1, 1), blurRadius: 4, color: Color(0xCC000000)),
          ],
        ),
      );
      _countdown.layout();
    }
    _label.paint(canvas, Offset(-_label.width / 2, -radius * 3.1));
    _countdown.paint(
      canvas,
      Offset(-_countdown.width / 2, -radius * 3.1 + 20),
    );
  }
}
