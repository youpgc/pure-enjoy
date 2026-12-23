part of 'link_game.dart';

// ignore_for_file: invalid_use_of_protected_member

/// 结算协议：只在此处把核心状态转成 GamePlayOutcome。
extension _LinkGameResult on LinkGameState {
  void _finish({bool? cleared, String? reason}) {
    if (_finished) return;
    _finished = true;
    _tickTimer?.cancel();
    _tickTimer = null;
    _hintTimer?.cancel();
    _hintTimer = null;
    final bool isCleared = cleared ?? (_state.phase == LinkPhase.won);
    final String? failReason = reason ??
        (isCleared ? null : (_state.failReason ?? '对局结束'));
    final Map<String, num> values = <String, num>{
      'score': _state.score,
      'duration_ms': _state.elapsedMs,
      'moves': _state.moves,
      'max_combo': _state.maxCombo,
      'hints_used': _state.hintsUsed,
      'shuffles_used': _state.shufflesUsed,
    };
    widget.onFinished(
      GamePlayOutcome(
        cleared: isCleared,
        reason: failReason,
        values: values,
        durationMs: _state.elapsedMs,
      ),
    );
  }
}
