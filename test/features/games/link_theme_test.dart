import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:pure_enjoy/features/games/games/link/link_config.dart';
import 'package:pure_enjoy/features/games/games/link/link_models.dart';
import 'package:pure_enjoy/features/games/games/link/link_theme.dart';
import 'package:pure_enjoy/features/games/games/link/link_theme_sheet.dart';
import 'package:pure_enjoy/features/games/games/link/link_tile_art.dart';
import 'package:pure_enjoy/utils/cache_helper.dart';

/// 独立列出参与数值判定的字段，不用被测对象自带的相等实现。
List<Object?> configValues(LinkConfig config) => <Object?>[
      config.rows,
      config.cols,
      config.types,
      config.timeLimit,
      config.maxMoves,
      config.goalScore,
      config.lockedRatio,
      config.fogRatio,
      config.maxHints,
      config.maxShuffles,
      config.comboWindowMs,
      config.propUnlock['hint'],
      config.goal,
    ];

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    LinkThemeStore.instance.current.value = linkClassicThemeKey;
  });

  test('13 个主题登记齐全、key 唯一、未登记值回落经典', () {
    expect(linkThemes.length, 13);
    expect(linkThemes.first.key, 'classic');
    expect(linkThemes.map((LinkThemeInfo info) => info.key).toSet().length, 13);
    expect(isLinkThemeKey('mahjong'), isTrue);
    expect(isLinkThemeKey('not_registered'), isFalse);
    expect(linkThemeLabelOf('not_registered'), '经典');
  });

  test('每个主题按 1-based 取 tile_01..tile_12，经典沿用原目录', () {
    for (final LinkThemeInfo info in linkThemes) {
      for (int type = 0; type < linkTileCount; type++) {
        final String file =
            'tile_${(type + 1).toString().padLeft(2, '0')}.svg';
        final String expected = info.key == 'classic'
            ? 'assets/games/link/tiles/$file'
            : 'assets/games/link/themes/${info.key}/$file';
        expect(linkTileAssetPath(info.key, type), expected);
      }
    }
  });

  test('选择主题本地记忆，重进沿用；无效值回落经典', () async {
    await LinkThemeStore.instance.select('fruit');
    expect(LinkThemeStore.instance.current.value, 'fruit');
    Map<String, dynamic>? raw =
        await CacheHelper.instance.loadMap('link_theme_key');
    expect(raw?['key'], 'fruit');

    LinkThemeStore.instance.current.value = linkClassicThemeKey;
    await LinkThemeStore.instance.load();
    expect(LinkThemeStore.instance.current.value, 'fruit');

    await LinkThemeStore.instance.select('not_registered');
    expect(LinkThemeStore.instance.current.value, linkClassicThemeKey);

    SharedPreferences.setMockInitialValues(<String, Object>{
      'link_theme_key': jsonEncode(<String, String>{'key': 'broken'}),
    });
    LinkThemeStore.instance.current.value = linkClassicThemeKey;
    await LinkThemeStore.instance.load();
    expect(LinkThemeStore.instance.current.value, linkClassicThemeKey);

    raw = await CacheHelper.instance.loadMap('link_theme_key');
    expect(raw?['key'], 'broken');
  });

  test('逐主题切换前后关卡配置与原始 config 数值完全一致', () async {
    final Map<String, dynamic> raw = <String, dynamic>{
      'rows': 10,
      'cols': 12,
      'types': 6,
      'time_limit': 190,
      'max_hints': 3,
      'max_shuffles': 2,
      'goal_score': 0,
      'locked_ratio': 0.2,
      'fog_ratio': 0.1,
      'combo_window_ms': 2500,
      'propUnlock': <String, dynamic>{'hint': 2},
    };
    final String snapshot = jsonEncode(raw);
    final List<Object?> before = configValues(parseLinkConfig(raw));
    for (final LinkThemeInfo info in linkThemes) {
      await LinkThemeStore.instance.select(info.key);
      expect(configValues(parseLinkConfig(raw)), before);
    }
    expect(jsonEncode(raw), snapshot);
  });

  testWidgets('切主题释放旧图案、按新主题重载并触发重绘',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    final BuildContext context = tester.element(find.byType(SizedBox));
    final LinkTileArtCache cache = LinkTileArtCache();
    addTearDown(cache.dispose);

    await tester.runAsync(
        () => cache.preload(context, 2, themeKey: linkClassicThemeKey));
    expect(cache.themeKey, linkClassicThemeKey);
    final int revisionBefore = cache.revision;

    await tester.runAsync(
        () => cache.preload(context, 2, themeKey: 'mahjong'));
    expect(cache.themeKey, 'mahjong');
    expect(cache.revision, greaterThan(revisionBefore));

    await tester.runAsync(
        () => cache.preload(context, 1, themeKey: 'not_registered'));
    expect(cache.pictureOf(0), isNull);
    expect(cache.hasFailure, isTrue);
  });

  testWidgets('选择弹窗展示全部主题并写入本地记忆', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (BuildContext context) => TextButton(
              onPressed: () => showLinkThemePicker(
                context: context,
                current: LinkThemeStore.instance.current.value,
              ),
              child: const Text('打开主题选择'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('打开主题选择'));
    await tester.pumpAndSettle();
    expect(find.text('选择牌面主题'), findsOneWidget);
    for (final LinkThemeInfo info in linkThemes) {
      expect(find.text(info.label), findsWidgets);
    }

    await tester.tap(find.text('星空'));
    await tester.pumpAndSettle();
    expect(LinkThemeStore.instance.current.value, 'celestial');
    final Map<String, dynamic>? raw =
        await CacheHelper.instance.loadMap('link_theme_key');
    expect(raw?['key'], 'celestial');
  });
}
