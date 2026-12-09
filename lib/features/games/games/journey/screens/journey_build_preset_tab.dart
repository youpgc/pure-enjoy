import 'package:flutter/material.dart';

import '../models/journey_models.dart';
import '../services/journey_config_service.dart';
import '../services/journey_progress_service.dart';
import '../widgets/journey_theme.dart';
import '../widgets/journey_widgets.dart';

/// 成就页「推荐玩法」页签：展示后台可配的推荐组合、必带槽位与达成状态。
/// 只读取快照与进度，不做任何写入；未配置时给空态提示。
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

  @override
  Widget build(BuildContext context) {
    final presets = JourneyConfigService.instance.cached?.buildPresets ??
        const <JourneyBuildPresetModel>[];
    if (presets.isEmpty) {
      return const Center(
        child: Text('暂无推荐组合', style: JourneyTheme.faint),
      );
    }
    final progress = JourneyProgressService.instance.state;
    final unlocked = progress.unlockedAchievements;
    final counts = progress.buildRunCounts;
    final slotNames = <String, String>{
      for (final s in JourneyConfigService.instance.cached?.slotDefs ??
          const <JourneySlotDefModel>[])
        s.code: s.name,
    };
    final monsterNames = <String, String>{
      for (final m in JourneyConfigService.instance.cached?.monsters ??
          const <JourneyMonsterModel>[])
        m.code: m.name,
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
              const SizedBox(height: 8),
              Text(
                '必带槽位：${preset.requiredSlots.map((c) => slotNames[c] ?? c).join('、')}',
                style: JourneyTheme.caption,
              ),
              if (preset.extraConditions.isNotEmpty)
                Text(
                  '附加条件：${preset.extraConditions.map((c) => _conditionText(c, monsterNames, progress, preset.code)).join('；')}',
                  style: JourneyTheme.caption,
                ),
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
}
