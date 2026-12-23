/// 花色 SVG 图案加载与缓存：按（主题, 类型）编译一次 vector_graphics Picture，供棋盘单画布复用。
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../services/error_reporter.dart';
import 'link_theme.dart';

/// 每组主题的图案上限与 1-based 命名路径。
const int linkTileCount = 12;

/// 经典主题沿用原目录，其余主题走各自题材目录；缺失资产由中性牌底兜底。
String linkTileAssetPath(String themeKey, int type) {
  final String file =
      'tile_${(type + 1).toString().padLeft(2, '0')}.svg';
  if (themeKey == linkClassicThemeKey) {
    return 'assets/games/link/tiles/$file';
  }
  return 'assets/games/link/themes/$themeKey/$file';
}

/// 每种图案只解析一次；切换主题时释放旧图案并重新预载，棋盘按 revision 重绘。
class LinkTileArtCache {
  final List<PictureInfo?> _pictures =
      List<PictureInfo?>.filled(linkTileCount, null);
  final Set<int> _pending = <int>{};
  final Set<int> _failed = <int>{};
  bool _disposed = false;

  /// 异步加载代次；切换或销毁时自增，旧代次的解码结果直接丢弃。
  int _generation = 0;
  String _themeKey = linkClassicThemeKey;

  /// 每载入一张图案或切换一次主题自增，供 CustomPainter 判断是否需要重绘。
  int revision = 0;

  String get themeKey => _themeKey;

  /// 当前主题是否存在载入失败的花色；失败时棋盘绘制中性牌底并上报错误。
  bool get hasFailure => _failed.isNotEmpty;

  PictureInfo? pictureOf(int type) {
    if (type < 0 || type >= linkTileCount) return null;
    return _pictures[type];
  }

  /// 按主题与 config.types 取前 N 张（1-based tile_01..tile_N）。
  ///
  /// 传入新主题时先释放旧图案、清空待载集合并自增 revision；未传则沿用当前主题。
  Future<void> preload(
    BuildContext context,
    int types, {
    String? themeKey,
  }) async {
    final String target = themeKey ?? _themeKey;
    if (target != _themeKey) {
      _reset();
      _themeKey = target;
      revision++;
    }
    final String theme = _themeKey;
    final int generation = _generation;
    final int count = types.clamp(0, linkTileCount);
    await Future.wait<void>(
      List<Future<void>>.generate(
        count,
        (int index) => _loadOne(index, context, theme, generation),
      ),
    );
  }

  Future<void> _loadOne(
    int type,
    BuildContext context,
    String theme,
    int generation,
  ) async {
    if (_disposed ||
        generation != _generation ||
        _pictures[type] != null ||
        !_pending.add(type)) {
      return;
    }
    final String path = linkTileAssetPath(theme, type);
    try {
      PictureInfo? info;
      for (int attempt = 0; attempt < 2; attempt++) {
        try {
          info = await vg.loadPicture(SvgAssetLoader(path), context);
          break;
        } catch (_) {
          if (attempt == 1) rethrow;
        }
      }
      if (_disposed || generation != _generation) {
        info?.picture.dispose();
        return;
      }
      if (info != null) {
        _pictures[type] = info;
        _failed.remove(type);
        revision++;
      }
    } catch (e, stack) {
      if (_disposed || generation != _generation) return;
      _failed.add(type);
      revision++;
      ErrorReporter.report(
        e,
        stack,
        module: 'games',
      );
    } finally {
      _pending.remove(type);
    }
  }

  /// 释放当前主题全部图案；之后不再接收异步结果。
  void dispose() {
    _disposed = true;
    _reset();
  }

  void _reset() {
    _generation++;
    for (final PictureInfo? info in _pictures) {
      info?.picture.dispose();
    }
    _pictures.fillRange(0, linkTileCount, null);
    _pending.clear();
    _failed.clear();
  }
}
