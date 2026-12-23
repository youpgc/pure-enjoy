part of 'link_game.dart';

// ignore_for_file: invalid_use_of_protected_member

/// 对局内弹窗：重开确认、死局处置与道具不可用提示。
extension _LinkGameSheets on LinkGameState {
  /// 对局内换主题：弹窗选择，图案即时重绘，关卡进度与计时保持原样。
  void _showLinkThemePicker() {
    showLinkThemePicker(context: context, current: _themeKey);
  }

  void _showRestartConfirm() {
    showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('重新开始本局？'),
        content: const Text('当前进度会被放弃，本局不获得积分奖励。'),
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
      if (ok != true || !mounted) return;
      widget.onRestart?.call();
    });
  }

  void _showStalemate() {
    showDialog<String>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('盘面已无可消除的组合'),
        content: const Text('可以洗牌继续，或放弃本局。'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop('giveup'),
            child: const Text('放弃对局'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop('shop'),
            child: const Text('道具商城'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop('shuffle'),
            child: const Text('洗牌'),
          ),
        ],
      ),
    ).then((String? choice) {
      if (!mounted || _finished || choice == null) return;
      if (choice == 'shuffle') {
        _requestShuffle();
      } else if (choice == 'shop') {
        _showNoProp('道具商城未在本演示中开放');
      } else if (choice == 'giveup') {
        _finish(
          cleared: false,
          reason: '盘面已无可消除的组合',
        );
      }
    });
  }

  void _showNoProp(String message) {
    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('暂时无法使用'),
        content: Text(message),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('知道了'),
          ),
        ],
      ),
    );
  }
}
