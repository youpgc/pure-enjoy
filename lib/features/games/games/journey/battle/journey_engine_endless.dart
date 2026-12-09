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
        dart_async.Timer(const Duration(milliseconds: 2400), () {
          if (!game.isEnded) game.settleNow();
        });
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

/// 妖潮期每波妖王配额兜底公式：自妖潮起点线性递增至终波满额——
/// quota = (n − 起点 + 1) × 配额系数（向下取整），起点 10 时
/// 波10=1、波20=12、波50=45、波99=99；波行 boss_count 优先于本公式。
/// 同波配额限刷新总量（默认上限 99），同屏在场数由并发上限独立钳制。
int _endlessBossQuota(JourneyFlameGame game, int n, int? tideStart) {
  final cap = game.config?.endlessBossCountCap ?? kJourneyEndlessBossCountCap;
  if (tideStart == null) return 0;
  final gain = game.battleNum('endless', 'boss_quota_gain', 1.1);
  return ((n - tideStart + 1) * gain).floor().clamp(1, cap);
}

/// 无尽换挡档：角色等级与波次进度双因子取大者，战力成长可先于波次换挡。
double _endlessTier(JourneyFlameGame game, int waveNo) {
  final lvGain = game.battleNum('endless', 'tier_lv_gain', kJourneyTierLvGain);
  final waveGain =
      game.battleNum('endless', 'tier_wave_gain', kJourneyTierWaveGain);
  return math.max(game._charLv * lvGain, waveNo * waveGain);
}

/// 妖王潮降临节拍：同场并发钳制；配额内首批立即降临，此后空位出现
/// （击杀腾位）按降临冷却成批补位，每批按批量数、空位与剩余配额取小。
/// 冷却仅控制批次间隔，不驱动罗盘位展示。
void _tickEndlessBossTide(
  JourneyFlameGame game,
  int n,
  double buff,
  int? tideStart,
  int quota,
  double dt,
) {
  // 幻影期间只推进补位冷却，不重复预约；到期落真身由降临计时统一处理。
  if (game._endlessBossArrival != null) {
    if (game._endlessBossCd > 0) game._endlessBossCd -= dt;
    return;
  }
  final concurrent =
      (game.config?.endlessBossConcurrent ?? kJourneyEndlessBossConcurrent)
          .clamp(1, 10);
  var aliveBosses = 0;
  for (final m in game.monsters) {
    if (!m.isDead && m.endlessWave == n && m.model.isBoss) aliveBosses++;
  }
  if (game._endlessBossSummoned >= quota) return;
  if (aliveBosses >= concurrent) {
    game._endlessBossCd = 0;
    return;
  }
  // 批次间冷却：首批立即降临，此后每批按降临倒计时补位（不驱动 HUD）。
  if (game._endlessBossSummoned > 0 && game._endlessBossCd <= 0) {
    game._endlessBossCd =
        game.config?.endlessBossArriveCd ?? kJourneyEndlessBossArriveCd;
    return;
  }
  if (game._endlessBossCd > 0) {
    game._endlessBossCd -= dt;
    if (game._endlessBossCd > 0) return;
  }
  // 一次补位一批：批量数、同屏空位、剩余配额三者取小，兼顾割草节奏与
  // 并发上限；快速击杀时一次填满空位，消除逐只等待 cd 的空屏。
  final batchSize = game
      .battleNum('endless', 'boss_batch_size', kJourneyEndlessBossBatchSize)
      .round()
      .clamp(1, 10);
  final freeSlots = concurrent - aliveBosses;
  final remainQuota = quota - game._endlessBossSummoned;
  final count = math.min(batchSize, math.min(freeSlots, remainQuota));
  if (count <= 0) return;
  _scheduleEndlessBossArrival(game, n, buff, tideStart, count);
}

/// 预约一批妖王的降临：逐只定下怪种与落点并各显示一只幻影，倒计时归零
/// 一并落真身；关闭幻影时沿用直接降临。
void _scheduleEndlessBossArrival(
  JourneyFlameGame game,
  int n,
  double buff,
  int? tideStart, [
  int count = 1,
]) {
  final phantomSec = bossArrivalPhantomSec(game);
  if (phantomSec <= 0) {
    for (var i = 0; i < count; i++) {
      _summonEndlessBoss(game, n, buff, tideStart);
    }
    return;
  }
  final items = <_EndlessBossArrivalItem>[];
  // 同批预约逐只去重：真身要等倒计时归零才落场，在途期间场内感知不到，
  // 故把本批已选编码（含羁绊伙伴）即时计入排除，杜绝同批双开同名妖王。
  final batchExcluded = <String>{};
  for (var i = 0; i < count; i++) {
    final model = _randomTideBoss(game, n, extraExcluded: batchExcluded);
    if (model == null) break;
    items.add(_EndlessBossArrivalItem(model, _endlessBossSpawnPos(game)));
    batchExcluded.add(model.code);
    final partnerCode = journeyBondPartnerOf(model.code);
    if (partnerCode != null) batchExcluded.add(partnerCode);
  }
  if (items.isEmpty) return;
  game._endlessBossArrival = _EndlessBossArrival(
    items: items,
    wave: n,
    buff: buff,
    tideStart: tideStart,
    remaining: phantomSec,
  );
  _ensureBossArrivalPhantoms(game, items, phantomSec);
}

