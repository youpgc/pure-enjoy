part of 'journey_flame_game.dart';

/// 妖王降临完整倒计时推进：从首次降临延迟起持续写入剩余秒数，罗盘位
/// 展示「妖王降临 · Xs」；末段按配置时长生成落点幻影，归零撤影并在原位
/// 召唤真身、写「妖王降临」横幅；ValueNotifier 等值不重复通知。
void tickBossSpawnCountdown(JourneyFlameGame game, double dt) {
  if (game._bossSpawnCountdown <= 0) return;
  final phantomSec = bossArrivalPhantomSec(game);
  if (phantomSec > 0 && game._bossSpawnCountdown <= phantomSec) {
    final model = game.bossModel;
    if (model != null) {
      ensureBossArrivalPhantom(
        game,
        model,
        game.bossPos,
        game._bossSpawnCountdown,
      );
    }
  }
  game._bossSpawnCountdown -= dt;
  if (game._bossSpawnCountdown <= 0) {
    clearBossArrivalPhantom(game);
    game.controller.hud.bossSpawnIn.value = 0;
    // 本体播报先入列（带场次 note），随后 spawnBossAtPost 内同场伙伴逐个入列，
    // 使横幅顺序与本体的主次一致。banner 为同步 notifier，同帧写不同文本各成一条。
    final note = bossFightNote(game, 1);
    final label = note.isEmpty ? '' : ' · $note';
    game.controller.onBossSpawn('${game.bossModel?.name ?? '妖王'}$label');
    game.spawnBossAtPost();
    return;
  }
  final left = game._bossSpawnCountdown.ceil();
  if (game.controller.hud.bossSpawnIn.value != left) {
    game.controller.hud.bossSpawnIn.value = left;
  }
}

/// 妖王阵亡（多场战）到复活/新妖王降临的冷却倒计时推进：末段按配置时长
/// 生成下一场妖王的落点幻影，归零撤影并据点重生；冷却期间罗盘位展示
/// 「妖王降临 · Xs」完整倒计时。与 [tickBossSpawnCountdown] 互不重叠。
void tickBossRespawnCountdown(JourneyFlameGame game, double dt) {
  if (game._bossRespawnCountdown <= 0) return;
  final phantomSec = bossArrivalPhantomSec(game);
  if (phantomSec > 0 && game._bossRespawnCountdown <= phantomSec) {
    final model =
        bossModelForFight(game, game._bossStage + 1) ?? game.bossModel;
    if (model != null) {
      ensureBossArrivalPhantom(
        game,
        model,
        game.bossPos,
        game._bossRespawnCountdown,
      );
    }
  }
  game._bossRespawnCountdown -= dt;
  if (game._bossRespawnCountdown <= 0) {
    clearBossArrivalPhantom(game);
    game.controller.hud.bossSpawnIn.value = 0;
    game.respawnBoss();
    return;
  }
  final left = game._bossRespawnCountdown.ceil();
  if (game.controller.hud.bossSpawnIn.value != left) {
    game.controller.hud.bossSpawnIn.value = left;
  }
}
