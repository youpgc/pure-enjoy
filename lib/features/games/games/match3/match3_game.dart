library match3_game;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import 'package:pure_enjoy/core/theme/app_theme.dart';
import 'package:pure_enjoy/core/widgets/widgets.dart';
import '../../../../services/error_reporter.dart';
import '../../game_play_helpers.dart';
import '../../game_item_shop_screen.dart';
import '../../models/game_level_model.dart';
import '../../models/game_model.dart';
import '../../models/match3_mode.dart';
import '../../models/game_item_model.dart';
import '../../services/game_item_service.dart';
import '../../services/game_service.dart';
import '../../shared/game_shell.dart';
import 'match3_flame_game.dart';
import 'match3_props.dart';

import 'goal_banner.dart';
import 'match3_objective.dart';

part 'match3_game_props.dart';

/// 消消乐 Flutter 承载组件。
///
/// 布局遵循「按钮与视图分离」：信息条在**上方独立容器**、盘面独占中间容器、
/// 控制按钮统一在**底部控制栏**，任何控件都不再叠加覆盖在盘面之上。
/// 关卡目标由 [Match3Objective] 按 6 种模式驱动。
class Match3Game extends StatefulWidget {
  /// 结束回调
  final void Function(GamePlayOutcome) onFinished;

  /// 所属游戏（道具商城跳转、道具目录 game_code 来源）
  final GameModel game;

  /// 关卡（读取 config 的 mode/steps/goal 等决定模式与目标；为 null 用默认）
  final GameLevelModel? level;

  /// 请求重开本局（由外层承载页重建游戏实例）
  final VoidCallback? onRestart;

  const Match3Game({
    super.key,
    required this.onFinished,
    required this.game,
    this.level,
    this.onRestart,
  });

  @override
  State<Match3Game> createState() => _Match3GameState();
}

class _Match3GameState extends State<Match3Game> with WidgetsBindingObserver {
  late final ValueNotifier<int> _hudTick;
  late final Match3Objective _objective;
  late final Match3FlameGame _game;
  late final Match3Mode _mode;

  /// 限时模式加时卡道具状态（免费额度 + 购买库存）
  GameItemModel? _addTimeItem;
  int _addTimeFree = 0;
  int _addTimeOwned = 0;

