/// 连连看状态机：纯数据归约，终态后所有事件均不改变盘面。
library;
import 'dart:math';

import 'link_board.dart' as link_board;
import 'link_models.dart';
import 'link_path.dart' as link_path;
import 'link_scoring.dart' as scoring;
import 'link_solver.dart' as solver;

class LinkState {
  final LinkConfig config;
  final LinkBoardData board;
  final LinkPhase phase;
  final bool paused;
  final LinkPoint? selected;
  final List<LinkPoint>? lastPath;
  final List<LinkPoint>? hintPair;
  final int score;
  final int moves;
  final int combo;
  final int maxCombo;
  final int elapsedMs;
  final int lastMatchAt;
  final int hintsUsed;
  final int shufflesUsed;
  final int freeHintsLeft;
  final int freeShufflesLeft;
  final String? failReason;

  const LinkState({
    required this.config,
    required this.board,
    required this.phase,
    required this.paused,
    required this.selected,
    required this.lastPath,
    required this.hintPair,
    required this.score,
    required this.moves,
    required this.combo,
    required this.maxCombo,
    required this.elapsedMs,
    required this.lastMatchAt,
    required this.hintsUsed,
    required this.shufflesUsed,
    required this.freeHintsLeft,
    required this.freeShufflesLeft,
    required this.failReason,
  });

  /// 新开一局：所有可变字段回到初始值，免费道具次数来自关卡配置。
  factory LinkState.initial({
    required LinkConfig config,
    required LinkBoardData board,
  }) {
    return LinkState(
      config: config,
      board: board,
      phase: LinkPhase.ready,
      paused: false,
      selected: null,
      lastPath: null,
      hintPair: null,
      score: 0,
      moves: 0,
      combo: 0,
      maxCombo: 0,
      elapsedMs: 0,
      lastMatchAt: -1,
      hintsUsed: 0,
      shufflesUsed: 0,
      freeHintsLeft: config.maxHints,
      freeShufflesLeft: config.maxShuffles,
      failReason: null,
    );
  }

  bool get isTerminal => phase == LinkPhase.won || phase == LinkPhase.lost;

  int get remainingPairs => link_board.pairsLeft(board);

  /// 确认结算钮仅在限时挑战达标态出现；自由模式清空即自动结算。
  bool get canConfirmSettle =>
      config.goal == LinkGoal.score && phase == LinkPhase.goalReached;

  LinkState _copy({
    LinkBoardData? board,
    LinkPhase? phase,
    bool? paused,
    LinkPoint? selected,
    bool resetSelected = false,
    List<LinkPoint>? lastPath,
    bool resetLastPath = false,
    List<LinkPoint>? hintPair,
    bool resetHintPair = false,
    int? score,
    int? moves,
    int? combo,
    int? maxCombo,
    int? elapsedMs,
    int? lastMatchAt,
    int? hintsUsed,
    int? shufflesUsed,
    int? freeHintsLeft,
    int? freeShufflesLeft,
    String? failReason,
    bool resetFailReason = false,
  }) {
    return LinkState(
      config: config,
      board: board ?? this.board,
      phase: phase ?? this.phase,
      paused: paused ?? this.paused,
      selected: resetSelected ? null : (selected ?? this.selected),
      lastPath: resetLastPath ? null : (lastPath ?? this.lastPath),
      hintPair: resetHintPair ? null : (hintPair ?? this.hintPair),
      score: score ?? this.score,
      moves: moves ?? this.moves,
      combo: combo ?? this.combo,
      maxCombo: maxCombo ?? this.maxCombo,
      elapsedMs: elapsedMs ?? this.elapsedMs,
      lastMatchAt: lastMatchAt ?? this.lastMatchAt,
      hintsUsed: hintsUsed ?? this.hintsUsed,
      shufflesUsed: shufflesUsed ?? this.shufflesUsed,
      freeHintsLeft: freeHintsLeft ?? this.freeHintsLeft,
      freeShufflesLeft: freeShufflesLeft ?? this.freeShufflesLeft,
      failReason: resetFailReason ? null : (failReason ?? this.failReason),
    );
  }

  /// 把输入事件归约为新状态；终态是吸收态。
  LinkState reduce(LinkEvent event) {
    if (isTerminal) return this;
    if (event is LinkPause) return _copy(paused: true);
    if (event is LinkResume) return _copy(paused: false);
    if (paused) return this;
    if (event is LinkTick) return _onTick(event.elapsedMs);
    if (event is LinkSelect) return _onSelect(event.cell);
    if (event is LinkHint) return _onHint();
    if (event is LinkClearHint) return _copy(resetHintPair: true);
    if (event is LinkShuffle) return _onShuffle(event.types);
    if (event is LinkDeadlock) {
      return _copy(
        phase: LinkPhase.lost,
        failReason: event.reason,
        resetSelected: true,
        resetHintPair: true,
        resetLastPath: true,
      );
    }
    if (event is LinkConfirmSettle) {
      if (!canConfirmSettle) return this;
      final int bonus = config.hasTimeBonus
          ? scoring.timeBonus(config.timeLimit * 1000 - elapsedMs)
          : 0;
      return _copy(
        phase: LinkPhase.won,
        score: score + bonus,
        resetSelected: true,
        resetHintPair: true,
        resetLastPath: true,
      );
    }
    return this;
  }

