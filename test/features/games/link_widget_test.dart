import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pure_enjoy/features/games/game_play_helpers.dart';
import 'package:pure_enjoy/features/games/games/link/link_config.dart';
import 'package:pure_enjoy/features/games/games/link/link_game.dart';
import 'package:pure_enjoy/features/games/games/link/link_models.dart';
import 'package:pure_enjoy/features/games/games/link/link_painter.dart';
import 'package:pure_enjoy/features/games/games/link/link_state.dart';
import 'package:pure_enjoy/features/games/games/link/link_theme.dart';
import 'package:pure_enjoy/features/games/games/link/link_tile_art.dart';
import 'package:pure_enjoy/features/games/models/game_level_model.dart';
import 'package:pure_enjoy/features/games/shared/game_shell.dart';

GameLevelModel linkLevel([
  Map<String, dynamic> extra = const <String, dynamic>{},
]) =>
    GameLevelModel(
      id: '',
      gameId: 'test-game',
      levelNo: 1,
      name: '测试关',
      config: <String, dynamic>{
        'rows': 2,
        'cols': 2,
        'types': 2,
        'max_hints': 0,
        'max_shuffles': 0,
        ...extra,
      },
    );

LinkBoardData twoByTwo() => <List<LinkTile?>>[
      <LinkTile?>[const LinkTile(0), const LinkTile(0)],
      <LinkTile?>[const LinkTile(1), const LinkTile(1)],
    ];

Finder boardFinder() => find.byWidgetPredicate(
      (Widget widget) =>
          widget is GestureDetector &&
          widget.onTapDown != null &&
          widget.child is CustomPaint,
    );

int _pumpSequence = 0;

Future<void> pumpLinkGame(
  WidgetTester tester, {
  Size surfaceSize = const Size(480, 900),
  EdgeInsets padding = const EdgeInsets.fromLTRB(12, 20, 30, 40),
  Map<String, dynamic> config = const <String, dynamic>{},
  LinkBoardData? board,
  List<GamePlayOutcome>? outcomes,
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
                  onFinished: (GamePlayOutcome outcome) => outcomes?.add(outcome),
                  level: linkLevel(config),
                  initialBoard: board ?? twoByTwo(),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 200));
}

Offset cellCenter(WidgetTester tester, int row, int col, {int rows = 2, int cols = 2}) {
  final Rect rect = tester.getRect(boardFinder());
  final LinkCellGeometry geometry = linkGeometry(rect.size, rows, cols);
  final Offset center = rect.topLeft +
      geometry.origin +
      Offset((col + 0.5) * geometry.cellWidth, (row + 0.5) * geometry.cellHeight);
  expect(
    linkCellAt(center - rect.topLeft, geometry, rows, cols),
    LinkPoint(row, col),
  );
  return center;
}

