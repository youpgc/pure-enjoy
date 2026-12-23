/// 连线判定：在有牌区外扩一圈的网格上做不超过两次转折的搜索。
library;
import 'link_board.dart';
import 'link_models.dart';

const List<int> _kRowDelta = <int>[-1, 0, 1, 0];
const List<int> _kColDelta = <int>[0, 1, 0, -1];

/// 外扩网格上的正交路径搜索。
///
/// [blocked] 接收有牌区坐标；外圈恒可通行。终点格即使被占用也允许进入，
/// 用作落点。返回路径含起点与终点，坐标为有牌区坐标（外圈为 -1 或 rows/cols）。
List<LinkPoint>? searchLinkPath({
  required int rows,
  required int cols,
  required LinkPoint a,
  required LinkPoint b,
  required bool Function(int row, int col) blocked,
}) {
  if (a == b) return null;
  final int height = rows + 2;
  final int width = cols + 2;
  final int startRow = a.row + 1;
  final int startCol = a.col + 1;
  final int endRow = b.row + 1;
  final int endCol = b.col + 1;
  if (startRow < 0 ||
      startRow >= height ||
      startCol < 0 ||
      startCol >= width ||
      endRow < 0 ||
      endRow >= height ||
      endCol < 0 ||
      endCol >= width) {
    return null;
  }

  // 节点 = (格子, 进入方向 0..3, 已用转折 0..2)；方向 4 仅用于起点。
  const int stride = 5 * 3;
  final int startNode = width * height * stride;
  final List<int> parent = List<int>.filled(startNode + 1, -1);
  final List<bool> visited = List<bool>.filled(startNode + 1, false);
  final List<int> queue = <int>[startNode];
  visited[startNode] = true;
  int head = 0;

  while (head < queue.length) {
    final int node = queue[head++];
    final int cell;
    final int direction;
    final int turns;
    if (node == startNode) {
      cell = startRow * width + startCol;
      direction = 4;
      turns = 0;
    } else {
      final int flat = node % 15;
      cell = node ~/ 15;
      direction = flat ~/ 3;
      turns = flat % 3;
    }
    final int row = cell ~/ width;
    final int col = cell % width;

    for (int d = 0; d < 4; d++) {
      final int nextRow = row + _kRowDelta[d];
      final int nextCol = col + _kColDelta[d];
      if (nextRow < 0 ||
          nextRow >= height ||
          nextCol < 0 ||
          nextCol >= width) {
        continue;
      }
      final bool isEnd = nextRow == endRow && nextCol == endCol;
      if (!isEnd) {
        final int boardRow = nextRow - 1;
        final int boardCol = nextCol - 1;
        if (boardRow >= 0 &&
            boardRow < rows &&
            boardCol >= 0 &&
            boardCol < cols &&
            blocked(boardRow, boardCol)) {
          continue;
        }
      }
      final int nextTurns =
          turns + (direction == 4 ? 0 : (direction == d ? 0 : 1));
      if (nextTurns > 2) continue;
      final int nextCell = nextRow * width + nextCol;
      final int nextNode = (nextCell * 5 + d) * 3 + nextTurns;
      if (visited[nextNode]) continue;
      visited[nextNode] = true;
      parent[nextNode] = node;
      if (isEnd) {
        final List<int> chain = <int>[nextNode];
        int cursor = nextNode;
        while (cursor != startNode && cursor >= 0) {
          cursor = parent[cursor];
          chain.add(cursor);
        }
        final List<LinkPoint> points = <LinkPoint>[
          LinkPoint(a.row, a.col),
        ];
        for (int i = chain.length - 2; i >= 0; i--) {
          final int flat = chain[i] ~/ 15;
          points.add(LinkPoint(flat ~/ width - 1, flat % width - 1));
        }
        return points;
      }
      queue.add(nextNode);
    }
  }
  return null;
}

/// 两张牌能否以不超过两次转折连通；锁定牌不可作为端点。
List<LinkPoint>? findLinkPath(
  LinkBoardData board,
  LinkPoint a,
  LinkPoint b,
) {
  if (a == b || !inBoard(board, a) || !inBoard(board, b)) return null;
  final LinkTile? first = board[a.row][a.col];
  final LinkTile? second = board[b.row][b.col];
  if (first == null ||
      second == null ||
      first.locked ||
      second.locked ||
      first.type != second.type) {
    return null;
  }
  return searchLinkPath(
    rows: board.length,
    cols: board.first.length,
    a: a,
    b: b,
    blocked: (int row, int col) =>
        board[row][col] != null && !(row == b.row && col == b.col),
  );
}

/// 路径转折次数，供展示与独立断言使用。
int turnCount(List<LinkPoint> path) {
  if (path.length < 2) return 0;
  int turns = 0;
  int? lastRow;
  int? lastCol;
  for (int i = 1; i < path.length; i++) {
    final int rowDelta = path[i].row - path[i - 1].row;
    final int colDelta = path[i].col - path[i - 1].col;
    if (lastRow == null) {
      lastRow = rowDelta;
      lastCol = colDelta;
    } else if (lastRow != rowDelta || lastCol != colDelta) {
      turns++;
      lastRow = rowDelta;
      lastCol = colDelta;
    }
  }
  return turns;
}
