import 'package:flutter/material.dart';

import '../models/journey_models.dart';
import '../services/journey_config_service.dart';
import '../services/journey_progress_service.dart';
import '../widgets/journey_theme.dart';
import '../widgets/journey_widgets.dart';
import '../widgets/journey_loading.dart';
import '../widgets/journey_load_error.dart';
import 'journey_phantom_loadout_screen.dart';

/// 试炼幻影·选场页（hub「试炼幻影」入口直达）。
///
/// 11 场一神佛一场，按层序编排；每天可挑战一层，通关后次日开放下一层，
/// 通满自动回第 1 层并进入下一周目（强度递增由引擎按周目叠加）。场次列表、
/// 奖励与属性提升全部来自后台 journey_phantom_stages，离线回落内置种子。
class JourneyPhantomScreen extends StatefulWidget {
  const JourneyPhantomScreen({super.key});

  @override
  State<JourneyPhantomScreen> createState() => _JourneyPhantomScreenState();
}

class _JourneyPhantomScreenState extends State<JourneyPhantomScreen> {
  JourneyConfigSnapshot? _config;
  int _cycle = 1;
  int _cleared = 0;
  bool _clearedToday = false;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      await Future.wait<void>(<Future<void>>[
        JourneyConfigService.instance.ensure(JourneyConfigScope.phantom),
        JourneyProgressService.instance.ensureLoaded(),
      ]);
      if (!mounted) return;
      final progress = JourneyProgressService.instance;
      setState(() {
        _config = JourneyConfigService.instance.cached;
        _cycle = progress.phantomCycle;
        _cleared = progress.phantomTierCleared;
        _clearedToday = progress.phantomClearedToday;
        _loadFailed = false;
      });
    } catch (e, st) {
      reportJourneyLoadError(e, st);
      if (mounted) setState(() => _loadFailed = true);
    }
  }

  void _retry() {
    setState(() => _loadFailed = false);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_loadFailed) {
      return JourneyPageScaffold(
        title: '试炼幻影',
        body: JourneyLoadError(onRetry: _retry),
      );
    }
    final config = _config;
    if (config == null) {
      return const JourneyPageScaffold(
        title: '试炼幻影',
        body: Center(child: JourneyLoading(label: '西行中…')),
      );
    }
    // 与引擎/结算共用同一回查口径：远端缺表时也回落内置种子，
    // 避免「选场页显示暂无场次、但进场与结算仍按种子运行」的分叉。
    final stages = JourneyConfigService.instance.phantomStages;
    final nextTier = JourneyProgressService.instance.phantomNextTier(
      stages.map((s) => s.tier).toList(),
    );
    return JourneyPageScaffold(
      title: '试炼幻影',
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          JourneyPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Row(
                  children: <Widget>[
                    Icon(Icons.visibility,
                        color: JourneyTheme.gold, size: 22),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text('神佛幻影 · 逐层试炼',
                          style: JourneyTheme.titleLg),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Text(
                  '一神佛一场，按层序挑战。每日可通关一层，次日开放下一层；'
                  '通满 11 层自动回到第 1 层，幻影强度随周目递增。',
                  style: JourneyTheme.body,
                ),
                const SizedBox(height: 8),
                Text(
                  '当前第 $_cycle 周目 · 已通过 $_cleared / ${stages.length} 层'
                  '\n今日下一层：第 $nextTier 层'
                  '${_clearedToday ? '（今日已通关，明日再来）' : ''}',
                  style: JourneyTheme.caption,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (stages.isEmpty)
            const JourneyPanel(
              child: Text('暂无幻影场次', style: JourneyTheme.body),
            )
          else
            for (final stage in stages)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _stageCard(stage, nextTier),
              ),
        ],
      ),
    );
  }

  Widget _stageCard(JourneyPhantomStageModel stage, int nextTier) {
    final passed = stage.tier <= _cleared;
    final isNext = stage.tier == nextTier && !_clearedToday;
    final locked = !passed && !isNext;
    final status = passed ? '已通过' : isNext ? '可挑战' : '未解锁';
    final statusColor = passed
        ? JourneyTheme.jade
        : isNext
            ? JourneyTheme.gold
            : JourneyTheme.textFaint;
    return JourneyCard(
      onTap: isNext ? () => _openLoadout(stage) : null,
      child: Row(
        children: <Widget>[
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: statusColor.withValues(alpha: 0.18),
              border: Border.all(color: statusColor, width: 1.2),
            ),
            child: Center(
              child: Text(
                '${stage.tier}',
                style: JourneyTheme.title.copyWith(color: statusColor),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  stage.name,
                  style: JourneyTheme.title.copyWith(
                    color: locked ? JourneyTheme.textFaint : null,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '难度 ${stage.difficulty} · 属性提升 +${(stage.attrBoostPct * 100).round()}%'
                  ' · 维度槽 ${stage.slotPickCount} / 法宝 ${stage.weaponPickCount}',
                  style: JourneyTheme.caption,
                ),
                Text(
                  '通关：功德 ${stage.rewardMerit} · 天赋点 ${stage.rewardTalent}'
                  '${stage.achievementCode.isNotEmpty ? ' · 成就' : ''}',
                  style: JourneyTheme.caption,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (isNext)
            JourneyButton(text: '挑 战', onTap: () => _openLoadout(stage))
          else
            Text(status, style: JourneyTheme.faint.copyWith(color: statusColor)),
        ],
      ),
    );
  }

  Future<void> _openLoadout(JourneyPhantomStageModel stage) async {
    final config = _config;
    if (config == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => JourneyPhantomLoadoutScreen(
          stage: stage,
          cycle: _cycle,
        ),
      ),
    );
    if (!mounted) return;
    await _load();
  }
}
