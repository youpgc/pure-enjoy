/// 棋盘绘制：单个 CustomPainter 按共享几何绘制花色图案、状态叠加与连线。
library;

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:vector_graphics/vector_graphics.dart';

import 'link_game.dart' show LinkCellGeometry;
import 'link_models.dart';
import 'link_state.dart';
import 'link_tile_art.dart';

class LinkBoardPainter extends CustomPainter {
  final LinkState state;
  final LinkCellGeometry geometry;
  final LinkTileArtCache tileArt;
  final Color boardBackground;
  final Color boardBorder;
  final double pathFade;

  const LinkBoardPainter({
    required this.state,
    required this.geometry,
    required this.tileArt,
    required this.boardBackground,
    required this.boardBorder,
    this.pathFade = 1.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final RRect board = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(12),
    );
    canvas.drawRRect(board, Paint()..color = boardBackground);
    canvas.drawRRect(
      board,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.5
        ..color = boardBorder,
    );
    final Paint fill = Paint()..style = PaintingStyle.fill;
    final Paint stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    for (int r = 0; r < state.board.length; r++) {
      for (int c = 0; c < state.board.first.length; c++) {
        final LinkTile? tile = state.board[r][c];
        final Rect rect = Rect.fromLTWH(
          geometry.origin.dx + c * geometry.cellWidth,
          geometry.origin.dy + r * geometry.cellHeight,
          geometry.cellWidth,
          geometry.cellHeight,
        );
        final double artBase = min(rect.width, rect.height);
        final RRect rounded = RRect.fromRectAndRadius(
          rect.deflate(1.0),
          const Radius.circular(3.5),
        );
        if (tile == null) {
          fill.color = const Color(0x142196F3);
          canvas.drawRRect(rounded, fill);
          continue;
        }
        fill.color = const Color(0xFFF5EFE6);
        canvas.drawRRect(rounded, fill);
        final PictureInfo? picture = tile.fog ? null : tileArt.pictureOf(tile.type);
        if (picture != null) {
          // 牌卡可双向拉伸，图案按 1:1 居中绘制，避免拉扁或拉长。
          final double artSide = min(rect.width * 0.98, rect.height * 0.95);
          canvas.save();
          canvas.translate(
            rect.center.dx - artSide / 2,
            rect.center.dy - artSide / 2,
          );
          canvas.scale(
            artSide / picture.size.width,
            artSide / picture.size.height,
          );
          canvas.drawPicture(picture.picture);
          canvas.restore();
        } else if (!tile.fog) {
          // 图案未就绪或加载失败时绘制中性牌背，与迷雾问号区分。
          final RRect back = RRect.fromRectAndRadius(
            rect.deflate(artBase * 0.28),
            const Radius.circular(4),
          );
          stroke.color = const Color(0xFFD7CCC8);
          stroke.strokeWidth = 1.5;
          canvas.drawRRect(back, stroke);
          fill.color = const Color(0xFFBCAAA4);
          canvas.drawCircle(rect.center, artBase * 0.08, fill);
        }
        final bool selected = state.selected == LinkPoint(r, c);
        final bool hinted = state.hintPair?.any(
              (LinkPoint p) => p.row == r && p.col == c,
            ) ??
            false;
        if (selected || hinted) {
          stroke.color = selected
              ? const Color(0xFFFFFFFF)
              : const Color(0xFFFFD54F);
          stroke.strokeWidth = selected ? 3.5 : 4;
          canvas.drawRRect(rounded, stroke);
        }
        if (tile.fog) {
          _drawCenteredLabel(canvas, rect.center, '?');
        }
        if (tile.locked) {
          final Rect mark = Rect.fromLTWH(
            rect.left + 3,
            rect.top + 3,
            artBase * 0.22,
            artBase * 0.22,
          );
          fill.color = const Color(0xFF212121);
          canvas.drawRect(mark, fill);
        }
      }
    }
    final List<LinkPoint>? route = state.lastPath;
    if (route != null && route.length > 1 && pathFade > 0) {
      final Paint pathPaint = Paint()
        ..color = const Color(0xFF1565C0).withValues(alpha: pathFade)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round;
      final int rows = state.board.length;
      final int cols = state.board.first.length;
      // 外圈坐标在判定上是一整格，绘制时投影到细边中线，避免连线越出画布。
      double pointX(int col) {
        if (col < 0) return geometry.origin.dx * 0.5;
        if (col >= cols) return size.width - geometry.origin.dx * 0.5;
        return geometry.origin.dx + (col + 0.5) * geometry.cellWidth;
      }

      double pointY(int row) {
        if (row < 0) return geometry.origin.dy * 0.5;
        if (row >= rows) return size.height - geometry.origin.dy * 0.5;
        return geometry.origin.dy + (row + 0.5) * geometry.cellHeight;
      }

      final Path path = Path();
      for (int i = 0; i < route.length; i++) {
        final Offset point = Offset(pointX(route[i].col), pointY(route[i].row));
        if (i == 0) {
          path.moveTo(point.dx, point.dy);
        } else {
          path.lineTo(point.dx, point.dy);
        }
      }
      canvas.drawPath(path, pathPaint);
    }
  }

  static void _drawCenteredLabel(Canvas canvas, Offset center, String label) {
    final TextPainter text = TextPainter(
      text: TextSpan(
        text: label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    text.paint(
      canvas,
      center - Offset(text.width / 2, text.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant LinkBoardPainter oldDelegate) =>
      oldDelegate.state != state ||
      oldDelegate.geometry.cellWidth != geometry.cellWidth ||
      oldDelegate.geometry.cellHeight != geometry.cellHeight ||
      oldDelegate.geometry.origin != geometry.origin ||
      oldDelegate.tileArt.revision != tileArt.revision ||
      oldDelegate.pathFade != pathFade ||
      oldDelegate.boardBackground != boardBackground ||
      oldDelegate.boardBorder != boardBorder;
}
