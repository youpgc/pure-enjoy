part of 'link_game.dart';

// ignore_for_file: invalid_use_of_protected_member

/// 顶部信息条与底部控制栏：只读核心状态，不反向写核心。
extension _LinkGameHud on LinkGameState {
  int get _remainingSeconds =>
      max(0, _config.timeLimit - _state.elapsedMs ~/ 1000);

  String _formatRemaining(int totalSeconds) {
    final int minutes = totalSeconds ~/ 60;
    final int seconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  List<Widget> get _statusItems {
    return <Widget>[
      GameStatusItem(label: '剩余对数', value: '${_state.remainingPairs}'),
      if (_config.hasTimeLimit)
        GameStatusItem(
          label: '剩余时间',
          value: _formatRemaining(_remainingSeconds),
          valueColor: _remainingSeconds <= 10
              ? const Color(0xFFE53935)
              : null,
        ),
      GameStatusItem(label: '得分', value: '${_state.score}'),
      GameStatusItem(label: '连击', value: '${_state.combo}'),
      if (_config.goal == LinkGoal.moves)
        GameStatusItem(
          label: '剩余步数',
          value: '${max(0, _config.maxMoves - _state.moves)}',
        ),
      if (_config.goal == LinkGoal.score)
        GameStatusItem(label: '目标', value: '${_config.goalScore}'),
    ];
  }

  String get _hintText {
    switch (_config.goal) {
      case LinkGoal.score:
        return '限时挑战：达到目标分可续玩刷分，点确认结算落袋';
      case LinkGoal.moves:
        return '限步挑战：在步数用完前清空全部配对';
      case LinkGoal.clear:
        return '点选两张相同花色，用不超过两次转折的通路连起来';
    }
  }

  List<GameAction> get _actions {
    return <GameAction>[
      GameAction(
        icon: Icons.palette_outlined,
        label: '换主题',
        onPressed: _showLinkThemePicker,
      ),
      GameAction(
        icon: Icons.restart_alt,
        label: '重新开始',
        onPressed: _showRestartConfirm,
      ),
      if (_state.canConfirmSettle)
        GameAction(
          icon: Icons.check_circle_outline,
          label: '确认结算',
          primary: true,
          onPressed: () => _apply(const LinkConfirmSettle()),
        ),
      GameAction(
        icon: _state.paused ? Icons.play_arrow : Icons.pause,
        label: _state.paused ? '继续' : '暂停',
        onPressed: _state.isTerminal
            ? null
            : () {
                if (_state.paused) {
                  _resumeBySystem();
                } else {
                  _pauseBySystem();
                }
              },
      ),
    ];
  }
}
