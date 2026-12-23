part of 'link_game.dart';

// ignore_for_file: invalid_use_of_protected_member

/// 提示与洗牌道具：复用既有 item_type 的图标与两段式确认口径。
extension _LinkGameProps on LinkGameState {
  List<GameAction> get _propActions {
    return <GameAction>[
      GameAction(
        icon: itemIconFor('hint'),
        label: '提示',
        badge: '${_state.freeHintsLeft}',
        extraTag: '免',
        onPressed: _state.paused || _state.isTerminal ? null : _requestHint,
      ),
      GameAction(
        icon: itemIconFor('shuffle'),
        label: '洗牌',
        badge: '${_state.freeShufflesLeft}',
        extraTag: '免',
        onPressed: _state.paused || _state.isTerminal ? null : _requestShuffle,
      ),
    ];
  }

  void _requestHint() {
    final List<LinkPoint>? pair = solver.findAnyPair(_state.board);
    if (pair == null) {
      _showNoProp('当前没有可提示的配对');
      return;
    }
    if (_state.freeHintsLeft <= 0) {
      _showNoProp('提示次数已用完');
      return;
    }
    // 确认弹窗只做预检；引擎执行成功（状态归约）后才扣减次数。
    showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('使用提示？'),
        content: const Text('高亮一组可连的牌 2.5 秒，消耗一次免费提示。'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('确定'),
          ),
        ],
      ),
    ).then((bool? ok) {
      if (ok != true || !mounted || _finished) return;
      _apply(const LinkHint());
      _clearHintAfterDelay();
    });
  }

  void _requestShuffle() {
    if (_state.freeShufflesLeft <= 0) {
      _showNoProp('洗牌次数已用完');
      return;
    }
    final List<int> original = link_board.typesInRowMajor(_state.board);
    final List<int> trial = List<int>.from(original);
    List<int>? usable;
    for (int attempt = 0; attempt < 80; attempt++) {
      trial.shuffle(_rng);
      final LinkBoardData candidate =
          link_board.reassignTypes(_state.board, trial);
      if (solver.solvable(candidate)) {
        usable = link_board.typesInRowMajor(candidate);
        break;
      }
    }
    if (usable == null) {
      _showNoProp('洗牌后仍无可消除的组合');
      return;
    }
    // 预检通过后才进确认；确认执行成功才扣减次数。
    showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('使用洗牌？'),
        content: const Text('重排剩余牌的花色，锁定与迷雾状态不变。'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('确定'),
          ),
        ],
      ),
    ).then((bool? ok) {
      if (ok != true || !mounted || _finished) return;
      _apply(LinkShuffle(usable!));
    });
  }
}
