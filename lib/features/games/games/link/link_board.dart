/// 发牌、洗牌与牌面状态变更：纯数据操作，不依赖 Flutter。
library;
import 'dart:math';

import 'link_models.dart';

/// 坐标是否落在有牌区内。
bool inBoard(LinkBoardData board, LinkPoint point) =>
    point.row >= 0 &&
    point.row < board.length &&
    point.col >= 0 &&
    point.col < board.first.length;

/// 取有牌区内的牌，越界返回 null。
LinkTile? tileAt(LinkBoardData board, LinkPoint point) =>
    inBoard(board, point) ? board[point.row][point.col] : null;

/// 剩余牌数。
int remainingTiles(LinkBoardData board) {
  int count = 0;
  for (final List<LinkTile?> row in board) {
    for (final LinkTile? tile in row) {
      if (tile != null) count++;
    }
  }
  return count;
}

/// 剩余配对数。
int pairsLeft(LinkBoardData board) => remainingTiles(board) ~/ 2;

/// 复制棋盘；牌对象本身不可变，浅复制行即可。
LinkBoardData cloneBoard(LinkBoardData board) => board
    .map((List<LinkTile?> row) => List<LinkTile?>.from(row))
    .toList();

/// 按行优先列出仍有牌的格子。
List<LinkPoint> occupiedPositions(LinkBoardData board) {
  final List<LinkPoint> result = <LinkPoint>[];
  for (int r = 0; r < board.length; r++) {
    for (int c = 0; c < board.first.length; c++) {
      if (board[r][c] != null) result.add(LinkPoint(r, c));
    }
  }
  return result;
}

/// 按行优先列出仍有牌格子的类型。
List<int> typesInRowMajor(LinkBoardData board) =>
    occupiedPositions(board).map((LinkPoint p) => board[p.row][p.col]!.type).toList();

/// 消除一张牌。
void removeAt(LinkBoardData board, LinkPoint point) {
  board[point.row][point.col] = null;
}

/// 相邻一对消除后，四邻的锁定牌解锁、迷雾牌翻开。
void revealNeighbors(LinkBoardData board, LinkPoint point) {
  const List<int> deltas = <int>[-1, 0, 1, 0];
  for (int i = 0; i < 4; i++) {
    final LinkPoint neighbor =
        LinkPoint(point.row + deltas[i], point.col + deltas[(i + 1) % 4]);
    if (!inBoard(board, neighbor)) continue;
    final LinkTile? tile = board[neighbor.row][neighbor.col];
    if (tile == null || (!tile.locked && !tile.fog)) continue;
    board[neighbor.row][neighbor.col] =
        tile.copyWith(locked: false, fog: false);
  }
}

/// 按给定的行优先类型序列重排剩余牌；锁定/迷雾标记留在原格。
LinkBoardData reassignTypes(LinkBoardData board, List<int> types) {
  final List<LinkPoint> positions = occupiedPositions(board);
  if (positions.length != types.length) return cloneBoard(board);
  final LinkBoardData result = cloneBoard(board);
  for (int i = 0; i < positions.length; i++) {
    final LinkPoint p = positions[i];
    final LinkTile old = result[p.row][p.col]!;
    result[p.row][p.col] = LinkTile(
      types[i],
      locked: old.locked,
      fog: old.fog,
    );
  }
  return result;
}

/// 随机重排剩余牌的类型，保持类型数量分布与各格状态标记不变。
LinkBoardData shuffleTypes(LinkBoardData board, Random rng) {
  final List<int> types = typesInRowMajor(board);
  types.shuffle(rng);
  return reassignTypes(board, types);
}

/// 施加锁定/迷雾标记：每种花色至少保留两张无标记牌，两类标记互斥。
LinkBoardData applyStatus(
  LinkBoardData board,
  double lockedRatio,
  double fogRatio,
  Random rng,
) {
  final Map<int, List<LinkPoint>> buckets = <int, List<LinkPoint>>{};
  for (final LinkPoint p in occupiedPositions(board)) {
    final LinkTile tile = board[p.row][p.col]!;
    buckets.putIfAbsent(tile.type, () => <LinkPoint>[]).add(p);
  }
  final List<LinkPoint> candidates = <LinkPoint>[];
  for (final List<LinkPoint> group in buckets.values) {
    if (group.length > 2) {
      candidates.addAll(group.skip(2));
    }
  }
  candidates.shuffle(rng);
  final int lockedCount = min(candidates.length, (candidates.length * lockedRatio).round());
  final int fogCount = min(
    candidates.length - lockedCount,
    (candidates.length * fogRatio).round(),
  );
  final LinkBoardData result = cloneBoard(board);
  for (int i = 0; i < candidates.length; i++) {
    final LinkPoint p = candidates[i];
    final LinkTile tile = result[p.row][p.col]!;
    if (i < lockedCount) {
      result[p.row][p.col] = tile.copyWith(locked: true);
    } else if (i < lockedCount + fogCount) {
      result[p.row][p.col] = tile.copyWith(fog: true);
    }
  }
  return result;
}
