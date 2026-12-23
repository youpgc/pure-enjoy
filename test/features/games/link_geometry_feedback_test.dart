import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pure_enjoy/features/games/games/link/link_config.dart';
import 'package:pure_enjoy/features/games/games/link/link_game.dart';
import 'package:pure_enjoy/features/games/games/link/link_models.dart';
import 'package:pure_enjoy/features/games/games/link/link_painter.dart';
import 'package:pure_enjoy/features/games/games/link/link_state.dart';
import 'package:pure_enjoy/features/games/games/link/link_tile_art.dart';
import 'package:pure_enjoy/features/games/models/game_level_model.dart';
import 'package:pure_enjoy/features/games/shared/game_shell.dart';

LinkBoardData tenByTwelve() => List<List<LinkTile?>>.generate(
      10,
      (int r) => List<LinkTile?>.generate(
            12,
            (int c) => LinkTile((r * 12 + c) % 12),
          ),
    );

GameLevelModel levelTenByTwelve() => const GameLevelModel(
      id: '',
      gameId: 'test-game',
      levelNo: 1,
      name: '10x12',
      config: <String, dynamic>{
        'rows': 10,
        'cols': 12,
        'types': 12,
        'max_hints': 0,
        'max_shuffles': 0,
      },
    );

Finder boardFinder() => find.byWidgetPredicate(
      (Widget widget) =>
          widget is GestureDetector &&
          widget.onTapDown != null &&
          widget.child is CustomPaint,
    );

int _pumpSequence = 0;

