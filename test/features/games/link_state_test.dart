import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pure_enjoy/features/games/games/link/link_board.dart' as link_board;
import 'package:pure_enjoy/features/games/games/link/link_config.dart';
import 'package:pure_enjoy/features/games/games/link/link_game.dart';
import 'package:pure_enjoy/features/games/games/link/link_models.dart';
import 'package:pure_enjoy/features/games/games/link/link_painter.dart';
import 'package:pure_enjoy/features/games/games/link/link_state.dart';
import 'package:pure_enjoy/features/games/models/game_level_model.dart';

LinkBoardData twoByTwo() => <List<LinkTile?>>[
      <LinkTile?>[const LinkTile(0), const LinkTile(0)],
      <LinkTile?>[const LinkTile(1), const LinkTile(1)],
    ];

LinkBoardData fourPairs() => <List<LinkTile?>>[
      <LinkTile?>[
        const LinkTile(0),
        const LinkTile(0),
        const LinkTile(1),
        const LinkTile(1),
      ],
      <LinkTile?>[
        const LinkTile(2),
        const LinkTile(2),
        const LinkTile(3),
        const LinkTile(3),
      ],
    ];

LinkConfig clearConfig([Map<String, dynamic> extra = const <String, dynamic>{}]) =>
    parseLinkConfig(<String, dynamic>{
      'rows': 2,
      'cols': 2,
      'types': 2,
      'max_hints': 1,
      'max_shuffles': 1,
      ...extra,
    });

GameLevelModel levelOf([Map<String, dynamic> extra = const <String, dynamic>{}]) =>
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

