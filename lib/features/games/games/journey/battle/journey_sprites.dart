import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// 西行·战斗精灵缓存：SVG → ui.Picture（Flame Canvas 直接绘制）。
/// 对局页进入时 warmUp 预热；单资源失败记 null，渲染层走几何兜底，
/// 不因素材缺失阻塞对局。
class JourneySprites {
  JourneySprites._();

  static final Map<String, ui.Picture?> _cache = <String, ui.Picture?>{};

  /// 每张精灵的真实视箱尺寸。素材 viewBox 有多种（24/48/64/220×300），
  /// 绘制必须以素材自身尺寸缩放，否则硬编码源尺寸与素材不符时图标会缩小并偏位。
  static final Map<ui.Picture, Size> _sourceSizes = <ui.Picture, Size>{};

  // 资源路径拼装（与 assets/games/journey/ 下文件一一对应）
  /// 同一妖王在主线与幻影使用不同数据 code，图形共用一份形象。
  /// 幻影 code 在此归一到主线图形键，数据层仍按各自 code 独立运行。
  static const Map<String, String> _monsterSpriteAliases = <String, String>{
    'qing_shi_jing': 'qingshi_jing',
    'bai_xiang_jing': 'baixiang_jing',
  };

  static String monster(String code) =>
      'assets/games/journey/monster_${_monsterSpriteAliases[code] ?? code}.svg';
  static String pickup(String kind) => 'assets/games/journey/pickup_$kind.svg';
  static String weapon(String code) => 'assets/games/journey/weapon_$code.svg';
  /// 武器维度槽图标（HUD 槽位与局内三选一卡共用，保证同源同形）
  static String slotIcon(String code) =>
      'assets/games/journey/icon_slot_$code.svg';
  static String character(String code) => 'assets/games/journey/char_$code.svg';
  /// 妖王能力图标（能力图鉴/配置对照用；key 与 ability_key 同键空间）
  static String ability(String key) => 'assets/games/journey/ability_$key.svg';
  /// 场景道具（参照物/里程碑装饰；name=gongtai/shikuai/shibei/yiting）
  static String prop(String name) => 'assets/games/journey/prop_$name.svg';

  /// 预热一批键；重复调用自动去重；并行加载（进关精灵数量多时显著提速）。
  static Future<void> warmUp(
    BuildContext context,
    Iterable<String> keys,
  ) async {
    final pending =
        keys.where((k) => !_cache.containsKey(k)).toSet();
    if (pending.isEmpty) return;
    final entries = await Future.wait(pending
        .map((k) async => MapEntry<String, ui.Picture?>(k, await _load(context, k))));
    _cache.addEntries(entries);
  }

  static Future<ui.Picture?> _load(BuildContext context, String key) async {
    try {
      final info = await vg.loadPicture(SvgAssetLoader(key), context);
      _sourceSizes[info.picture] = info.size;
      return info.picture;
    } catch (_) {
      return null;
    }
  }

  /// 预热一批妖王能力图标（能力图鉴接入时调用，尚未建图鉴页时不影响对局）。
  static Future<void> warmUpAbilities(
    BuildContext context,
    Iterable<String> abilityKeys,
  ) =>
      warmUp(context, abilityKeys.map(ability));

  /// 取已预热的精灵（未预热/失败返回 null）。
  static ui.Picture? get(String key) => _cache[key];

  /// 在 [canvas] 上按 [dstRect] 绘制精灵。
  /// 源尺寸优先取加载时记录的素材真实视箱，[srcWidth]/[srcHeight] 仅作兜底；
  /// 两轴独立缩放以正确支持非方形视箱（如角色立绘 220×300）。
  static void draw(
    Canvas canvas,
    ui.Picture? picture, {
    required Rect dstRect,
    required double srcWidth,
    required double srcHeight,
  }) {
    if (picture == null) return;
    final source = _sourceSizes[picture];
    final w = source?.width ?? srcWidth;
    final h = source?.height ?? srcHeight;
    if (w <= 0 || h <= 0) return;
    canvas.save();
    canvas.translate(dstRect.left, dstRect.top);
    canvas.scale(dstRect.width / w, dstRect.height / h);
    canvas.drawPicture(picture);
    canvas.restore();
  }
}
