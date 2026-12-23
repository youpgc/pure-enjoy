/// 可解性生成、正向贪心复验与死局检测：纯逻辑，可脱离界面单测。
library;
import 'dart:math';

import 'link_board.dart';
import 'link_models.dart';
import 'link_path.dart';

/// 找出当前一组可连的牌；按花色分桶，避免全盘两两比较。
List<LinkPoint>? findAnyPair(LinkBoardData board) {
  final Map<int, List<LinkPoint>> buckets = <int, List<LinkPoint>>{};
  for (int r = 0; r < board.length; r++) {
    for (int c = 0; c < board.first.length; c++) {
      final LinkTile? tile = board[r][c];
      if (tile == null || tile.locked) continue;
      buckets.putIfAbsent(tile.type, () => <LinkPoint>[]).add(LinkPoint(r, c));
    }
  }
  for (final List<LinkPoint> group in buckets.values) {
    for (int i = 0; i < group.length; i++) {
      for (int j = i + 1; j < group.length; j++) {
        if (findLinkPath(board, group[i], group[j]) != null) {
          return <LinkPoint>[group[i], group[j]];
        }
      }
    }
  }
  return null;
}

/// 当前盘面是否还有可消除的一对。
bool hasAnyLinkablePair(LinkBoardData board) => findAnyPair(board) != null;

/// 正向贪心复验：每步消一组可连对，直到空盘；中途无可连对即判不可解。
bool solvable(LinkBoardData board) {
  final LinkBoardData working = cloneBoard(board);
  while (pairsLeft(working) > 0) {
    final List<LinkPoint>? pair = findAnyPair(working);
    if (pair == null) return false;
    removeAt(working, pair[0]);
    removeAt(working, pair[1]);
    revealNeighbors(working, pair[0]);
    revealNeighbors(working, pair[1]);
  }
  return true;
}

/// 正向铺牌：按花色配额生成成对类型序列，与格子序列各自 Fisher-Yates 洗牌。
LinkBoardData _layBoard(LinkConfig config, Random rng) {
  final int pairs = config.pairs;
  final int base = pairs ~/ config.types;
  final int remainder = pairs % config.types;
  final List<int> types = <int>[];
  for (int t = 0; t < config.types; t++) {
    final int count = 2 * (base + (t < remainder ? 1 : 0));
    for (int i = 0; i < count; i++) {
      types.add(t);
    }
  }
  types.shuffle(rng);
  final List<int> positions = <int>[];
  for (int i = 0; i < config.rows * config.cols; i++) {
    positions.add(i);
  }
  positions.shuffle(rng);
  final LinkBoardData board = List<List<LinkTile?>>.generate(
    config.rows,
    (_) => List<LinkTile?>.filled(config.cols, null),
  );
  for (int i = 0; i < positions.length; i++) {
    final int position = positions[i];
    board[position ~/ config.cols][position % config.cols] =
        LinkTile(types[i]);
  }
  return board;
}

/// 生成并复验可解盘面：严格按完整配置铺牌，重试或耗时耗尽返回 null。
LinkBoardData? generateSolvableBoard(
  LinkConfig config,
  Random rng, {
  int maxAttempts = 80,
  int maxDurationMs = 190,
}) {
  final Stopwatch watch = Stopwatch()..start();
  for (int attempt = 0; attempt < maxAttempts; attempt++) {
    if (watch.elapsedMilliseconds >= maxDurationMs) break;
    final LinkBoardData staged = applyStatus(
      _layBoard(config, rng),
      config.lockedRatio,
      config.fogRatio,
      rng,
    );
    if (solvable(staged)) return staged;
  }
  return null;
}

/// 洗牌后复验可解；返回保持花色数量分布的新盘面。
LinkBoardData? reshuffleSolvable(
  LinkBoardData board,
  Random rng, {
  int maxAttempts = 80,
}) {
  for (int attempt = 0; attempt < maxAttempts; attempt++) {
    final LinkBoardData candidate = shuffleTypes(board, rng);
    if (solvable(candidate)) return candidate;
  }
  return null;
}
