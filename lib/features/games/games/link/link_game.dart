/// 连连看宿主：配置解析、计时、输入与 GameShell 组装。
library;
import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../game_play_helpers.dart';
import '../../models/game_level_model.dart';
import '../../services/game_service.dart';
import '../../shared/game_shell.dart';
import '../../../../services/error_reporter.dart';
import 'link_board.dart' as link_board;
import 'link_config.dart';
import 'link_models.dart';
import 'link_painter.dart';
import 'link_solver.dart' as solver;
import 'link_state.dart';
import 'link_theme.dart';
import 'link_theme_sheet.dart';
import 'link_tile_art.dart';

part 'link_hud.dart';
part 'link_props.dart';
part 'link_sheets.dart';
part 'link_result.dart';

/// 连连看引擎：棋盘由单个 CustomPainter 绘制，路径在同一层叠加。
class LinkGame extends StatefulWidget {
  /// 结束回调；每局恰好触发一次。
  final void Function(GamePlayOutcome) onFinished;

  /// 当前关卡（config 含行列、花色、目标与道具次数）。
  final GameLevelModel level;

  /// 宿主重开回调；引擎内「重新开始」统一走这里上报放弃。
  final VoidCallback? onRestart;

  /// 可注入的确定性盘面；为空时由可解性求解器生成。
  final LinkBoardData? initialBoard;

  const LinkGame({
    super.key,
    required this.onFinished,
    required this.level,
    this.onRestart,
    this.initialBoard,
  });

  @override
  State<LinkGame> createState() => LinkGameState();
}

class LinkGameState extends State<LinkGame> with WidgetsBindingObserver {
  late LinkConfig _config;
  late final Random _rng;
  late LinkState _state;
  bool _shapeResolved = false;
  static const Duration _tickInterval = Duration(milliseconds: 250);

