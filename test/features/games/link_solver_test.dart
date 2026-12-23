import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pure_enjoy/features/games/games/link/link_board.dart';
import 'package:pure_enjoy/features/games/games/link/link_config.dart';
import 'package:pure_enjoy/features/games/games/link/link_models.dart';
import 'package:pure_enjoy/features/games/games/link/link_solver.dart';

LinkBoardData boardOf(List<List<int?>> rows) => rows
    .map(
      (List<int?> row) => row
          .map((int? type) => type == null ? null : LinkTile(type))
          .toList(),
    )
    .toList();

void main() {
  group('连连看可解性', () {
    final List<Map<String, dynamic>> segments = <Map<String, dynamic>>[
      <String, dynamic>{
        'name': '10x12_低锁雾',
        'raw': <String, dynamic>{
          'rows': 10,
          'cols': 12,
          'types': 6,
          'time_limit': 190,
          'max_hints': 3,
          'max_shuffles': 3,
          'locked_ratio': 0.0,
          'fog_ratio': 0.0,
        },
        'types': 6,
      },
      <String, dynamic>{
        'name': '6x8',
        'raw': <String, dynamic>{
          'rows': 6,
          'cols': 8,
          'types': 8,
          'time_limit': 60,
        },
        'types': 8,
      },
      <String, dynamic>{
        'name': '6x10',
        'raw': <String, dynamic>{
          'rows': 6,
          'cols': 10,
          'types': 8,
          'time_limit': 60,
        },
        'types': 8,
      },
      <String, dynamic>{
        'name': '8x12',
        'raw': <String, dynamic>{
          'rows': 8,
          'cols': 12,
          'types': 10,
          'time_limit': 90,
        },
        'types': 10,
      },
      <String, dynamic>{
        'name': '10x12_中锁雾',
        'raw': <String, dynamic>{
          'rows': 10,
          'cols': 12,
          'types': 10,
          'time_limit': 285,
          'locked_ratio': 0.142,
          'fog_ratio': 0.035,
        },
        'types': 10,
      },
      <String, dynamic>{
        'name': '10x12_高锁雾',
        'raw': <String, dynamic>{
          'rows': 10,
          'cols': 12,
          'types': 12,
          'time_limit': 395,
          'locked_ratio': 0.30,
          'fog_ratio': 0.15,
        },
        'types': 12,
      },
      <String, dynamic>{
        'name': '8x10_timed',
        'raw': <String, dynamic>{
          'rows': 8,
          'cols': 10,
          'types': 8,
          'time_limit': 120,
          'goal_score': 600,
          'play_kind': 'link_timed',
        },
        'types': 8,
      },
      <String, dynamic>{
        'name': '10x12_timed',
        'raw': <String, dynamic>{
          'rows': 10,
          'cols': 12,
          'types': 12,
          'time_limit': 260,
          'goal_score': 6900,
          'combo_window_ms': 2500,
          'play_kind': 'link_timed',
        },
        'types': 12,
      },
      <String, dynamic>{
        'name': '15x8_竖屏高锁雾',
        'raw': <String, dynamic>{
          'rows': 15,
          'cols': 8,
          'types': 12,
          'time_limit': 395,
          'locked_ratio': 0.30,
          'fog_ratio': 0.15,
        },
        'types': 12,
      },
      <String, dynamic>{
        'name': '12x10_近方高锁雾',
        'raw': <String, dynamic>{
          'rows': 12,
          'cols': 10,
          'types': 12,
          'time_limit': 395,
          'locked_ratio': 0.30,
          'fog_ratio': 0.15,
        },
        'types': 12,
      },
    ];

    for (final Map<String, dynamic> segment in segments) {
      final String name = segment['name'] as String;
      final LinkConfig config =
          parseLinkConfig(segment['raw'] as Map<String, dynamic>);
      final int typeCount = segment['types'] as int;
      final int expectedTiles = config.rows * config.cols;
      final int expectedPairs = expectedTiles ~/ 2;
      final int basePairs = expectedPairs ~/ typeCount;
      final int remainderPairs = expectedPairs % typeCount;

      test('$name 100 种子全部可解、配额正确且单关≤190ms', () {
        int maxMs = 0;
        for (int seed = 1; seed <= 100; seed++) {
          final Stopwatch watch = Stopwatch()..start();
          final LinkBoardData? board =
              generateSolvableBoard(config, Random(seed));
          watch.stop();
          maxMs = max(maxMs, watch.elapsedMilliseconds);
          expect(board, isNotNull, reason: '$name 种子 $seed 未生成盘面');
          final LinkBoardData laid = board!;
          expect(remainingTiles(laid), expectedTiles);
          for (int type = 0; type < typeCount; type++) {
            final Iterable<LinkTile?> group = laid
                .expand((List<LinkTile?> row) => row)
                .where((LinkTile? tile) => tile?.type == type);
            final int expectedCount =
                2 * (basePairs + (type < remainderPairs ? 1 : 0));
            expect(group.length, expectedCount,
                reason: '$name 种子 $seed 花色 $type 张数错误');
            final int plain = group
                .where((LinkTile? tile) => tile != null && !tile.locked && !tile.fog)
                .length;
            expect(plain, greaterThanOrEqualTo(2),
                reason: '$name 种子 $seed 花色 $type 无标记牌不足');
          }
          expect(hasAnyLinkablePair(laid), isTrue);
          expect(solvable(laid), isTrue);
        }
        expect(maxMs, lessThanOrEqualTo(190),
            reason: '$name 最大单关耗时 ${maxMs}ms 超过 190ms 生成上限');
        debugPrint('$name: 100/100 可解, 最大单关 ${maxMs}ms');
      });
    }

    test('重试或耗时预算耗尽时返回 null 而非同构兜底盘面', () {
      final LinkConfig config = parseLinkConfig(<String, dynamic>{
        'rows': 10,
        'cols': 12,
        'types': 6,
        'time_limit': 190,
      });
      expect(
        generateSolvableBoard(config, Random(1), maxAttempts: 0),
        isNull,
      );
      expect(
        generateSolvableBoard(
          config,
          Random(1),
          maxAttempts: 80,
          maxDurationMs: 0,
        ),
        isNull,
      );
    });

    test('对角互锁的二乘二盘面判为死局', () {
      final LinkBoardData board = boardOf(<List<int?>>[
        <int?>[0, 1],
        <int?>[1, 0],
      ]);
      expect(hasAnyLinkablePair(board), isFalse);
      expect(solvable(board), isFalse);
    });

    test('重排后花色数量不变且恢复可解', () {
      final LinkBoardData deadlock = boardOf(<List<int?>>[
        <int?>[0, 1],
        <int?>[1, 0],
      ]);
      final LinkBoardData fixed =
          reassignTypes(deadlock, const <int>[0, 0, 1, 1]);
      expect(typesInRowMajor(fixed), <int>[0, 0, 1, 1]);
      expect(
        fixed.expand((List<LinkTile?> row) => row).whereType<LinkTile>().length,
        4,
      );
      expect(solvable(fixed), isTrue);
    });

    test('洗牌复验返回可解盘面并保持张数', () {
      final LinkBoardData deadlock = boardOf(<List<int?>>[
        <int?>[0, 1],
        <int?>[1, 0],
      ]);
      final LinkBoardData? shuffled =
          reshuffleSolvable(deadlock, Random(7));
      expect(shuffled, isNotNull);
      expect(remainingTiles(shuffled!), 4);
      expect(solvable(shuffled), isTrue);
    });

    test('施加锁定迷雾后每种花色仍留有无标记牌', () {
      final LinkConfig config = parseLinkConfig(<String, dynamic>{
        'rows': 10,
        'cols': 12,
        'types': 6,
        'time_limit': 190,
        'locked_ratio': 0.3,
        'fog_ratio': 0.15,
      });
      final LinkBoardData? board =
          generateSolvableBoard(config, Random(11));
      expect(board, isNotNull);
      for (int type = 0; type < config.types; type++) {
        final int plain = board!
            .expand((List<LinkTile?> row) => row)
            .where(
              (LinkTile? tile) =>
                  tile != null &&
                  tile.type == type &&
                  !tile.locked &&
                  !tile.fog,
            )
            .length;
        expect(plain, greaterThanOrEqualTo(2));
      }
    });
  });
}