void main() {
  group('棋盘几何与点击坐标', () {
    for (final Size surface in <Size>[
      const Size(480, 900),
      const Size(900, 480),
      const Size(360, 780),
      const Size(780, 360),
    ]) {
      testWidgets('${surface.width}x${surface.height} 下点击绘制格中心精确命中',
          (WidgetTester tester) async {
        final List<GamePlayOutcome> outcomes = <GamePlayOutcome>[];
        await pumpLinkGame(
          tester,
          surfaceSize: surface,
          padding: const EdgeInsets.fromLTRB(14, 18, 26, 34),
          outcomes: outcomes,
        );
        expect(find.text('剩余对数'), findsOneWidget);
        expect(find.text('2'), findsOneWidget);

        await tester.tapAt(cellCenter(tester, 0, 0));
        await tester.pump();
        await tester.tapAt(cellCenter(tester, 0, 1));
        await tester.pump();
        expect(find.text('100'), findsOneWidget);
        expect(find.text('1'), findsNWidgets(2));

        await tester.tapAt(cellCenter(tester, 1, 0));
        await tester.pump();
        await tester.tapAt(cellCenter(tester, 1, 1));
        await tester.pump();
        expect(outcomes.length, 1);
        expect(outcomes.first.cleared, isTrue);
      });
    }

    testWidgets('容器尺寸在宽限/高限间切换后仍与绘制几何一致',
        (WidgetTester tester) async {
      final List<GamePlayOutcome> outcomes = <GamePlayOutcome>[];
      await pumpLinkGame(
        tester,
        surfaceSize: const Size(480, 900),
        padding: const EdgeInsets.fromLTRB(8, 12, 24, 20),
        outcomes: outcomes,
      );
      final Size narrow = tester.getRect(boardFinder()).size;
      expect(narrow.width, lessThan(narrow.height));

      await tester.tapAt(cellCenter(tester, 0, 0));
      await tester.pump();
      await tester.tapAt(cellCenter(tester, 0, 1));
      await tester.pump();
      expect(find.text('100'), findsOneWidget);

      await tester.binding.setSurfaceSize(const Size(900, 480));
      await tester.pump();
      final Size wide = tester.getRect(boardFinder()).size;
      expect(wide.width, greaterThan(wide.height));

      await tester.tapAt(cellCenter(tester, 1, 0));
      await tester.pump();
      await tester.tapAt(cellCenter(tester, 1, 1));
      await tester.pump();
      expect(outcomes.length, 1);
      expect(outcomes.first.cleared, isTrue);
    });

    test('反算仅依赖绘制所用几何，不会因容器大小重新推导出偏移', () {
      const Size size = Size(400, 600);
      final LinkCellGeometry geometry = linkGeometry(size, 4, 6);
      final Offset painted = geometry.origin +
          Offset(3.5 * geometry.cellWidth, 2.5 * geometry.cellHeight);
      expect(linkCellAt(painted, geometry, 4, 6), const LinkPoint(2, 3));
      expect(
        linkCellAt(
          geometry.origin +
              Offset(0.5 * geometry.cellWidth, 0.5 * geometry.cellHeight),
          geometry,
          4,
          6,
        ),
        const LinkPoint(0, 0),
      );
      expect(linkCellAt(const Offset(1, 1), geometry, 4, 6), isNull);
    });

    test('9:16 竖屏牌卡近正方形且外圈保留绕行空间', () {
      const Size surface = Size(344, 372);
      for (final List<int> shape in <List<int>>[
        <int>[4, 6],
        <int>[8, 10],
        <int>[10, 12],
      ]) {
        final LinkCellGeometry geometry =
            linkGeometry(surface, shape[0], shape[1]);
        final double boardWidth = geometry.cellWidth * shape[1];
        final double boardHeight = geometry.cellHeight * shape[0];
        expect(
          geometry.origin.dx,
          closeTo(kLinkOuterVisualCells * geometry.cellWidth, 0.001),
        );
        expect(geometry.origin.dy,
            greaterThanOrEqualTo(kLinkOuterVisualCells * geometry.cellHeight - 0.001));
        expect(
          boardWidth / surface.width,
          greaterThan(0.9),
          reason: '${shape[0]}×${shape[1]} 横向填充不足',
        );
        expect(
          geometry.cellHeight / geometry.cellWidth,
          lessThanOrEqualTo(kLinkMaxTileAspect + 0.001),
        );
        expect(
          geometry.cellHeight / geometry.cellWidth,
          greaterThanOrEqualTo(1.0 / kLinkMaxTileAspect - 0.001),
        );
        expect(
          boardHeight / surface.height,
          greaterThan(0.65),
          reason: '${shape[0]}×${shape[1]} 纵向填充不足',
        );
        expect(
          linkCellAt(
            geometry.origin +
                Offset(
                  (shape[1] - 0.5) * geometry.cellWidth,
                  (shape[0] - 0.5) * geometry.cellHeight,
                ),
            geometry,
            shape[0],
            shape[1],
          ),
          LinkPoint(shape[0] - 1, shape[1] - 1),
        );
      }
    });
  });

  group('倒计时与模式边界', () {
    test('配置解析接受字符串数字与别名键并保留经典限时', () {
      final LinkConfig config = parseLinkConfig(<String, dynamic>{
        'rows': 4,
        'cols': 6,
        'types': 6,
        'time_limit': '45',
      }, playKind: 'link');
      expect(config.goal, LinkGoal.clear);
      expect(config.timeLimit, 45);
      expect(config.hasTimeLimit, isTrue);
      expect(config.hasTimeBonus, isTrue);

      final LinkConfig alias = parseLinkConfig(<String, dynamic>{
        'rows': 4,
        'cols': 6,
        'types': 6,
        'timeLimit': 75,
      });
      expect(alias.timeLimit, 75);

      final LinkConfig synthetic = parseLinkConfig(<String, dynamic>{
        'rows': 4,
        'cols': 6,
        'types': 6,
      }, fallbackTimeLimit: 45);
      expect(synthetic.timeLimit, 45);
    });

    test('限步模式零步数不误清零限时限步双失效', () {
      final LinkConfig config = parseLinkConfig(<String, dynamic>{
        'rows': 4,
        'cols': 6,
        'types': 6,
        'time_limit': 60,
      }, playKind: 'link_challenge');
      expect(config.goal, LinkGoal.clear);
      expect(config.timeLimit, 60);
    });

    testWidgets('经典模式 HUD 以 mm:ss 倒计时，归零判负并只结算一次',
        (WidgetTester tester) async {
      final List<GamePlayOutcome> outcomes = <GamePlayOutcome>[];
      await pumpLinkGame(
        tester,
        config: const <String, dynamic>{'time_limit': 3},
        outcomes: outcomes,
      );
      expect(find.text('剩余时间'), findsOneWidget);
      expect(find.text('00:03'), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      expect(find.text('00:02'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('00:01'), findsOneWidget);
      expect(outcomes, isEmpty);

      await tester.pump(const Duration(seconds: 1));
      expect(outcomes.length, 1);
      expect(outcomes.first.cleared, isFalse);
      expect(outcomes.first.reason, '时间已到');
      await tester.pump(const Duration(seconds: 3));
      expect(outcomes.length, 1);
    });

    testWidgets('暂停冻结倒计时，恢复后按剩余时长继续判负',
        (WidgetTester tester) async {
      final List<GamePlayOutcome> outcomes = <GamePlayOutcome>[];
      await pumpLinkGame(
        tester,
        config: const <String, dynamic>{'time_limit': 3},
        outcomes: outcomes,
      );
      await tester.tap(find.text('暂停'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 10));
      expect(find.text('00:03'), findsOneWidget);
      expect(outcomes, isEmpty);

      await tester.tap(find.text('继续'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 3));
      expect(outcomes.length, 1);
      expect(outcomes.first.reason, '时间已到');
    });

    testWidgets('长时限显示分秒、限步模式无倒计时、合成关默认不限时',
        (WidgetTester tester) async {
      await pumpLinkGame(
        tester,
        config: const <String, dynamic>{
          'rows': 4,
          'cols': 6,
          'types': 6,
          'time_limit': 395,
        },
        board: <List<LinkTile?>>[
          List<LinkTile?>.generate(6, (int i) => LinkTile(i % 6)),
          List<LinkTile?>.generate(6, (int i) => LinkTile(i % 6)),
          List<LinkTile?>.generate(6, (int i) => LinkTile(i % 6)),
          List<LinkTile?>.generate(6, (int i) => LinkTile(i % 6)),
        ],
      );
      expect(find.text('06:35'), findsOneWidget);

      await pumpLinkGame(
        tester,
        config: const <String, dynamic>{
          'rows': 4,
          'cols': 6,
          'types': 6,
          'time_limit': 90,
          'max_moves': 12,
          'play_kind': 'link_challenge',
        },
        board: <List<LinkTile?>>[
          List<LinkTile?>.generate(6, (int i) => LinkTile(i % 6)),
          List<LinkTile?>.generate(6, (int i) => LinkTile(i % 6)),
          List<LinkTile?>.generate(6, (int i) => LinkTile(i % 6)),
          List<LinkTile?>.generate(6, (int i) => LinkTile(i % 6)),
        ],
      );
      expect(find.text('剩余时间'), findsNothing);
      expect(find.text('剩余步数'), findsOneWidget);

      await pumpLinkGame(
        tester,
        config: const <String, dynamic>{},
      );
      expect(find.text('剩余时间'), findsNothing);
    });
  });

  group('花色 SVG 资产', () {
    testWidgets('首次进入游戏即完成图案预载，无需切换主题',
        (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      LinkThemeStore.instance.current.value = linkClassicThemeKey;
      await pumpLinkGame(
        tester,
        config: const <String, dynamic>{'rows': 2, 'cols': 2, 'types': 2},
      );
      final GestureDetector detector =
          tester.widget<GestureDetector>(boardFinder());
      final LinkBoardPainter painter =
          (detector.child! as CustomPaint).painter! as LinkBoardPainter;
      await tester.runAsync(() async {
        for (int i = 0; i < 30; i++) {
          if (painter.tileArt.pictureOf(0) != null &&
              painter.tileArt.pictureOf(1) != null) {
            break;
          }
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
      });
      expect(painter.tileArt.hasFailure, isFalse);
      expect(painter.tileArt.pictureOf(0), isNotNull);
      expect(painter.tileArt.pictureOf(1), isNotNull);
    });

    testWidgets('12 个 1-based SVG 路径均可被 vector_graphics 编译解码',
        (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: SizedBox()));
      await tester.runAsync(() async {
        for (int type = 0; type < linkTileCount; type++) {
          final String path = linkTileAssetPath(linkClassicThemeKey, type);
          expect(
            path,
            'assets/games/link/tiles/tile_'
            '${(type + 1).toString().padLeft(2, '0')}.svg',
          );
          final ByteData bytes = await rootBundle.load(path);
          expect(bytes.lengthInBytes, greaterThan(100));
          final PictureInfo info =
              await vg.loadPicture(SvgAssetLoader(path), null);
          expect(info.size, const Size(100, 100));
          info.picture.dispose();
        }
      });
    });

    testWidgets('按 types 上限取前 N 张图案并单画布绘制',
        (WidgetTester tester) async {
      await pumpLinkGame(
        tester,
        config: const <String, dynamic>{
          'rows': 2,
          'cols': 12,
          'types': 12,
        },
        board: <List<LinkTile?>>[
          List<LinkTile?>.generate(12, (int i) => LinkTile(i)),
          List<LinkTile?>.generate(12, (int i) => LinkTile(i)),
        ],
      );
      final BuildContext context = tester.element(find.byType(LinkGame));
      final LinkTileArtCache cache = LinkTileArtCache();
      addTearDown(cache.dispose);
      await tester.runAsync(() => cache.preload(context, 4));
      expect(cache.revision, 4);
      for (int i = 0; i < 4; i++) {
        expect(cache.pictureOf(i), isNotNull);
      }
      expect(cache.pictureOf(4), isNull);

      await tester.runAsync(() => cache.preload(context, 12));
      expect(cache.revision, 12);
      final LinkState state = LinkState.initial(
        config: parseLinkConfig(<String, dynamic>{
          'rows': 2,
          'cols': 12,
          'types': 12,
        }),
        board: <List<LinkTile?>>[
          List<LinkTile?>.generate(12, (int i) => LinkTile(i)),
          List<LinkTile?>.generate(12, (int i) => LinkTile(i)),
        ],
      );
      final LinkBoardPainter painter = LinkBoardPainter(
        state: state,
        geometry: linkGeometry(const Size(400, 100), 2, 12),
        tileArt: cache,
        boardBackground: Colors.transparent,
        boardBorder: Colors.transparent,
      );
      final ui.PictureRecorder recorder = ui.PictureRecorder();
      painter.paint(Canvas(recorder), const Size(400, 100));
      recorder.endRecording().dispose();
    });
  });

  group('主题切换不改变对局数值', () {
    testWidgets('对局内换主题只重绘牌面，剩余对数/得分/计时保持原样',
        (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      LinkThemeStore.instance.current.value = linkClassicThemeKey;
      final List<GamePlayOutcome> outcomes = <GamePlayOutcome>[];
      await pumpLinkGame(
        tester,
        config: const <String, dynamic>{'time_limit': 30},
        outcomes: outcomes,
      );

      List<String> statusValues() => tester
          .widgetList<GameStatusItem>(find.byType(GameStatusItem))
          .map((GameStatusItem item) => item.value)
          .toList();
      // 先暂停冻结计时，再比较换主题前后的全量状态数值
      await tester.tap(find.text('暂停'));
      await tester.pumpAndSettle();
      final List<String> before = statusValues();
      expect(find.text('换主题'), findsOneWidget);

      await tester.tap(find.text('换主题'));
      await tester.pumpAndSettle();
      expect(find.text('选择牌面主题'), findsOneWidget);
      await tester.tap(find.text('麻将'));
      await tester.pumpAndSettle();

      expect(LinkThemeStore.instance.current.value, 'mahjong');
      expect(statusValues(), before);
      expect(outcomes, isEmpty);
    });
  });
}
