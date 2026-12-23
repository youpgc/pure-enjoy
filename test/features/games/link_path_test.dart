import 'package:flutter_test/flutter_test.dart';
import 'package:pure_enjoy/features/games/games/link/link_models.dart';
import 'package:pure_enjoy/features/games/games/link/link_path.dart';

/// 手画盘面与手算路径：期望值来自盘面本身，不引用引擎常量。
LinkBoardData boardOf(List<List<int?>> rows) => rows
    .map(
      (List<int?> row) => row
          .map((int? type) => type == null ? null : LinkTile(type))
          .toList(),
    )
    .toList();

void main() {
  group('连连看路径', () {
    test('同一行相邻两张牌为直线可连', () {
      final LinkBoardData board = boardOf(<List<int?>>[
        <int?>[0, 0],
      ]);
      final List<LinkPoint>? path =
          findLinkPath(board, const LinkPoint(0, 0), const LinkPoint(0, 1));
      expect(path, isNotNull);
      expect(path!.first, const LinkPoint(0, 0));
      expect(path.last, const LinkPoint(0, 1));
      expect(turnCount(path), 0);
    });

    test('对角两张牌可走一次转折', () {
      final LinkBoardData board = boardOf(<List<int?>>[
        <int?>[0, null],
        <int?>[null, 0],
      ]);
      final List<LinkPoint>? path =
          findLinkPath(board, const LinkPoint(0, 0), const LinkPoint(1, 1));
      expect(path, isNotNull);
      expect(turnCount(path!), 1);
    });

    test('中间被挡时绕外圈走两次转折', () {
      final LinkBoardData board = boardOf(<List<int?>>[
        <int?>[0, 1, 0],
        <int?>[1, 1, 1],
        <int?>[1, 1, 1],
      ]);
      final List<LinkPoint>? path =
          findLinkPath(board, const LinkPoint(0, 0), const LinkPoint(0, 2));
      expect(path, isNotNull);
      expect(turnCount(path!), 2);
      expect(path.any((LinkPoint p) => p.row == -1), isTrue);
      for (final LinkPoint p in path.skip(1).take(path.length - 2)) {
        if (p.row >= 0 && p.row < 3 && p.col >= 0 && p.col < 3) {
          expect(board[p.row][p.col], isNull);
        }
      }
    });

    test('内层竖向 Z 形通道走两次转折且不经过外圈', () {
      final LinkBoardData board = boardOf(<List<int?>>[
        <int?>[1, 1, 1, 1, 1],
        <int?>[1, 0, 1, 1, 1],
        <int?>[1, null, null, null, 1],
        <int?>[1, 1, 1, 0, 1],
        <int?>[1, 1, 1, 1, 1],
      ]);
      final List<LinkPoint>? path =
          findLinkPath(board, const LinkPoint(1, 1), const LinkPoint(3, 3));
      expect(path, isNotNull);
      expect(turnCount(path!), 2);
      expect(path.first, const LinkPoint(1, 1));
      expect(path.last, const LinkPoint(3, 3));
      for (final LinkPoint p in path.skip(1).take(path.length - 2)) {
        expect(p.row, greaterThanOrEqualTo(0));
        expect(p.row, lessThan(5));
        expect(p.col, greaterThanOrEqualTo(0));
        expect(p.col, lessThan(5));
        expect(board[p.row][p.col], isNull);
      }
    });

    test('被两张牌堵住对角的路径需要三次转折因此不可连', () {
      final LinkBoardData board = boardOf(<List<int?>>[
        <int?>[0, 1],
        <int?>[1, 0],
      ]);
      expect(
        findLinkPath(board, const LinkPoint(0, 0), const LinkPoint(1, 1)),
        isNull,
      );
    });

    test('不同花色不可连', () {
      final LinkBoardData board = boardOf(<List<int?>>[
        <int?>[0, 1],
      ]);
      expect(
        findLinkPath(board, const LinkPoint(0, 0), const LinkPoint(0, 1)),
        isNull,
      );
    });

    test('锁定牌不能作为连线端点', () {
      final LinkBoardData board = <List<LinkTile?>>[
        <LinkTile?>[const LinkTile(0, locked: true), const LinkTile(0)],
      ];
      expect(
        findLinkPath(board, const LinkPoint(0, 0), const LinkPoint(0, 1)),
        isNull,
      );
    });

    test('转折计数由路径本身计算', () {
      expect(
        turnCount(<LinkPoint>[
          const LinkPoint(0, 0),
          const LinkPoint(-1, 0),
          const LinkPoint(-1, 2),
          const LinkPoint(0, 2),
        ]),
        2,
      );
    });
  });
}
