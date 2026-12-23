/// 连连看资源主题：主题登记与本地记忆。主题只决定牌面图案，不参与规则计算。
library;

import 'package:flutter/foundation.dart';

import '../../../../utils/cache_helper.dart';

/// 始终可用的经典主题 key，也是读取失败时的回落值。
const String linkClassicThemeKey = 'classic';

/// 一个可选主题：稳定的资源 key 与界面显示名。
@immutable
class LinkThemeInfo {
  final String key;
  final String label;

  const LinkThemeInfo(this.key, this.label);
}

/// 全部可选主题，顺序即选择界面顺序；经典排首位。
const List<LinkThemeInfo> linkThemes = <LinkThemeInfo>[
  LinkThemeInfo(linkClassicThemeKey, '经典'),
  LinkThemeInfo('mahjong', '麻将'),
  LinkThemeInfo('fruit', '水果'),
  LinkThemeInfo('animal', '动物'),
  LinkThemeInfo('teaware', '茶具'),
  LinkThemeInfo('floral', '花卉'),
  LinkThemeInfo('dessert', '甜点'),
  LinkThemeInfo('celestial', '星空'),
  LinkThemeInfo('music', '音乐'),
  LinkThemeInfo('stationery', '文具'),
  LinkThemeInfo('vehicle', '载具'),
  LinkThemeInfo('festival', '节日'),
  LinkThemeInfo('sport', '运动'),
];

/// key 是否在登记表中；未登记的 key 一律按经典处理。
bool isLinkThemeKey(String key) {
  for (final LinkThemeInfo info in linkThemes) {
    if (info.key == key) return true;
  }
  return false;
}

/// 取主题的中文显示名；未登记 key 回落到经典显示名。
String linkThemeLabelOf(String key) {
  for (final LinkThemeInfo info in linkThemes) {
    if (info.key == key) return info.label;
  }
  return linkThemes.first.label;
}

/// 玩家所选主题的本地记忆与内存广播。
///
/// 内存值先变、本地记忆后写：当前对局能立刻换图案，下一页读取时沿用同一选择。
class LinkThemeStore {
  LinkThemeStore._();

  static final LinkThemeStore instance = LinkThemeStore._();

  static const String _cacheKey = 'link_theme_key';

  /// 当前主题；初值为经典，监听者随值变化切换图案。
  final ValueNotifier<String> current =
      ValueNotifier<String>(linkClassicThemeKey);

  Future<void>? _pendingWrite;

  /// 读取本地记忆；不可读或键值无效时保留当前值（首次进入即经典）。
  Future<void> load() async {
    final Future<void>? writing = _pendingWrite;
    if (writing != null) await writing;
    try {
      final Map<String, dynamic>? raw =
          await CacheHelper.instance.loadMap(_cacheKey);
      final Object? stored = raw?['key'];
      if (stored is String && isLinkThemeKey(stored) && current.value != stored) {
        current.value = stored;
      }
    } catch (_) {
      // 本地记忆不可读时不改动当前主题
    }
  }

  /// 选择主题：先广播新值让当前对局换图案，再持久化到本地记忆。
  Future<void> select(String key) async {
    final String next = isLinkThemeKey(key) ? key : linkClassicThemeKey;
    if (current.value != next) current.value = next;
    final Future<void> task = _write(next);
    _pendingWrite = task;
    await task;
    if (identical(_pendingWrite, task)) _pendingWrite = null;
  }

  Future<void> _write(String key) async {
    try {
      await CacheHelper.instance
          .saveMap(_cacheKey, <String, dynamic>{'key': key});
    } catch (_) {
      // 写入失败不回滚本次选择
    }
  }
}
