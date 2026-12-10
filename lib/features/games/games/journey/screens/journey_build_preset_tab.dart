import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../../core/theme/app_theme.dart';
import '../battle/journey_sprites.dart';
import '../models/journey_models.dart';
import '../services/journey_config_service.dart';
import '../services/journey_progress_service.dart';
import '../widgets/journey_theme.dart';
import '../widgets/journey_widgets.dart';

/// 推荐玩法独立页的内容区：每套组合按三类自由搭配展示
/// （武器维度槽 / 被动法宝 / 触发法宝），每格图标+名称+效果，
/// 附附加条件、达成态与功德奖励；只读取快照与进度，不做任何写入。
class JourneyBuildPresetTab extends StatelessWidget {
  const JourneyBuildPresetTab({super.key});

  /// 附加条件中文摘要：显示当前进度与目标值；妖王编码映射怪物表中文名。
  /// 妖王击杀数需远端真源、本地无快照，故只展示目标次数。
  String _conditionText(
    JourneyBuildCondition c,
    Map<String, String> monsterNames,
    JourneyProgressModel progress,
    String presetCode,
  ) =>
      switch (c.type) {
        'total_kills' => '累计击败 ${progress.totalKills}/${c.value} 妖魔',
        'boss_kills' =>
          '击败妖王 ${monsterNames[c.code] ?? c.code} ${c.value} 次',
        'build_runs' =>
          '该组合通关 ${progress.buildRunCounts[presetCode] ?? 0}/${c.value} 局',
        'level_cleared' =>
          '通关第 ${c.value} 难（当前第 ${progress.farthestLevelNo} 难）',
        _ => '附加条件暂未支持',
      };