Future<void> pumpTenByTwelve(
  WidgetTester tester,
  Size surfaceSize, {
  EdgeInsets padding = const EdgeInsets.fromLTRB(14, 20, 32, 40),
}) async {
  await tester.binding.setSurfaceSize(surfaceSize);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Column(
          children: <Widget>[
            Expanded(
              child: Padding(
                padding: padding,
                child: LinkGame(
                  key: ValueKey<int>(_pumpSequence++),
                  onFinished: (_) {},
                  level: levelTenByTwelve(),
                  initialBoard: tenByTwelve(),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  group('60 对排布自适应与正方形牌卡', () {
    for (final Size surface in <Size>[
      const Size(344, 549),
      const Size(374, 593),
      const Size(396, 664),
    ]) {
      test('竖屏 ${surface.width}×${surface.height} 选 15行×8列且牌卡近正方形',
          () {
        final List<int> shape = linkBoardShape(surface, 15, 8);
        expect(shape, <int>[15, 8]);
        final LinkCellGeometry geometry =
            linkGeometry(surface, shape[0], shape[1]);
        final double widthRatio =
            geometry.cellWidth * shape[1] / surface.width;
        final double heightRatio =
            geometry.cellHeight * shape[0] / surface.height;
        expect(widthRatio, greaterThanOrEqualTo(0.90));
        expect(heightRatio, greaterThanOrEqualTo(0.90));
        expect(geometry.origin.dx, greaterThan(0));
        expect(geometry.origin.dy, greaterThan(0));
        expect(
          geometry.cellHeight / geometry.cellWidth,
          inInclusiveRange(0.85, kLinkMaxTileAspect),
        );
        final LinkCellGeometry baseline = linkGeometry(surface, 10, 12);
        expect(
          geometry.cellWidth * geometry.cellHeight,
          greaterThan(baseline.cellWidth * baseline.cellHeight * 1.4),
        );
      });
    }

    for (final Size surface in <Size>[
      const Size(312, 317),
      const Size(760, 773),
    ]) {
      test('近方屏 ${surface.width}×${surface.height} 选 12行×10列且牌卡近正方形',
          () {
        final List<int> shape = linkBoardShape(surface, 15, 8);
        expect(shape, <int>[12, 10]);
        final LinkCellGeometry geometry =
            linkGeometry(surface, shape[0], shape[1]);
        expect(
          geometry.cellHeight / geometry.cellWidth,
          inInclusiveRange(0.85, kLinkMaxTileAspect),
        );
        expect(geometry.cellWidth * shape[1] / surface.width,
            greaterThanOrEqualTo(0.90));
        expect(geometry.cellHeight * shape[0] / surface.height,
            greaterThanOrEqualTo(0.90));
      });
    }

    test('横屏 784×200 选 10行×12列且牌卡近正方形', () {
      const Size surface = Size(784, 200);
      final List<int> shape = linkBoardShape(surface, 15, 8);
      expect(shape, <int>[10, 12]);
      final LinkCellGeometry geometry =
          linkGeometry(surface, shape[0], shape[1]);
      expect(
        geometry.cellHeight / geometry.cellWidth,
        inInclusiveRange(1.0 / kLinkMaxTileAspect, kLinkMaxTileAspect),
      );
      expect(geometry.cellHeight * shape[0] / surface.height,
          greaterThanOrEqualTo(0.90));
    });

    test('非 60 对关卡保持原排布，不触发自适应换形', () {
      expect(linkBoardShape(const Size(344, 549), 4, 6), <int>[4, 6]);
      expect(linkBoardShape(const Size(344, 549), 8, 10), <int>[8, 10]);
    });
  });

  group('连线淡出与底板', () {
    testWidgets('带底板绘制且 fade=0 时不残留连线', (WidgetTester tester) async {
      final LinkTileArtCache art = LinkTileArtCache();
      addTearDown(art.dispose);
      final LinkState matched = LinkState.initial(
        config: parseLinkConfig(<String, dynamic>{
          'rows': 2,
          'cols': 2,
          'types': 2,
        }),
        board: <List<LinkTile?>>[
          <LinkTile?>[const LinkTile(0), const LinkTile(0)],
          <LinkTile?>[const LinkTile(1), const LinkTile(1)],
        ],
      )
          .reduce(const LinkSelect(LinkPoint(0, 0)))
          .reduce(const LinkSelect(LinkPoint(0, 1)));
      expect(matched.lastPath, isNotNull);

      const Size size = Size(200, 200);
      final LinkCellGeometry geometry = linkGeometry(size, 2, 2);
      LinkBoardPainter painterOf(double fade) => LinkBoardPainter(
            state: matched,
            geometry: geometry,
            tileArt: art,
            boardBackground: const Color(0xFFECEFF1),
            boardBorder: const Color(0xFF90A4AE),
            pathFade: fade,
          );
      Future<int> bluePixels(double fade) async {
        final ui.PictureRecorder recorder = ui.PictureRecorder();
        painterOf(fade).paint(Canvas(recorder), size);
        final ui.Image image =
            recorder.endRecording().toImageSync(200, 200);
        final ByteData data =
            (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
        int count = 0;
        for (int i = 0; i < data.lengthInBytes; i += 4) {
          if (data.getUint8(i) == 0x15 &&
              data.getUint8(i + 1) == 0x65 &&
              data.getUint8(i + 2) == 0xC0 &&
              data.getUint8(i + 3) == 0xFF) {
            count++;
          }
        }
        image.dispose();
        return count;
      }

      expect(await tester.runAsync(() => bluePixels(0)), 0);
      expect(await tester.runAsync(() => bluePixels(1)), greaterThan(0));
      expect(painterOf(0).shouldRepaint(painterOf(1)), isTrue);
      expect(
        painterOf(1).shouldRepaint(
          LinkBoardPainter(
            state: matched,
            geometry: geometry,
            tileArt: art,
            boardBackground: const Color(0xFFFFFFFF),
            boardBorder: const Color(0xFF90A4AE),
          ),
        ),
        isTrue,
      );
    });
  });

  group('真实手势与外壳留白', () {
    testWidgets('非对称 padding 与宽高切换后 tapAt 仍命中对应格',
        (WidgetTester tester) async {
      await pumpTenByTwelve(tester, const Size(430, 932));
      final GameShell shell = tester.widget<GameShell>(find.byType(GameShell));
      expect(shell.contentPadding, const EdgeInsets.symmetric(horizontal: 4));

      LinkPoint? selected() => ((tester.widget<GestureDetector>(boardFinder())
              .child! as CustomPaint)
          .painter! as LinkBoardPainter)
          .state
          .selected;

      Future<void> tap(int row, int col) async {
        final Rect rect = tester.getRect(boardFinder());
        final LinkCellGeometry geometry = linkGeometry(rect.size, 10, 12);
        final Offset center = rect.topLeft +
            geometry.origin +
            Offset(
              (col + 0.5) * geometry.cellWidth,
              (row + 0.5) * geometry.cellHeight,
            );
        await tester.tapAt(center);
        await tester.pump();
      }

      await tap(9, 11);
      expect(selected(), const LinkPoint(9, 11));

      await tester.binding.setSurfaceSize(const Size(932, 430));
      await tester.pump();
      final Size wide = tester.getRect(boardFinder()).size;
      expect(wide.width, greaterThan(wide.height));
      await tap(0, 0);
      expect(selected(), const LinkPoint(0, 0));
    });

    testWidgets('GameShell 默认 contentPadding 仍为水平 8',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: GameShell(
              content: SizedBox.expand(key: Key('shell-content')),
            ),
          ),
        ),
      );
      final GameShell shell = tester.widget<GameShell>(find.byType(GameShell));
      expect(shell.contentPadding, const EdgeInsets.symmetric(horizontal: 8));
      final Rect shellRect = tester.getRect(find.byType(GameShell));
      final Rect contentRect = tester.getRect(find.byKey(const Key('shell-content')));
      expect(contentRect.left - shellRect.left, 8);
      expect(shellRect.right - contentRect.right, 8);
    });
  });

  group('首帧排布自适应', () {
    Future<List<int>> shapeFor(WidgetTester tester, Size surface) async {
      await tester.binding.setSurfaceSize(surface);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LinkGame(
              key: ValueKey<Size>(surface),
              onFinished: (_) {},
              level: const GameLevelModel(
                id: 'test-shape',
                gameId: 'test-game',
                levelNo: 1,
                name: '60对',
                config: <String, dynamic>{
                  'rows': 15,
                  'cols': 8,
                  'types': 12,
                  'max_hints': 0,
                  'max_shuffles': 0,
                },
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      return tester.state<LinkGameState>(find.byType(LinkGame)).boardShape;
    }

    testWidgets('按容器宽高比在开局首帧选定最接近正方形的排布',
        (WidgetTester tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      expect(await shapeFor(tester, const Size(390, 844)), <int>[15, 8]);
      expect(await shapeFor(tester, const Size(768, 1024)), <int>[12, 10]);
      expect(await shapeFor(tester, const Size(800, 360)), <int>[10, 12]);
    });
  });
}
