/// 连连看纯逻辑数据模型：仅描述规则数据，不依赖 Flutter 与渲染。
library;

/// 棋盘坐标；有牌区为 row/col 从 0 起，外圈允许 -1 与 rows/cols。
class LinkPoint {
  final int row;
  final int col;

  const LinkPoint(this.row, this.col);

  @override
  bool operator ==(Object other) =>
      other is LinkPoint && other.row == row && other.col == col;

  @override
  int get hashCode => Object.hash(row, col);

  @override
  String toString() => '($row,$col)';
}

/// 单张牌：类型编号与锁定/迷雾标记。状态变化返回新对象，便于快照比较。
class LinkTile {
  final int type;
  final bool locked;
  final bool fog;

  const LinkTile(this.type, {this.locked = false, this.fog = false});

  LinkTile copyWith({bool? locked, bool? fog}) => LinkTile(
        type,
        locked: locked ?? this.locked,
        fog: fog ?? this.fog,
      );

  @override
  bool operator ==(Object other) =>
      other is LinkTile &&
      other.type == type &&
      other.locked == locked &&
      other.fog == fog;

  @override
  int get hashCode => Object.hash(type, locked, fog);
}

/// 有牌区棋盘；null 表示该格已消除。
typedef LinkBoardData = List<List<LinkTile?>>;

/// 目标类型：清空棋盘 / 目标分数 / 限步清空。
enum LinkGoal { clear, score, moves }

/// 关卡配置，键名与后台 config 一一对应。
class LinkConfig {
  final int rows;
  final int cols;
  final int types;
  final int timeLimit;
  final int maxMoves;
  final int goalScore;
  final double lockedRatio;
  final double fogRatio;
  final int maxHints;
  final int maxShuffles;
  final int comboWindowMs;
  final Map<String, int> propUnlock;
  final LinkGoal goal;

  const LinkConfig({
    required this.rows,
    required this.cols,
    required this.types,
    required this.timeLimit,
    required this.maxMoves,
    required this.goalScore,
    required this.lockedRatio,
    required this.fogRatio,
    required this.maxHints,
    required this.maxShuffles,
    required this.comboWindowMs,
    required this.propUnlock,
    required this.goal,
  });

  LinkConfig copyWith({int? rows, int? cols}) => LinkConfig(
        rows: rows ?? this.rows,
        cols: cols ?? this.cols,
        types: types,
        timeLimit: timeLimit,
        maxMoves: maxMoves,
        goalScore: goalScore,
        lockedRatio: lockedRatio,
        fogRatio: fogRatio,
        maxHints: maxHints,
        maxShuffles: maxShuffles,
        comboWindowMs: comboWindowMs,
        propUnlock: propUnlock,
        goal: goal,
      );

  int get pairs => rows * cols ~/ 2;

  bool get hasTimeLimit => timeLimit > 0;

  bool get isTimed => goal == LinkGoal.score;

  /// 限步模式无倒计时，不发放通关时间奖励。
  bool get hasTimeBonus => goal != LinkGoal.moves && timeLimit > 0;
}

/// 状态机阶段；暂停用正交布尔标志，不占用阶段枚举。
enum LinkPhase { ready, playing, goalReached, won, lost }

/// 状态机输入事件：宿主只把玩家操作与时钟转成事件，不直接写核心状态。
abstract class LinkEvent {
  const LinkEvent();
}

/// 点选格子；首次点选选中，再次点选尝试消除。
class LinkSelect extends LinkEvent {
  final LinkPoint cell;

  const LinkSelect(this.cell);
}

/// 时钟推进事件，参数为自开局起的有效毫秒（暂停时长已扣除）。
class LinkTick extends LinkEvent {
  final int elapsedMs;

  const LinkTick(this.elapsedMs);
}

/// 使用提示；高亮一组当前可连的牌。
class LinkHint extends LinkEvent {
  const LinkHint();
}

/// 洗牌；参数按行优先给出剩余牌的类型，由宿主预检可解后传入。
class LinkShuffle extends LinkEvent {
  final List<int> types;

  const LinkShuffle(this.types);
}

/// 清除提示高亮；提示展示时长到点后由宿主发出。
class LinkClearHint extends LinkEvent {
  const LinkClearHint();
}

/// 盘面死局事件。
class LinkDeadlock extends LinkEvent {
  final String reason;

  const LinkDeadlock(this.reason);
}

/// 限时挑战达标后确认结算。
class LinkConfirmSettle extends LinkEvent {
  const LinkConfirmSettle();
}

/// 暂停与恢复：冻结计时与输入，不改变阶段枚举。
class LinkPause extends LinkEvent {
  const LinkPause();
}

class LinkResume extends LinkEvent {
  const LinkResume();
}
