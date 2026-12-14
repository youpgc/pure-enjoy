part of 'journey_flame_game.dart';

/// 无尽妖潮波次生成器（自 journey_engine_spawns.dart 迁出）：
/// - **发育期**（妖潮起点前）：小怪普通段+末尾精英，不降临妖王（妖王
///   波统一并入妖潮期）；
/// - **妖潮期**（妖潮起点起）：小怪淡出为「精英为主+少量小怪」
///   （guard_elite_ratio）；妖王波为**妖王潮配额制**——同波配额只
///   按批次降临（同场并发钳制 + 空位出现按降临冷却成批补位，同批妖王
///   幻影同期落真身），种类从全妖王池随机，每只降临播报并赋软领地（锚点
///   散布+leash 杜绝群殴）；妖潮起点=波次表首个 boss_count>0 的波；
/// - 波次配置 journey_endless_waves 优先：boss_count>0 即妖王波，怪种
///   仅决定普通段/护卫怪种；count 为本波护卫总量、elite_count 末尾精英数、
///   boss_count 本波妖王配额（0=全局公式兜底）；未配置按经验池公式推演；
/// - 除尽推进不变：本波怪全灭且妖王配额耗尽才进下一波；末波（99）
///   清空→「妖潮无尽·功成」可结算。

/// 幻影试炼 Boss 不进常规无尽妖潮随机池，名单见 [kJourneyPhantomBossCodes]；
/// 关卡或波次显式指定时仍按配置降临。
const Set<String> kJourneyEndlessEggBossCodes = kJourneyPhantomBossCodes;

void journeyEndlessTick(JourneyFlameGame game, double dt) {
  final hud = game.controller.hud;
  if (hud.endlessWave.value != game._endlessWave) {
    hud.endlessWave.value = game._endlessWave;
  }
  if (game._endlessRest > 0) {
    game._endlessRest -= dt;
    return;
  }
  final n = game._endlessWave;
  final waveConf = game.config?.endlessWaveOf(n);
  final baseCount = waveConf?.count ?? endlessWaveCount(n);
  final buff = waveConf?.buffMult ?? endlessWaveBuff(n);
  // 妖潮期判定以后台波次表实际配置为准：首个 boss_count>0 的波即妖潮起点；
  // 波次表无配额配置时回落全局 tide_start_wave（默认第 10 波）。
  final tideStart = _endlessTideStartWave(game);
  final tide = tideStart != null && n >= tideStart;
  // 发育期（妖潮起点前）每波追加怪数：后台集中配置，为角色经验池兜底，
  // 让玩家在妖王波前获得足够强化；妖潮期不加成，避免同屏压力叠加。
  final count = math.max(
      1,
      !tide
          ? baseCount +
              game.battleNum('endless', 'develop_extra_count', 0).round()
          : baseCount);
  // 本波精英只数：后台配置优先，0（含新列未部署）=按波号公式兜底；
  // 精英恒留至少 1 个普通怪位，保证先发育后施压
  final eliteCount = waveConf != null && waveConf.eliteCount > 0
      ? waveConf.eliteCount
      : endlessEliteCount(n);
  final elite = math.min(eliteCount, math.max(0, count - 1));
  // 波次怪种只决定普通段/护卫怪种；妖王波由 boss_count>0 判定，与怪种解耦。
  final configuredCode = waveConf?.monsterCode ?? '';
  // 妖潮期妖王波配额：波行 boss_count>0 即妖王波，0=全局基数+递增公式兜底；
  // 发育期（妖潮起点前）恒无妖王。
  final bossQuota = !tide
      ? 0
      : (waveConf != null && waveConf.bossCount > 0
          ? waveConf.bossCount
          : _endlessBossQuota(game, n, tideStart));
  // 本波计划刷怪数（全图追猎据此判定「波已铺完」，防波初存活少误触发）
  game._endlessWavePlanned = count;

  // 妖王补位降临：铺怪期与铺怪完成后每帧持续，直至本波配额耗尽（函数内
  // 部按已降临数自停）。推波要求配额已耗尽，故召唤不能随铺怪完成而停止，
  // 否则清怪快于补位节奏时配额永远补不满，卡在当前波。
  if (bossQuota > 0) {
    _tickEndlessBossTide(game, n, buff, tideStart, bossQuota, dt);
  }

  if (game._endlessSpawned >= count) {
    // 除尽推进：本波怪全灭且妖王配额已耗尽才进下一波
    final alive =
        game.monsters.any((m) => !m.isDead && m.endlessWave == n);
    if (alive || game._endlessBossSummoned < bossQuota) return;
    if (n >= 99) {
      // 末波（第 99 波）清空 → 终局：挂功成横幅（endless 预置
      // _bossDefeated=true，不走门控直接标记），2.4s 播报完整后自动
      // 结算（期间玩家也可点常亮的结算按钮提前结算）
      if (!game._endlessSettleScheduled) {
        game._endlessSettleScheduled = true;
        game._markClearedAvailable('妖潮无尽·功成');
        game._endlessSettleTimer = dart_async.Timer(
          const Duration(milliseconds: 2400),
          () {
            if (!game.isEnded) game.settleNow();
          },
        );
      }
      return;
    }
    game._endlessWave = n + 1;
    game._endlessSpawned = 0;
    game._endlessWavePlanned = 0;
    game._endlessRest =
        game.battleNum('endless', 'wave_rest_sec', 1.2);
    game._endlessBossSummoned = 0;
    game._endlessBossKilled = 0;
    game._jinjiaoWaveRefines = 0;
    game._endlessBossCd = 0;
    return;
  }

  game._endlessTimer += dt;
  // 每波铺怪总时长可配（50 只→0.35s、120 只→0.15s），保持割草节奏
  final spreadSec = game.battleNum('endless', 'wave_spread_sec', 18.0);
  final interval = (spreadSec / count).clamp(0.12, 0.35);
  if (game._endlessTimer < interval) return;
  if (game.monsters.length >= game.effectiveMonsterCap) return;
  final spawned = game._endlessSpawned;
  // 精英等级门槛未达时无精英位，本波配额全按普通怪铺，波次总数不变。
  final isElite =
      elite > 0 && spawned >= count - elite && eliteSpawnUnlocked(game);
  // 妖王全部走妖潮补位降临 tick；本段只铺普通段/护卫小怪。
  final model = _pickEndlessMonster(game, n, configuredCode,
      elite: isElite, tideGuard: tide);
  if (model == null) return;
  game._endlessTimer = 0;
  game.spawnMonsterAt(
    game,
    model,
    buffMult: buff,
    position: null,
    spreadAllMap: true,
  );
  game.monsters.last.endlessWave = n;
  game._endlessSpawned++;
}

/// 妖潮起点波号：波次表中首个配置妖王配额（boss_count>0）的波——
/// 妖潮期以后台实际配置为准；波次表无任何配额配置时回落全局
/// tide_start_wave（默认第 10 波起，与前 9 波发育期节奏一致）。
int? _endlessTideStartWave(JourneyFlameGame game) {
  int? start;
  for (final w in game.config?.endlessWaves ?? const []) {
    if (w.bossCount > 0 && (start == null || w.waveNo < start)) {
      start = w.waveNo;
    }
  }
  return start ??
      (game.config?.endlessBossTideStartWave ??
          kJourneyEndlessBossTideStartWave);
}
