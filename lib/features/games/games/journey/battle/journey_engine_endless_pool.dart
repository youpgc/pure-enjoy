part of 'journey_flame_game.dart';

/// 无尽妖潮取怪：换挡档计算、妖王候选池（同名去重/血量分档）、
/// 普通怪与护卫精英的池内取样。
/// 无尽换挡档：角色等级与波次进度双因子取大者，战力成长可先于波次换挡。
double _endlessTier(JourneyFlameGame game, int waveNo) {
  final lvGain = game.battleNum('endless', 'tier_lv_gain', kJourneyTierLvGain);
  final waveGain =
      game.battleNum('endless', 'tier_wave_gain', kJourneyTierWaveGain);
  return math.max(game._charLv * lvGain, waveNo * waveGain);
}


/// 妖潮期降临取怪：按等级与波次双因子限定候选妖王的血量档位，档内随机。
/// 上限 = 基数 + 每级增量 × 等级 × (1+(等级−1)×加速) + 每波增量 ×(波号−1)，
/// 并钳到池内最高血量 × 上限倍率；下限 = 上限 × 下限比例 × 等级渐入系数。
/// 低血妖王随成长退出、后期妖王可提前登场；档内无妖王时取最接近下限的一只。
/// 参数由通用战斗参数 endless 分组配置。
/// 同名去重：已在场未伏诛（含白骨精三场未打满、羁绊未双杀的金角银角）的
/// 妖王编码一律排除，同批预约已选编码由 [extraExcluded] 继续排除；去重后
/// 候选为空则返回 null 由调用方跳过本次降临，绝不同屏出现同名妖王。
JourneyMonsterModel? _randomTideBoss(
  JourneyFlameGame game,
  int waveNo, {
  Set<String> extraExcluded = const <String>{},
}) {
  final unavailable = journeyUnavailableBossCodes(game);
  final bosses = _monsterSource(game)
      .where((m) =>
          m.isBoss &&
          !kJourneyEndlessEggBossCodes.contains(m.code) &&
          !unavailable.contains(m.code) &&
          !extraExcluded.contains(m.code))
      .toList();
  if (bosses.isEmpty) return null;
  final lv = game._charLv;
  final hpBase = game.battleNum('endless', 'boss_pool_hp_base', 0);
  final hpPerLv = game.battleNum('endless', 'boss_pool_hp_per_lv', 3000);
  final accel =
      game.battleNum('endless', 'boss_pool_lv_accel', kJourneyBossPoolLvAccel);
  final waveGain = game.battleNum(
      'endless', 'boss_pool_wave_hp_gain', kJourneyBossPoolWaveHpGain);
  final maxHp = bosses.map((m) => m.baseHp).reduce(math.max);
  final ceiling = game.battleNum(
      'endless', 'boss_pool_cap_ceiling', kJourneyBossPoolCapCeiling);
  final rawCap =
      hpBase + hpPerLv * lv * (1 + (lv - 1) * accel) + waveGain * (waveNo - 1);
  final cap = math.min(rawCap, maxHp * ceiling);
  final ratio = game
      .battleNum('endless', 'boss_pool_floor_ratio', kJourneyBossPoolFloorRatio)
      .clamp(0.0, 1.0);
  final fullLv = game.battleNum(
      'endless', 'boss_pool_floor_full_lv', kJourneyBossPoolFloorFullLv);
  final ramp = fullLv > 1 ? ((lv - 1) / (fullLv - 1)).clamp(0.0, 1.0) : 1.0;
  final lo = cap * ratio * ramp;
  final eligible =
      bosses.where((m) => m.baseHp >= lo && m.baseHp <= cap).toList();
  if (eligible.isNotEmpty) {
    return eligible[game.rng.nextInt(eligible.length)];
  }
  var closest = bosses.first;
  for (final m in bosses) {
    if ((m.baseHp - lo).abs() < (closest.baseHp - lo).abs()) closest = m;
  }
  return closest;
}

/// 无尽怪池挑选：精英段强制走分阶精英池；普通段尊重后台配置的怪种
/// （配置断裂回落分阶随机池）；妖潮期普通段/护卫按 guard_elite_ratio
/// 「精英为主+少量小怪」取样（少量小怪仍优先配置怪种），保证中后期
/// 小怪淡出、精英成为经验发动机。
JourneyMonsterModel? _pickEndlessMonster(
  JourneyFlameGame game,
  int waveNo,
  String configuredCode, {
  required bool elite,
  bool tideGuard = false,
}) {
  if (!elite && tideGuard && eliteSpawnUnlocked(game)) {
    final baseRatio = game.config?.endlessBossGuardEliteRatio ??
        kJourneyEndlessBossGuardEliteRatio;
    final gain = game.battleNum(
        'endless', 'guard_elite_ratio_gain', kJourneyGuardEliteRatioGain);
    final cap = game.battleNum(
        'endless', 'guard_elite_ratio_cap', kJourneyGuardEliteRatioCap);
    final ratio =
        (baseRatio + _endlessTier(game, waveNo) * gain).clamp(0.0, cap);
    if (game.rng.nextDouble() < ratio) {
      final pool = endlessTierPool(game, waveNo: waveNo, elite: true);
      if (pool.isNotEmpty) return pool[game.rng.nextInt(pool.length)];
    }
    // 少量小怪：优先配置怪种，断裂回落普通分阶池
    if (configuredCode.isNotEmpty) {
      final hit = game.pool
          .where((m) => m.code == configuredCode)
          .toList(growable: false);
      if (hit.isNotEmpty) return hit[game.rng.nextInt(hit.length)];
    }
    final commonPool = endlessTierPool(game, waveNo: waveNo, elite: false);
    if (commonPool.isNotEmpty) {
      return commonPool[game.rng.nextInt(commonPool.length)];
    }
    // 普通池也空：回落全量精英池防死局
  }
  if (!elite && configuredCode.isNotEmpty) {
    final hit = game.pool
        .where((m) => m.code == configuredCode)
        .toList(growable: false);
    if (hit.isNotEmpty) return hit[game.rng.nextInt(hit.length)];
  }
  final pool = endlessTierPool(game, waveNo: waveNo, elite: elite);
  if (pool.isEmpty) return null;
  return pool[game.rng.nextInt(pool.length)];
}