  /// 单个搭配格：图标随分类取维度槽或法宝，未配定义时按编码兜底显示。
  /// 图标、名称、效果三段各占固定高度，保证同排格子等高、不随文案长短起伏。
  Widget _tile({
    required BuildContext context,
    required String icon,
    required String name,
    required String effect,
    required IconData fallbackIcon,
  }) {
    // 固定高度按字体缩放放大，避免放大字号后名称/效果被裁切。
    final iconHeight = AppTheme.scaledHeight(context, 30);
    final nameHeight = AppTheme.scaledHeight(context, 17);
    final effectHeight = AppTheme.scaledHeight(context, 30);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: JourneyTheme.panelDecoration(
          color: JourneyTheme.bgDeep,
          stroke: JourneyTheme.panelStroke,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SizedBox(
              height: iconHeight,
              child: SvgPicture.asset(
                icon,
                width: 26,
                height: 26,
                errorBuilder: (_, __, ___) => Icon(
                  fallbackIcon,
                  color: JourneyTheme.gold,
                  size: 22,
                ),
              ),
            ),
            const SizedBox(height: 4),
            SizedBox(
              height: nameHeight,
              child: Text(
                name,
                style: JourneyTheme.caption,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 2),
            SizedBox(
              height: effectHeight,
              child: Text(
                effect,
                style: JourneyTheme.faint,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 一组搭配：标题 + 每排最多 3 格；空组不渲染。
  /// 每格 icon/名称/效果三段均为固定高度，故同排天然等高，无需 stretch
  /// （stretch 会把 ListView 无界高度传给内层 Column 触发布局异常）；
  /// 补齐位仅占宽不画框，保持留白。
  Widget _group({
    required String title,
    required List<Widget> tiles,
  }) {
    if (tiles.isEmpty) return const SizedBox.shrink();
    final rows = <Widget>[];
    for (var i = 0; i < tiles.length; i += 3) {
      final end = (i + 3 < tiles.length ? i + 3 : tiles.length);
      final rowTiles = <Widget>[...tiles.sublist(i, end)];
      for (var pad = end - i; pad < 3; pad++) {
        rowTiles.add(const Expanded(child: SizedBox.shrink()));
      }
      rows.add(Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: rowTiles,
      ));
      if (end < tiles.length) rows.add(const SizedBox(height: 8));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const SizedBox(height: 8),
        Text(title, style: JourneyTheme.caption),
        const SizedBox(height: 4),
        ...rows,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final presets = JourneyConfigService.instance.cached?.buildPresets ??
        const <JourneyBuildPresetModel>[];
    if (presets.isEmpty) {
      return const Center(
        child: Text('暂无推荐组合', style: JourneyTheme.faint),
      );
    }
    final snapshot = JourneyConfigService.instance.cached;
    final progress = JourneyProgressService.instance.state;
    final unlocked = progress.unlockedAchievements;
    final counts = progress.buildRunCounts;
    final slotDefs = snapshot?.slotDefMap() ??
        const <String, JourneySlotDefModel>{};
    final monsterNames = <String, String>{
      for (final m in snapshot?.monsters ?? const <JourneyMonsterModel>[])
        m.code: m.name,
    };
    final characterNames = <String, String>{
      for (final c in snapshot?.characters ?? const <JourneyCharacterModel>[])
        c.code: c.name,
    };
    final sorted = presets.toList()..sort((a, b) => a.sortOrder - b.sortOrder);
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
      itemCount: sorted.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, int index) {
        final preset = sorted[index];
        final lit = unlocked.contains(preset.achievementCode);
        return JourneyCard(
          qualityColor: lit ? JourneyTheme.gold : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Icon(
                    lit ? Icons.auto_awesome : Icons.auto_awesome_outlined,
                    color: lit ? JourneyTheme.gold : JourneyTheme.textFaint,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      preset.name.isEmpty ? preset.code : preset.name,
                      style: JourneyTheme.body.copyWith(
                        color: lit
                            ? JourneyTheme.textPrimary
                            : JourneyTheme.textFaint,
                      ),
                    ),
                  ),
                  Text(
                    lit ? '已达成' : '未达成',
                    style: JourneyTheme.caption.copyWith(
                      color: lit ? JourneyTheme.gold : JourneyTheme.textFaint,
                    ),
                  ),
                ],
              ),
              if (preset.description.isNotEmpty) ...<Widget>[
                const SizedBox(height: 6),
                Text(preset.description, style: JourneyTheme.faint),
              ],
              _group(
                title: '武器维度槽',
                tiles: <Widget>[
                  for (final code in preset.requiredSlots)
                    _tile(
                      context: context,
                      icon: JourneySprites.slotIcon(code),
                      name: slotDefs[code]?.name ?? code,
                      effect: slotDefs[code]?.effectPerLevel ?? '',
                      fallbackIcon: Icons.category,
                    ),
                ],
              ),
              _group(
                title: '加持法宝（被动）',
                tiles: <Widget>[
                  for (final code in preset.requiredPassives)
                    _weaponTile(context, code, snapshot),
                ],
              ),
              _group(
                title: '触发法宝',
                tiles: <Widget>[
                  for (final code in preset.requiredEffects)
                    _weaponTile(context, code, snapshot),
                ],
              ),
              if (preset.requiredCharacter.isNotEmpty) ...<Widget>[
                const SizedBox(height: 8),
                Text(
                  '出战角色：${characterNames[preset.requiredCharacter] ?? preset.requiredCharacter}',
                  style: JourneyTheme.caption,
                ),
              ],
              if (preset.extraConditions.isNotEmpty) ...<Widget>[
                const SizedBox(height: 8),
                Text(
                  '附加条件：${preset.extraConditions.map((c) => _conditionText(c, monsterNames, progress, preset.code)).join('；')}',
                  style: JourneyTheme.caption,
                ),
              ],
              const SizedBox(height: 4),
              Text(
                '已通关 ${counts[preset.code] ?? 0} 局 · 达成奖励 ${preset.meritReward} 功德',
                style: JourneyTheme.faint,
              ),
            ],
          ),
        );
      },
    );
  }

  /// 法宝格：从快照取图标/名称/效果，缺失时按编码兜底。
  Widget _weaponTile(
    BuildContext context,
    String code,
    JourneyConfigSnapshot? snapshot,
  ) {
    final weapon = snapshot?.weaponOf(code);
    return _tile(
      context: context,
      icon: JourneySprites.weapon(code),
      name: weapon?.name ?? code,
      effect: weapon?.desc ?? '',
      fallbackIcon: Icons.auto_awesome,
    );
  }
}
