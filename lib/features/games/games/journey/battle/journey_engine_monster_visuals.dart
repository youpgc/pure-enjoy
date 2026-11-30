part of 'journey_flame_game.dart';

/// 怪物绘制与冲撞视觉过渡：从实体主文件拆出，不写回战斗状态。
extension JourneyMonsterVisualExt on JourneyMonsterComponent {
  /// 冲撞相位切换的视觉过渡：蓄力预警圈淡出、突进残影淡入淡出。
  /// 仅推进展示计时，不参与状态机判定，暂停时随引擎冻结。
  void tickChargeVisual(double dt) {
    if (!model.isBoss) return;
    if (_chargePhase == 1) {
      _warningFade = 1;
      _dashFade = 0;
      _warningPhase = 0.5 + 0.5 * math.sin(_chargeTimer * 26);
    } else {
      if (_warningFade > 0) {
        _warningFade = math.max(0, _warningFade - dt / 0.18);
      }
      if (_chargePhase == 2) {
        _dashFade = math.min(1, _dashFade + dt / 0.12);
      } else if (_dashFade > 0) {
        _dashFade = math.max(0, _dashFade - dt / 0.18);
      }
    }
  }

  /// 本体绘制：精灵优先（monster_<code>.svg，64 视箱），失败回落几何占位；
  /// 妖王渲染倍数高于普通怪，体型压制感明显。局部坐标绘制，禁止叠加 position。
  void drawMonsterBody(Canvas canvas) {
    final isBoss = model.isBoss;
    final pic = JourneySprites.get(JourneySprites.monster(model.code));
    if (pic != null) {
      final size = radius * (isBoss ? 3.6 : 3.0);
      JourneySprites.draw(
        canvas,
        pic,
        dstRect: Rect.fromCenter(
          center: Offset(0, radius * 0.35),
          width: size,
          height: size,
        ),
        srcWidth: 64,
        srcHeight: 64,
      );
    } else {
      final isElite = model.isElite;
      final body = isBoss
          ? const Color(0xFF8E2F3C)
          : isElite
              ? const Color(0xFFA85C3A)
              : const Color(0xFF8A4A4A);
      canvas.drawCircle(Offset.zero, radius, Paint()..color = body);
      canvas.drawCircle(
        Offset.zero,
        radius,
        Paint()
          ..color = isBoss
              ? const Color(0xFFE8C470)
              : const Color(0xFFFFFFFF).withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = isBoss ? 2.4 : 1.2,
      );
    }
  }
}