void main() {
  group('连连看状态机', () {
    test('输入事件驱动消除并按手算计分', () {
      final LinkConfig config = clearConfig();
      LinkState state = LinkState.initial(config: config, board: twoByTwo());
      expect(state.phase, LinkPhase.ready);
      expect(state.selected, isNull);

      state = state.reduce(const LinkSelect(LinkPoint(0, 0)));
      expect(state.selected, const LinkPoint(0, 0));
      state = state.reduce(const LinkSelect(LinkPoint(0, 1)));
      expect(state.selected, isNull);
      expect(state.moves, 1);
      expect(state.score, 100);
      expect(state.combo, 1);
      expect(state.remainingPairs, 1);

      state = state.reduce(const LinkTick(1000));
      state = state.reduce(const LinkSelect(LinkPoint(1, 0)));
      state = state.reduce(const LinkSelect(LinkPoint(1, 1)));
      expect(state.moves, 2);
      expect(state.score, 220);
      expect(state.phase, LinkPhase.won);
      expect(state.remainingPairs, 0);
    });

    test('通关时间奖励按剩余整秒计算', () {
      final LinkConfig config =
          clearConfig(<String, dynamic>{'time_limit': 30});
      LinkState state = LinkState.initial(config: config, board: twoByTwo());
      state = state.reduce(const LinkTick(5000));
      state = state.reduce(const LinkSelect(LinkPoint(0, 0)));
      state = state.reduce(const LinkSelect(LinkPoint(0, 1)));
      state = state.reduce(const LinkSelect(LinkPoint(1, 0)));
      state = state.reduce(const LinkSelect(LinkPoint(1, 1)));
      expect(state.score, 470);
    });

    test('经典档连击窗口 3000ms 过期后断连', () {
      final LinkConfig config = parseLinkConfig(<String, dynamic>{
        'rows': 2,
        'cols': 4,
        'types': 4,
      });
      LinkState state = LinkState.initial(config: config, board: fourPairs());
      state = state.reduce(const LinkTick(0));
      state = state.reduce(const LinkSelect(LinkPoint(0, 0)));
      state = state.reduce(const LinkSelect(LinkPoint(0, 1)));
      expect(state.score, 100);
      expect(state.combo, 1);

      state = state.reduce(const LinkTick(3000));
      state = state.reduce(const LinkSelect(LinkPoint(0, 2)));
      state = state.reduce(const LinkSelect(LinkPoint(0, 3)));
      expect(state.score, 220);
      expect(state.combo, 2);

      state = state.reduce(const LinkTick(6001));
      state = state.reduce(const LinkSelect(LinkPoint(1, 0)));
      state = state.reduce(const LinkSelect(LinkPoint(1, 1)));
      expect(state.combo, 1);
      expect(state.score, 360);

      state = state.reduce(const LinkTick(7000));
      state = state.reduce(const LinkSelect(LinkPoint(1, 2)));
      state = state.reduce(const LinkSelect(LinkPoint(1, 3)));
      expect(state.combo, 2);
      expect(state.score, 480);
      expect(state.phase, LinkPhase.won);
    });

    test('限时档连击窗口 2500ms 过期后断连', () {
      final LinkConfig config = parseLinkConfig(<String, dynamic>{
        'rows': 2,
        'cols': 4,
        'types': 4,
        'time_limit': 60,
        'goal_score': 1000,
        'play_kind': 'link_timed',
      });
      LinkState state = LinkState.initial(config: config, board: fourPairs());
      state = state.reduce(const LinkTick(0));
      state = state.reduce(const LinkSelect(LinkPoint(0, 0)));
      state = state.reduce(const LinkSelect(LinkPoint(0, 1)));
      state = state.reduce(const LinkTick(2500));
      state = state.reduce(const LinkSelect(LinkPoint(0, 2)));
      state = state.reduce(const LinkSelect(LinkPoint(0, 3)));
      expect(state.combo, 2);
      expect(state.score, 220);

      state = state.reduce(const LinkTick(5001));
      state = state.reduce(const LinkSelect(LinkPoint(1, 0)));
      state = state.reduce(const LinkSelect(LinkPoint(1, 1)));
      expect(state.combo, 1);
      expect(state.score, 360);
      expect(state.phase, LinkPhase.playing);
    });

    test('限步模式步数耗尽判负', () {
      final LinkConfig config = parseLinkConfig(<String, dynamic>{
        'rows': 2,
        'cols': 4,
        'types': 4,
        'max_moves': 2,
        'play_kind': 'link_challenge',
      });
      LinkState state = LinkState.initial(config: config, board: fourPairs());
      state = state.reduce(const LinkSelect(LinkPoint(0, 0)));
      state = state.reduce(const LinkSelect(LinkPoint(0, 1)));
      expect(state.phase, LinkPhase.playing);
      state = state.reduce(const LinkSelect(LinkPoint(0, 2)));
      state = state.reduce(const LinkSelect(LinkPoint(0, 3)));
      expect(state.moves, 2);
      expect(state.score, 220);
      expect(state.phase, LinkPhase.lost);
      expect(state.failReason, '步数已用完');
      expect(state.remainingPairs, 2);
      state = state.reduce(const LinkSelect(LinkPoint(1, 0)));
      expect(state.remainingPairs, 2);
    });

    test('倒计时归零判负且终态吸收后续输入', () {
      final LinkConfig config =
          clearConfig(<String, dynamic>{'time_limit': 10});
      LinkState state = LinkState.initial(config: config, board: twoByTwo());
      state = state.reduce(const LinkTick(9000));
      expect(state.phase, LinkPhase.ready);
      state = state.reduce(const LinkTick(10000));
      expect(state.phase, LinkPhase.lost);
      expect(state.failReason, '时间已到');
      final int movesBefore = state.moves;
      state = state.reduce(const LinkSelect(LinkPoint(0, 0)));
      state = state.reduce(const LinkSelect(LinkPoint(0, 1)));
      expect(state.moves, movesBefore);
      expect(state.score, 0);
    });

    test('死局事件置负并清空临时选中与提示', () {
      LinkState state = LinkState.initial(
        config: clearConfig(),
        board: twoByTwo(),
      );
      state = state.reduce(const LinkSelect(LinkPoint(0, 0)));
      state = state.reduce(const LinkHint());
      expect(state.selected, const LinkPoint(0, 0));
      expect(state.hintPair, isNotNull);
      final List<int> typesBefore = link_board.typesInRowMajor(state.board);
      final int hintsBefore = state.hintsUsed;

      state = state.reduce(const LinkDeadlock('盘面已无可消除的组合'));
      expect(state.phase, LinkPhase.lost);
      expect(state.failReason, '盘面已无可消除的组合');
      expect(state.selected, isNull);
      expect(state.hintPair, isNull);
      expect(state.lastPath, isNull);
      expect(state.hintsUsed, hintsBefore);
      expect(link_board.typesInRowMajor(state.board), typesBefore);
      state = state.reduce(const LinkSelect(LinkPoint(0, 1)));
      expect(state.phase, LinkPhase.lost);
      expect(link_board.typesInRowMajor(state.board), typesBefore);
    });

    test('终态后任何事件都不改盘面与分数', () {
      LinkState state = LinkState.initial(
        config: clearConfig(),
        board: twoByTwo(),
      );
      state = state.reduce(const LinkSelect(LinkPoint(0, 0)));
      state = state.reduce(const LinkSelect(LinkPoint(0, 1)));
      state = state.reduce(const LinkSelect(LinkPoint(1, 0)));
      state = state.reduce(const LinkSelect(LinkPoint(1, 1)));
      final List<int> before = link_board.typesInRowMajor(state.board);
      final int scoreBefore = state.score;

      state = state.reduce(const LinkSelect(LinkPoint(0, 0)));
      state = state.reduce(const LinkTick(999999));
      state = state.reduce(const LinkShuffle(<int>[1, 1, 0, 0]));
      state = state.reduce(const LinkDeadlock('终态后不应生效'));
      expect(link_board.typesInRowMajor(state.board), before);
      expect(state.score, scoreBefore);
      expect(state.phase, LinkPhase.won);
    });

    test('重开后全部可变字段回到初始期望值', () {
      LinkState state = LinkState.initial(
        config: clearConfig(),
        board: twoByTwo(),
      );
      state = state.reduce(const LinkSelect(LinkPoint(0, 0)));
      state = state.reduce(const LinkSelect(LinkPoint(0, 1)));
      state = state.reduce(const LinkHint());
      state = state.reduce(const LinkShuffle(<int>[1, 0, 1, 0]));

      final LinkState restarted = LinkState.initial(
        config: clearConfig(),
        board: twoByTwo(),
      );
      expect(restarted.score, 0);
      expect(restarted.moves, 0);
      expect(restarted.combo, 0);
      expect(restarted.elapsedMs, 0);
      expect(restarted.hintsUsed, 0);
      expect(restarted.shufflesUsed, 0);
      expect(restarted.selected, isNull);
      expect(restarted.phase, LinkPhase.ready);
      expect(restarted.freeHintsLeft, 1);
      expect(restarted.freeShufflesLeft, 1);
    });

    test('限时挑战达标只置位一次，确认结算补发时间奖励', () {
      final LinkConfig config = parseLinkConfig(<String, dynamic>{
        'rows': 2,
        'cols': 4,
        'types': 4,
        'time_limit': 30,
        'goal_score': 200,
        'play_kind': 'link_timed',
      });
      LinkState state = LinkState.initial(config: config, board: fourPairs());
      state = state.reduce(const LinkTick(5000));
      state = state.reduce(const LinkSelect(LinkPoint(0, 0)));
      state = state.reduce(const LinkSelect(LinkPoint(0, 1)));
      state = state.reduce(const LinkSelect(LinkPoint(0, 2)));
      state = state.reduce(const LinkSelect(LinkPoint(0, 3)));
      expect(state.score, 220);
      expect(state.phase, LinkPhase.goalReached);
      expect(state.canConfirmSettle, isTrue);
      expect(state.remainingPairs, 2);

      state = state.reduce(const LinkSelect(LinkPoint(1, 0)));
      state = state.reduce(const LinkSelect(LinkPoint(1, 1)));
      expect(state.phase, LinkPhase.goalReached);
      expect(state.canConfirmSettle, isTrue);

      // 三次消除 100+120+140，加上剩余 25 秒时间奖励 250，共 610。
      state = state.reduce(const LinkConfirmSettle());
      expect(state.phase, LinkPhase.won);
      expect(state.score, 610);
      state = state.reduce(const LinkConfirmSettle());
      expect(state.score, 610);
    });

    test('自由/经典清空即终局且不提供确认结算', () {
      final LinkConfig config =
          clearConfig(<String, dynamic>{'time_limit': 30});
      LinkState state = LinkState.initial(config: config, board: twoByTwo());
      state = state.reduce(const LinkSelect(LinkPoint(0, 0)));
      state = state.reduce(const LinkSelect(LinkPoint(0, 1)));
      state = state.reduce(const LinkSelect(LinkPoint(1, 0)));
      state = state.reduce(const LinkSelect(LinkPoint(1, 1)));
      expect(state.phase, LinkPhase.won);
      expect(state.canConfirmSettle, isFalse);
    });

    testWidgets('tapAt 真实手势链路驱动消除并触发 onFinished 恰一次',
        (WidgetTester tester) async {
      int finishedCount = 0;
      int restartCount = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: LinkGame(
            onFinished: (_) => finishedCount++,
            level: levelOf(),
            initialBoard: twoByTwo(),
            onRestart: () => restartCount++,
          ),
        ),
      );

      final Finder boardFinder = find.byWidgetPredicate(
        (Widget widget) =>
            widget is GestureDetector &&
            widget.onTapDown != null &&
            widget.child is CustomPaint,
      );
      expect(boardFinder, findsOneWidget);

      Future<void> tapCell(int row, int col) async {
        final Rect rect = tester.getRect(boardFinder);
        final LinkCellGeometry geometry = linkGeometry(rect.size, 2, 2);
        final Offset center = rect.topLeft +
            geometry.origin +
            Offset(
              (col + 0.5) * geometry.cellWidth,
              (row + 0.5) * geometry.cellHeight,
            );
        await tester.tapAt(center);
        await tester.pump();
      }

      await tapCell(0, 0);
      await tapCell(0, 1);
      expect(finishedCount, 0);
      await tapCell(1, 0);
      await tapCell(1, 1);
      expect(finishedCount, 1);
      await tapCell(0, 0);
      expect(finishedCount, 1);

      await tester.tap(find.text('重新开始'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('确定'));
      await tester.pumpAndSettle();
      expect(restartCount, 1);
    });

    testWidgets('道具确认弹窗取消不扣次数，确认后才扣减',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: LinkGame(
            onFinished: (_) {},
            level: levelOf(<String, dynamic>{'max_hints': 1}),
            initialBoard: twoByTwo(),
          ),
        ),
      );

      await tester.tap(find.text('提示 ×1 免'));
      await tester.pumpAndSettle();
      expect(find.text('使用提示？'), findsOneWidget);
      expect(find.text('提示 ×1 免'), findsOneWidget);
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(find.text('提示 ×1 免'), findsOneWidget);

      await tester.tap(find.text('提示 ×1 免'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('确定'));
      await tester.pumpAndSettle();
      expect(find.text('提示 ×0 免'), findsOneWidget);

      await tester.tap(find.text('提示 ×0 免'));
      await tester.pumpAndSettle();
      expect(find.text('提示次数已用完'), findsOneWidget);
      expect(find.text('提示 ×0 免'), findsOneWidget);
    });

    testWidgets('cell 不变而 origin 变化时棋盘触发重绘',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: LinkGame(
            onFinished: (_) {},
            level: levelOf(),
            initialBoard: twoByTwo(),
          ),
        ),
      );

      final LayoutBuilder layout =
          tester.widget<LayoutBuilder>(find.byType(LayoutBuilder));
      final BuildContext context = tester.element(find.byType(LayoutBuilder));
      LinkBoardPainter painterFor(Size size) {
        final SizedBox box =
            layout.builder(context, BoxConstraints.tight(size)) as SizedBox;
        final GestureDetector detector = box.child! as GestureDetector;
        return (detector.child! as CustomPaint).painter! as LinkBoardPainter;
      }

      // 拉伸倍率触顶后 2×2 牌卡尺寸固定，仅水平居中位置随宽度右移 100。
      final LinkCellGeometry narrow = linkGeometry(const Size(540, 300), 2, 2);
      final LinkCellGeometry wide = linkGeometry(const Size(740, 300), 2, 2);
      expect(narrow.cellWidth, closeTo(300 / 2.40 * kLinkMaxTileAspect, 0.001));
      expect(wide.cellWidth, narrow.cellWidth);
      expect(narrow.cellHeight, closeTo(300 / 2.40, 0.001));
      expect(wide.cellHeight, narrow.cellHeight);
      expect(wide.origin.dx - narrow.origin.dx, 100);
      expect(
        painterFor(const Size(500, 300))
            .shouldRepaint(painterFor(const Size(300, 300))),
        isTrue,
      );
    });
  });
}