/// 幻影到期：撤除虚影，按预约的整批妖王与各自落点落真身，保持预告与
/// 刷新同位。批量内逐只落地，summoned 计数由落真身入口逐只累加。
void tickEndlessBossArrival(JourneyFlameGame game, double dt) {
  final arrival = game._endlessBossArrival;
  if (arrival == null) return;
  arrival.remaining -= dt;
  if (arrival.remaining > 0) return;
  game._endlessBossArrival = null;
  clearBossArrivalPhantom(game);
  for (final item in arrival.items) {
    _summonEndlessBossAt(
      game,
      item.model,
      item.position,
      arrival.wave,
      arrival.buff,
      arrival.tideStart,
    );
  }
}

/// 按全源取妖王并落位；幻影关闭时的直接降临入口。
void _summonEndlessBoss(
  JourneyFlameGame game,
  int n,
  double buff,
  int? tideStart,
) {
  final model = _randomTideBoss(game, n);
  if (model == null) return;
  _summonEndlessBossAt(
    game,
    model,
    _endlessBossSpawnPos(game),
    n,
    buff,
    tideStart,
  );
}

/// 在指定落点降临一只妖王：经验/速度/接触伤害走共用乘区（波次 buff ×
/// (1+步进×amp_per_wave)，钳 buff_mult_cap）；血量走独立波次乘区且不
/// 吃玩家等级项。落点由幻影预约时选定，真身与预告严格同位。
void _summonEndlessBossAt(
  JourneyFlameGame game,
  JourneyMonsterModel model,
  Vector2 position,
  int n,
  double buff,
  int? tideStart, {
  bool countQuota = true,
  bool allowBond = true,
}) {
  final amp =
      game.config?.endlessBossAmpPerWave ?? kJourneyEndlessBossAmpPerWave;
  final hpAmp = game.config?.endlessBossHpAmp ?? kJourneyEndlessBossHpAmp;
  final stepped = tideStart != null ? n - tideStart : 0;
  final stepBoost = 1 + (stepped > 0 ? stepped : 0) * amp;
  game.spawnMonsterAt(
    game,
    model,
    buffMult: buff * stepBoost,
    hpBuffMult: buff * (1 + (stepped > 0 ? stepped : 0) * hpAmp),
    bossLvHpTerm: false,
    position: position.clone(),
  );
  final comp = game.monsters.last;
  comp.endlessWave = n;
  // 经验脱离「限血选怪」锁死的低血档 exp_drop，改用独立基准随波成长，
  // 避免低等级只能遇低经验妖王、升级停滞的负反馈。
  comp.expOverride = game.battleNum(
      'endless', 'boss_exp_base', kJourneyEndlessBossExpBase);
  comp.territoryRadius =
      game.config?.endlessBossTerritoryRadius ??
          kJourneyEndlessBossTerritoryRadius;
  if (countQuota) game._endlessBossSummoned++;
  game.trackBondSpawn(comp);
  game.controller.onBossSpawn(model.name);

  // 金角银角羁绊：本体降临时在近旁补一只伙伴，位置相近、属性同批。
  // 伙伴不占本波配额、不再触发配对（防递归）；已成对则不重复生成。
  final partnerCode = journeyBondPartnerOf(model.code);
  if (allowBond && partnerCode != null && !(game._bond?.active ?? false)) {
    final partners = game.pool.where((m) => m.code == partnerCode).toList();
    if (partners.isNotEmpty) {
      final offset = game.battleNum(
          'boss', 'bond_pair_offset', kJourneyBondPairOffset);
      _summonEndlessBossAt(
        game,
        partners.first,
        Vector2(
          (position.x + offset).clamp(60.0, game.worldSize - 60),
          position.y.clamp(60.0, game.worldSize - 60),
        ),
        n,
        buff,
        tideStart,
        countQuota: false,
        allowBond: false,
      );
    }
  }
}

/// 妖王降临点：全图均匀取样，与在场存活妖王的锚点（home）保持最小间距——
/// 领地不重叠；取样未命中时取间距最大候选兜底。
Vector2 _endlessBossSpawnPos(JourneyFlameGame game) {
  final minDist =
      game.config?.endlessBossSpreadMinDist ?? kJourneyEndlessBossSpreadMinDist;
  final anchors = <Vector2>[
    for (final m in game.monsters)
      if (!m.isDead && m.model.isBoss) m.home,
  ];
  Vector2? best;
  var bestScore = -1.0;
  for (var i = 0; i < 12; i++) {
    final p = avoidSafeValley(game, () => randomMapPosition(game));
    var nearest = double.infinity;
    for (final a in anchors) {
      final d = (p - a).length;
      if (d < nearest) nearest = d;
    }
    if (anchors.isEmpty || nearest >= minDist) return p;
    if (nearest > bestScore) {
      bestScore = nearest;
      best = p;
    }
  }
  // anchors 为空时首轮即 return；非空时首轮 nearest≥0 > bestScore(-1)
  // 必赋值 best，故循环走完 best 恒非空
  return best!;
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