  /// 通用道具域（洗牌/破坏/提示/强制交换/魔法棒/加步卡），**数据驱动**：
  /// game_items.enabled 控制是否存在（后台可测），level.config.propUnlock
  /// 控制关卡解锁（{item_type: 解锁关号}，未配置 = 允许）。
  final Match3Props _props = Match3Props(<String>[
    'shuffle',
    'hammer',
    'hint',
    'force_swap',
    'magic_wand',
    'add_steps',
  ]);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this); // 切后台暂停 Flame 引擎
    final cfg = widget.level?.config ?? const <String, dynamic>{};
    final levelNo = widget.level?.levelNo ?? 0;
    final rows = (cfg['rows'] as num?)?.toInt() ?? 8;
    final cols = (cfg['cols'] as num?)?.toInt() ?? 8;
    // 优先按关卡 mode_id → game_modes.play_kind 解析引擎行为（v2 唯一真相源）；
    // play_kind 缺失时回落 config 语义键 / level_no 百位兜底。
    // 自由模式（真相源 §21）例外：档位即玩法——config.mode（score/clear/
    // collect/obstacle/boss）优先，free 行 play_kind 不参与（否则锁死计分）。
    String? playKind;
    final lvl = widget.level;
    if (lvl != null && lvl.modeId.isNotEmpty) {
      final mode = GameService.instance.cachedConfig.modes
          .where((m) => m.id == lvl.modeId)
          .firstOrNull;
      playKind = mode?.playKind;
    }
    if (lvl != null && lvl.isFreeModeLevel && cfg['mode'] is String) {
      playKind = null;
    }
    _mode = resolveMatch3Mode(
      config: cfg,
      levelNo: levelNo,
      playKind: playKind,
    );
    _objective = Match3Objective.fromConfig(
      cfg,
      levelNo,
      rows: rows,
      cols: cols,
      mode: _mode,
    );
    _hudTick = ValueNotifier<int>(0);
    _game = Match3FlameGame(
      onFinished: widget.onFinished,
      objective: _objective,
      hudTick: _hudTick,
      rows: rows,
      cols: cols,
      // 方块类型数：难度配置项（config['types']，3..6），决定单局渲染几种糖果
      typeCount: (cfg['types'] is num ? (cfg['types'] as num).toInt() : 6),
      // 自由模式（真相源 §21）：延迟结算——达标后可继续游玩，结算钮点亮后手动落袋
      freeMode: widget.level?.isFreeModeLevel ?? false,
    );
    if (_mode == Match3Mode.timed) _loadAddTime();
    // 道具商城（数据驱动）：死局处理器常驻注入；道具目录由
    // game_items.enabled 控制是否生效（后台可测），propUnlock 控制关卡解锁
    _game.stalemateHandler = _handleStalemate;
    _game.onPropStateChanged = () {
      if (mounted) setState(() {});
    };
    // 两段式道具执行成功才真正扣减（确认弹窗仅预检，闭环防「未执行先扣券」）
    _game.onPropExecuted = (itemType) async {
      final s = _props.slot(itemType);
      if (s == null) return;
      await _props.consume(s);
      if (mounted) setState(() {});
    };
    _loadMatchProps();
  }

  /// 限时模式开局：载入 add_time 道具，先免费用 free_per_game 次，再消耗购买库存。
  Future<void> _loadAddTime() async {
    try {
      final items = await GameItemService.instance
          .fetchItems(gameCode: 'match3', mode: 'timed');
      final item =
          items.where((it) => it.itemType == 'add_time').firstOrNull;
      if (item == null) return;
      final inv = await GameItemService.instance.fetchInventory();
      final owned = inv[item.id] ?? 0;
      final free = item.freePerGame;
      final limit = item.perGameLimit;
      final purchasedBudget = (limit - free).clamp(0, limit);
      if (mounted) {
        setState(() {
          _addTimeItem = item;
          _addTimeFree = free;
          _addTimeOwned = owned < purchasedBudget ? owned : purchasedBudget;
        });
      }
    } catch (e, st) {
      // 载入失败不影响对局
      ErrorReporter.report(e, st, module: 'games', level: 'warning');
    }
  }

  /// 重新开始前二次确认，避免误触丢失当前进度（与 g2048「新游戏」同口径）。
  Future<void> _confirmRestart() async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('放弃当前对局？'),
        content: const Text('点击「重新开始」将放弃当前进度（步数与得分不保留），确定要重新开始吗？'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('放弃并重新开始'),
          ),
        ],
      ),
    );
    if (sure == true) widget.onRestart?.call();
  }

  /// 使用加时卡前弹窗确认（免费次数或购买库存均先确认，避免误触消耗）。
  Future<void> _confirmAddTime() async {
    if (_addTimeItem == null) return;
    if (_addTimeFree <= 0 && _addTimeOwned <= 0) return;
    final useFree = _addTimeFree > 0;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: PropIcon(
          icon: Icons.timer_outlined,
          iconAsset: _addTimeItem?.icon,
        ),
        title: const Text('使用加时卡？'),
        content: Text(
          useFree
              ? '确定要使用「加时卡」吗？将消耗 1 次免费次数（剩余 $_addTimeFree 次），使用后本局 +15 秒，不可撤销。'
              : '确定要使用「加时卡」吗？将消耗 1 张道具卡（库存剩余 $_addTimeOwned 张），使用后本局 +15 秒，不可撤销。',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('确定使用'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await _useAddTime();
    }
  }

  /// 使用加时卡：先免费用完再消耗库存，成功后本局加时 15 秒。
  Future<void> _useAddTime() async {
    if (_addTimeItem == null) return;
    if (_addTimeFree <= 0 && _addTimeOwned <= 0) return;
    if (_addTimeFree > 0) {
      _addTimeFree -= 1;
    } else {
      final ok = await GameItemService.instance.consumeItem(_addTimeItem!.id);
      if (!ok) {
        if (mounted) setState(() => _addTimeOwned = 0);
        return;
      }
      _addTimeOwned -= 1;
    }
    _game.addTime(15);
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _hudTick.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    // 切后台主动暂停（2026-10-12）：限时倒计时由 update(dt) 每帧扣减，
    // 不暂停则回前台首帧 dt 携带整个后台时长、倒计时一次性流逝（引擎
    // 游戏循环停摆期间 Ticker 时间戳仍在累计）；恢复自动续跑（回合制
    // 无续玩障碍，与俄罗斯方块的主动恢复口径不同）
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _game.pauseEngine();
    } else if (state == AppLifecycleState.resumed) {
      // 乱斗手动暂停中不恢复：观察者 resumeEngine 会穿透用户暂停，
      // 恢复由「继续游戏」按钮负责
      if (!_game.userPaused) _game.resumeEngine();
    }
  }

  /// 顶部横幅：Boss 血条 / 收集与破冰的「目标达成条件」chips
  Widget? _buildBanner() {
    if (_mode == Match3Mode.collect || _mode == Match3Mode.obstacle) {
      return Match3GoalBanner(objective: _objective);
    }
    if (_mode != Match3Mode.boss && _mode != Match3Mode.brawl) return null;
    final ratio = _objective.bossHp <= 0
        ? 0.0
        : (_objective.bossLeft / _objective.bossHp).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: <Widget>[
          Icon(_mode.icon, size: 20, color: _mode.color),
          const SizedBox(width: 8),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 10,
                backgroundColor: AppTheme.neutral300,
                // 血量条按国内涨红跌绿之外的通用语义：血量用红色
                valueColor:
                    const AlwaysStoppedAnimation<Color>(AppTheme.error),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text('${_objective.bossLeft}',
              style: const TextStyle(
                  fontSize: 12, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  /// 乱斗暂停钮：弹「对局已暂停」弹窗，引擎 update 停转 +
  /// 交互锁，点「继续游戏」恢复（继续器与恢复原子化，防双击状态错位）。
  Future<void> _togglePause() async {
    if (_game.isOver || _game.userPaused) return;
    _game.setUserPaused(true);
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('对局已暂停'),
        content: const Text('Boss 回血与障碍自增已同时暂停，随时继续挑战。'),
        actions: <Widget>[
          TextButton(
            onPressed: () {
              _game.setUserPaused(false);
              Navigator.of(ctx).pop();
            },
            child: const Text('继续游戏'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: _hudTick,
      builder: (_, __, ___) {
        final stats = _objective.stats();
        // 目标糖果不再放 HUD 状态栏：收集/破冰的「目标达成条件」统一在
        // 游戏容器内上方 banner 展示（图标×N、居中、实时减少）
        return GameShell(
          statusItems: stats
              .map(
                (s) => GameStatusItem(
                  label: s.label,
                  value: s.value,
                  // 各标识语义色（objective 定义）；告急时优先红色
                  valueColor: s.alert
                      ? AppTheme.error
                      : s.color,
                ),
              )
              .toList(),
          
          hint: _objective.hint,
          actions: <GameAction>[
            // 自由/乱斗模式：重新开始移至最左侧
            if (_game.freeMode)
              GameAction(
                icon: Icons.refresh,
                label: '重新开始',
                primary: true,
                onPressed: widget.onRestart == null ? null : _confirmRestart,
              ),
            // 自由模式：确认结算钮——达标（goalReached）后点亮，点击按当前
            // 成绩提前落袋；未达标置灰。乱斗无续玩逻辑，不展示此钮。
            // _hudTick 驱动重建：引擎置 goalReached 后 notifyHud 即刷新本钮。
            if (_game.freeMode && _mode != Match3Mode.brawl)
              GameAction(
                icon: Icons.check_circle,
                label: '确认结算',
                primary: _game.goalReached,
                onPressed: (_game.goalReached && !_game.isOver)
                    ? () => _game.confirmSettle()
                    : null,
              ),
            // 乱斗：暂停钮仅乱斗模式展示
            if (_mode == Match3Mode.brawl)
              GameAction(
                icon: Icons.pause_rounded,
                label: '暂停',
                onPressed: (_game.isOver || _game.userPaused)
                    ? null
                    : _togglePause,
              ),
            if (_mode == Match3Mode.timed && _addTimeItem != null)
              GameAction(
                icon: Icons.timer_outlined,
                // 定版图标走 game_items.icon 口子（与道具栏一致，后台可配）
                iconAsset: (_addTimeItem!.icon != null && _addTimeItem!.icon!.isNotEmpty)
                    ? _addTimeItem!.icon
                    : null,
                label: '加时卡',
                badge: '${_addTimeFree + _addTimeOwned}',
                extraTag: _addTimeFree > 0 ? '免$_addTimeFree' : null,
                onPressed: (_addTimeFree + _addTimeOwned) > 0
                    ? () {
                        _confirmAddTime();
                      }
                    : null,
              ),
            // 自由/乱斗模式重开钮已前置到最左，此处仅常规模式展示
            if (!_game.freeMode)
              GameAction(
                icon: Icons.refresh,
                label: '重新开始',
                primary: true,
                onPressed: widget.onRestart == null ? null : _confirmRestart,
              ),
          ],
          // 道具栏：独立一行，渲染于主控制栏（重新开始）上方；
          // 渲染与否由 game_items.enabled + level.config.propUnlock 数据驱动
          propActions: _buildPropActions(),
          content: LayoutBuilder(
            builder: (ctx, constraints) {
              // 画布铺满内容区，正方形网格在内部居中，深色底板自然填满上下留白。
              // 目标达成条件横幅（收集/破冰）置于同一 ClipRRect 深色圆角容器内
              // 顶端——与棋盘一体，消除两个模块间的白色裁剪裸露（2026-09-07）。
              final banner = _buildBanner();
              return SizedBox(
                width: constraints.maxWidth,
                height: constraints.maxHeight,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Column(
                    children: <Widget>[
                      if (banner != null) banner,
                      Expanded(child: GameWidget(game: _game)),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
