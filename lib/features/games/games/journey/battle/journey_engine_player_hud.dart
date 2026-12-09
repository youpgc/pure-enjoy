part of 'journey_flame_game.dart';

/// 计时字段按 0.1s 取整后去重写入；返回是否发生变化，不分配闭包。
bool _syncRemain(ValueNotifier<double> notifier, double timer) {
  final seconds = timer > 0 ? (timer * 10).ceil() / 10 : 0.0;
  if (notifier.value == seconds) return false;
  notifier.value = seconds;
  return true;
}

bool _syncLayers(ValueNotifier<int> notifier, int layers) {
  if (notifier.value == layers) return false;
  notifier.value = layers;
  return true;
}

/// 玩家负面态到 HUD 的同步：任一字段变化才递增汇总计数，
/// 避免逐帧触发 Flutter 侧重建。
extension JourneyPlayerHudSync on JourneyPlayerComponent {
  void syncDebuffHud() {
    final debuffs = game.controller.hud.debuffs;
    var changed = false;

    changed |= _syncRemain(debuffs.rootRemain, rootTimer);
    changed |= _syncRemain(debuffs.healBlockRemain, healBlockTimer);
    changed |= _syncRemain(
      debuffs.poisonRemain,
      skillDotIsPoison ? skillDotRemain : 0,
    );
    changed |= _syncRemain(
      debuffs.dotRemain,
      skillDotIsPoison ? 0 : skillDotRemain,
    );
    changed |= _syncRemain(debuffs.blindRemain, blindTimer);
    changed |= _syncRemain(debuffs.chillRemain, chillTimer);
    changed |= _syncRemain(debuffs.armorBreakRemain, armorBreakTimer);
    changed |= _syncRemain(debuffs.drainRemain, drainTimer);
    changed |= _syncRemain(debuffs.sealRemain, sealTimer);
    changed |= _syncRemain(debuffs.imprisonedRemain, imprisonedTimer);
    changed |= _syncRemain(debuffs.confuseRemain, confuseTimer);
    changed |= _syncLayers(debuffs.stingStacks, stingStacks);
    changed |= _syncLayers(debuffs.silkStacks, silkStacks);

    if (changed) debuffs.statusRevision.value++;
  }
}
