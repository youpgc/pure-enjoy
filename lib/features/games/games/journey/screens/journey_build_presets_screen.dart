import 'package:flutter/material.dart';

import '../services/journey_config_service.dart';
import '../services/journey_progress_service.dart';
import '../widgets/journey_loading.dart';
import '../widgets/journey_load_error.dart';
import '../widgets/journey_widgets.dart';
import 'journey_build_preset_tab.dart';

/// 西行·推荐玩法独立入口：系统给出的三类搭配范例（武器维度槽 /
/// 加持法宝 / 触发法宝），每格图标+名称+效果，附附加条件与达成态。
/// 与成就页分离，自带配置与进度加载，不依赖其他页面预加载。
class JourneyBuildPresetsScreen extends StatefulWidget {
  const JourneyBuildPresetsScreen({super.key});

  @override
  State<JourneyBuildPresetsScreen> createState() =>
      _JourneyBuildPresetsScreenState();
}

class _JourneyBuildPresetsScreenState extends State<JourneyBuildPresetsScreen> {
  bool _loading = true;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      await Future.wait<void>(<Future<void>>[
        JourneyConfigService.instance.ensure(JourneyConfigScope.buildPresets),
        JourneyProgressService.instance.ensureLoaded(),
      ]);
      if (!mounted) return;
      setState(() => _loadFailed = false);
    } catch (e, st) {
      reportJourneyLoadError(e, st);
      if (mounted) setState(() => _loadFailed = true);
    } finally {
      if (mounted && _loading) setState(() => _loading = false);
    }
  }

  void _retry() {
    setState(() {
      _loadFailed = false;
      _loading = true;
    });
    _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_loadFailed) {
      return JourneyPageScaffold(
        title: '推荐玩法',
        body: JourneyLoadError(onRetry: _retry),
      );
    }
    if (_loading) {
      return const JourneyPageScaffold(
        title: '推荐玩法',
        body: Center(child: JourneyLoading(label: '加载中…')),
      );
    }
    return const JourneyPageScaffold(
      title: '推荐玩法',
      body: JourneyBuildPresetTab(),
    );
  }
}