  LinkState _onTick(int elapsedMs) {
    final int value = max(0, elapsedMs);
    if (!config.hasTimeLimit) return _copy(elapsedMs: value);
    final int remainingMs = config.timeLimit * 1000 - value;
    if (remainingMs > 0) return _copy(elapsedMs: value);
    if (phase == LinkPhase.goalReached && config.goal == LinkGoal.score) {
      return _copy(
        elapsedMs: value,
        phase: LinkPhase.won,
        resetSelected: true,
        resetHintPair: true,
        resetLastPath: true,
      );
    }
    return _copy(
      elapsedMs: value,
      phase: LinkPhase.lost,
      failReason: '时间已到',
      resetSelected: true,
      resetHintPair: true,
      resetLastPath: true,
    );
  }

  LinkState _onSelect(LinkPoint cell) {
    if (!link_board.inBoard(board, cell)) return this;
    final LinkTile? tile = link_board.tileAt(board, cell);
    if (tile == null || tile.locked) return this;
    final LinkState base = phase == LinkPhase.ready
        ? _copy(phase: LinkPhase.playing)
        : this;
    final LinkPoint? selected = base.selected;
    if (selected == null) {
      return base._copy(selected: cell, resetHintPair: true);
    }
    if (selected == cell) return base._copy(resetSelected: true);
    final LinkTile? first = link_board.tileAt(base.board, selected);
    if (first == null) return base._copy(selected: cell);
    if (first.type != tile.type) {
      return base._copy(selected: cell, resetHintPair: true);
    }
    final List<LinkPoint>? route =
        link_path.findLinkPath(base.board, selected, cell);
    if (route == null) {
      return base._copy(selected: cell, resetHintPair: true);
    }

    final LinkBoardData working =
        link_board.cloneBoard(base.board);
    link_board.removeAt(working, selected);
    link_board.removeAt(working, cell);
    link_board.revealNeighbors(working, selected);
    link_board.revealNeighbors(working, cell);

    final int nextCombo = scoring.nextCombo(
      combo: base.combo,
      elapsedMs: base.elapsedMs,
      lastMatchAt: base.lastMatchAt,
      comboWindowMs: config.comboWindowMs,
    );
    final int remaining = link_board.pairsLeft(working);
    int gain = scoring.matchGain(base.combo);
    if (remaining == 0 && config.hasTimeBonus) {
      gain += scoring.timeBonus(config.timeLimit * 1000 - base.elapsedMs);
    }
    final int nextMoves = base.moves + 1;

    LinkPhase nextPhase = base.phase;
    String? reason;
    if (remaining == 0) {
      nextPhase = LinkPhase.won;
    } else if (config.goal == LinkGoal.moves &&
        config.maxMoves > 0 &&
        nextMoves >= config.maxMoves) {
      nextPhase = LinkPhase.lost;
      reason = '步数已用完';
    } else if (config.goal == LinkGoal.score &&
        config.goalScore > 0 &&
        base.phase != LinkPhase.goalReached &&
        base.score + gain >= config.goalScore) {
      // 达标只置位一次，续玩刷分不重算达标态。
      nextPhase = LinkPhase.goalReached;
    }

    return base._copy(
      board: working,
      resetSelected: true,
      lastPath: route,
      resetHintPair: true,
      score: base.score + gain,
      moves: nextMoves,
      combo: nextCombo,
      maxCombo: max(base.maxCombo, nextCombo),
      lastMatchAt: base.elapsedMs,
      phase: nextPhase,
      failReason: reason,
      resetFailReason: reason == null,
    );
  }

  LinkState _onHint() {
    final List<LinkPoint>? pair = solver.findAnyPair(board);
    if (pair == null) return this;
    return _copy(
      hintsUsed: hintsUsed + 1,
      freeHintsLeft: max(0, freeHintsLeft - 1),
      hintPair: pair,
    );
  }

  LinkState _onShuffle(List<int> types) {
    return _copy(
      board: link_board.reassignTypes(board, types),
      shufflesUsed: shufflesUsed + 1,
      freeShufflesLeft: max(0, freeShufflesLeft - 1),
      resetSelected: true,
      resetHintPair: true,
      resetLastPath: true,
    );
  }
}