  final LinkTileArtCache _tileArt = LinkTileArtCache();
  String _themeKey = linkClassicThemeKey;
  bool _generationError = false;
  bool _finished = false;
  int _elapsedMs = 0;
  double _pathFade = 0;
  Timer? _tickTimer;
  Timer? _hintTimer;
  Timer? _pathFadeTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final Map<String, dynamic> raw = widget.level.config;
    String playKind = '';
    for (final mode
        in GameService.instance.cachedConfig.modesOf(widget.level.gameId)) {
      if (mode.id == widget.level.modeId) {
        playKind = mode.playKind;
        break;
      }
    }
    if (playKind.isEmpty && raw['play_kind'] is String) {
      playKind = raw['play_kind'] as String;
    }
    _config = parseLinkConfig(
      raw,
      playKind: playKind.isEmpty ? null : playKind,
    );
    final dynamic seed = raw['seed'];
    _rng = seed is num ? Random(seed.toInt()) : Random();
    final LinkBoardData? generated = widget.initialBoard ??
        solver.generateSolvableBoard(_config, _rng);
    if (generated == null) {
      _generationError = true;
      _state = LinkState.initial(
        config: _config,
        board: const <List<LinkTile?>>[],
      );
      ErrorReporter.reportMessage(
        '连连看盘面生成失败：${_config.rows}×${_config.cols} 重试耗尽或超时',
        module: 'games',
      );
      return;
    }
    _state = LinkState.initial(config: _config, board: generated);
    _tickTimer = Timer.periodic(_tickInterval, (Timer _) => _onTick());
    _themeKey = LinkThemeStore.instance.current.value;
    LinkThemeStore.instance.current.addListener(_onThemeChanged);
    unawaited(LinkThemeStore.instance.load());
  }

  /// 当前生效的棋盘排布（行、列）；首帧自适应后可能与关卡基准不同。
  List<int> get boardShape => <int>[_config.rows, _config.cols];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _preloadTileArt();
  }

  /// 图案预载须在 initState 完成后进行：异步 SVG 解码会经 context 访问
  /// Localizations 等继承组件，在 initState 内调用会被框架拒绝。
  void _preloadTileArt() {
    if (_generationError) return;
    _tileArt.preload(context, _config.types, themeKey: _themeKey).then((_) {
      if (mounted) setState(() {});
    });
  }

  /// 玩家换主题时只换图案：状态机、计时与道具次数一个都不动。
  void _onThemeChanged() {
    if (!mounted || _generationError) return;
    final String next = LinkThemeStore.instance.current.value;
    if (next == _themeKey) return;
    setState(() => _themeKey = next);
    _preloadTileArt();
  }

  void _onTick() {
    if (_finished || _state.paused) return;
    _elapsedMs += _tickInterval.inMilliseconds;
    _apply(LinkTick(_elapsedMs));
  }

  /// 唯一的入口：事件归约 → 重建状态 → 终态收口。
  void _apply(LinkEvent event) {
    if (_finished || _generationError) return;
    final LinkState next = _state.reduce(event);
    if (identical(next, _state)) return;
    final bool pathAppeared =
        next.lastPath != _state.lastPath && next.lastPath != null;
    setState(() {
      _state = next;
      if (pathAppeared) _pathFade = 1;
    });
    if (pathAppeared) _startPathFade();
    if (next.isTerminal) _finish();
  }

  /// 连线仅在表现层淡出，核心状态机不感知表现计时。
  void _startPathFade() {
    _pathFadeTimer?.cancel();
    _pathFadeTimer = Timer.periodic(const Duration(milliseconds: 50), (Timer timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final double next = _pathFade <= 0.2 ? 0.0 : _pathFade - 0.2;
      setState(() => _pathFade = next);
      if (next <= 0) timer.cancel();
    });
  }

  void _onTap(TapDownDetails details, LinkCellGeometry geometry) {
    if (_finished || _generationError || _state.paused) return;
    final LinkPoint? cell = linkCellAt(
      details.localPosition,
      geometry,
      _config.rows,
      _config.cols,
    );
    if (cell == null) return;
    final LinkPoint? selectedBefore = _state.selected;
    final int movesBefore = _state.moves;
    _apply(LinkSelect(cell));
    if (_state.selected != selectedBefore && !_finished && !_state.isTerminal) {
      HapticFeedback.selectionClick();
    }
    if (_finished || _state.isTerminal) return;
    if (_state.moves > movesBefore &&
        !solver.hasAnyLinkablePair(_state.board)) {
      _showStalemate();
    }
  }

  void _pauseBySystem() {
    if (_finished || _state.paused) return;
    _apply(const LinkPause());
  }

  void _resumeBySystem() {
    if (_finished || !_state.paused) return;
    _apply(const LinkResume());
  }

  void _clearHintAfterDelay() {
    _hintTimer?.cancel();
    _hintTimer = Timer(const Duration(milliseconds: 2500), () {
      if (!mounted || _finished) return;
      _apply(const LinkClearHint());
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    LinkThemeStore.instance.current.removeListener(_onThemeChanged);
    _tickTimer?.cancel();
    _hintTimer?.cancel();
    _pathFadeTimer?.cancel();
    _tileArt.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _pauseBySystem();
    } else if (state == AppLifecycleState.resumed) {
      _resumeBySystem();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_generationError) return _buildGenerationError();
    return GameShell(
      statusItems: _statusItems,
      hint: _hintText,
      content: _buildBoard(),
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      propActions: _propActions,
      propPlaceholder: '',
      actions: _actions,
    );
  }

  Widget _buildGenerationError() {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Text('盘面生成失败，请重新开始或更换关卡'),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: widget.onRestart,
              child: const Text('重新开始'),
            ),
          ],
        ),
      ),
    );
  }

  /// 首帧拿到真实棋盘容器后，按容器宽高比确定最接近正方形的排布。
  /// 仅对 60 对关卡生效，且开局未操作时才切换，保证对局中盘面稳定。
  void _resolveBoardShape(Size size) {
    if (_shapeResolved || _generationError || widget.initialBoard != null) return;
    _shapeResolved = true;
    if (_config.pairs != 60 || _elapsedMs > 0 || _state.moves > 0) return;
    final List<int> best = linkBoardShape(size, _config.rows, _config.cols);
    if (best[0] == _config.rows && best[1] == _config.cols) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _elapsedMs > 0 || _state.moves > 0) return;
      final LinkConfig nextConfig =
          _config.copyWith(rows: best[0], cols: best[1]);
      final LinkBoardData? generated =
          solver.generateSolvableBoard(nextConfig, _rng);
      if (generated == null) return;
      setState(() {
        _config = nextConfig;
        _state = LinkState.initial(config: nextConfig, board: generated);
      });
    });
  }

  Widget _buildBoard() {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final Size size = Size(constraints.maxWidth, constraints.maxHeight);
        _resolveBoardShape(size);
        final LinkCellGeometry geometry =
            linkGeometry(size, _config.rows, _config.cols);
        final ColorScheme colors = Theme.of(context).colorScheme;
        return SizedBox(
          width: size.width,
          height: size.height,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (TapDownDetails details) => _onTap(details, geometry),
            child: CustomPaint(
              painter: LinkBoardPainter(
                state: _state,
                geometry: geometry,
                tileArt: _tileArt,
                boardBackground: colors.surfaceContainerHighest,
                boardBorder: colors.outlineVariant,
                pathFade: _pathFade,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// 棋盘几何：有牌区居中，外圈路径只在视觉上占用细边。
class LinkCellGeometry {
  final double cellWidth;
  final double cellHeight;
  final Offset origin;

  const LinkCellGeometry(this.cellWidth, this.cellHeight, this.origin);
}

/// 外圈在视觉上占用的格宽：判定仍用完整一格网格，绘制只留细边。
const double kLinkOuterVisualCells = 0.20;

/// 双向最大拉伸倍率：按容器宽高比微调牌卡比例，优先接近正方形；
/// 图案始终按 1:1 居中绘制，不被拉伸变形。
const double kLinkMaxTileAspect = 1.15;

/// 保持 60 对不变的候选排布（行×列）：按容器宽高比选牌卡面积最大者，
/// 即填充最充分且最接近正方形的一档；非 60 对关卡保持原排布。
List<int> linkBoardShape(Size size, int baseRows, int baseCols) {
  const List<List<int>> candidates = <List<int>>[
    <int>[15, 8],
    <int>[12, 10],
    <int>[10, 12],
  ];
  if (baseRows * baseCols != 120) return <int>[baseRows, baseCols];
  List<int> best = candidates.first;
  double bestArea = -1;
  for (final List<int> shape in candidates) {
    final LinkCellGeometry geometry =
        linkGeometry(size, shape[0], shape[1]);
    final double area = geometry.cellWidth * geometry.cellHeight;
    if (area > bestArea) {
      bestArea = area;
      best = shape;
    }
  }
  return best;
}

LinkCellGeometry linkGeometry(Size size, int rows, int cols) {
  const double span = 2 * kLinkOuterVisualCells;
  final double idealWidth = size.width / (cols + span);
  final double idealHeight = size.height / (rows + span);
  final double aspect = (idealHeight / idealWidth)
      .clamp(1.0 / kLinkMaxTileAspect, kLinkMaxTileAspect)
      .toDouble();
  final double cellWidth = min(idealWidth, idealHeight / aspect).toDouble();
  final double cellHeight = cellWidth * aspect;
  return LinkCellGeometry(
    cellWidth,
    cellHeight,
    Offset(
      (size.width - cellWidth * cols) / 2,
      (size.height - cellHeight * rows) / 2,
    ),
  );
}

/// 局部坐标 → 有牌区格子；落在空白外圈返回 null。
LinkPoint? linkCellAt(
  Offset local,
  LinkCellGeometry geometry,
  int rows,
  int cols,
) {
  final int col = ((local.dx - geometry.origin.dx) / geometry.cellWidth).floor();
  final int row = ((local.dy - geometry.origin.dy) / geometry.cellHeight).floor();
  if (row < 0 || row >= rows || col < 0 || col >= cols) return null;
  return LinkPoint(row, col);
}
