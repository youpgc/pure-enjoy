part of 'journey_flame_game.dart';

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
  final items = _planEndlessBossBatch(game, n, count);
  if (items.isEmpty) return;
  final phantomSec = bossArrivalPhantomSec(game);
  if (phantomSec <= 0) {
    // 幻影关闭时按预约的整批妖王落真身（含同场组整组），逐只各占配额。
    for (final item in items) {
      _summonEndlessBossAt(
          game, item.model, item.position, n, buff, tideStart);
    }
    return;
  }
  game._endlessBossArrival = _EndlessBossArrival(
    items: items,
    wave: n,
    buff: buff,
    tideStart: tideStart,
    remaining: phantomSec,
  );
  _ensureBossArrivalPhantoms(game, items, phantomSec);
}

/// 预约一批妖王：逐只定编码与落点，同批去重（含羁绊伙伴与同场组整组）。
/// 绑定出场组各占配额：抽到其中一只即一次性占满整组名额，
/// 名额不足则跳过本组换抽其他妖王；组内按正多边形顶点落点同批预告。
List<_EndlessBossArrivalItem> _planEndlessBossBatch(
  JourneyFlameGame game,
  int n,
  int count,
) {
  final items = <_EndlessBossArrivalItem>[];
  // 真身要等倒计时归零才落场，在途期间场内感知不到，故本批已选编码
  // （含羁绊伙伴与同场组整组）即时计入排除，杜绝同批双开同名妖王。
  final batchExcluded = <String>{};
  var guard = 0;
  while (items.length < count && guard++ < count * 4) {
    final model = _randomTideBoss(game, n, extraExcluded: batchExcluded);
    if (model == null) break;
    final companions = journeyTriadCompanionsOf(model.code);
    // 本批已规划落点一并作锚点，避免同批独立妖王彼此落得过近。
    final pos = _endlessBossSpawnPos(
      game,
      extraAnchors: <Vector2>[for (final it in items) it.position],
    );
    if (companions != null) {
      // 同场组整组各占配额：名额按实际组大小预留，不足则跳过本组换抽。
      if (items.length + 1 + companions.length > count) {
        batchExcluded.add(model.code);
        batchExcluded.addAll(companions);
        continue;
      }
      // 整组按正多边形展开：本体为朝上的伙伴预留两档半径，避免边缘
      // 逐点钳制把顶点压扁（伙伴最远落在本体上方两倍半径处）。
      final side = journeyBossArrivalSpacing(
          game, 'triad_pair_offset', kJourneyTriadPairOffset);
      final radius = side / (2 * math.sin(math.pi / (1 + companions.length)));
      pos.y = pos.y.clamp(60 + 2 * radius, game.worldSize - 60);
      pos.x = pos.x.clamp(60 + radius, game.worldSize - 60 - radius);
      items.add(_EndlessBossArrivalItem(model, pos));
      for (var i = 0; i < companions.length; i++) {
        // 伙伴取全源怪池：本关池刻意不含非本关妖王，取不到会拆散整组。
        // 顶点按配置顺序固定，缺员不占用后续成员的落点。
        final mates = _monsterSource(game)
            .where((m) => m.code == companions[i] && m.isBoss)
            .toList(growable: false);
        if (mates.isEmpty) continue;
        items.add(_EndlessBossArrivalItem(
          mates.first,
          journeyTriadSlotPos(game, pos, i + 1, 1 + companions.length),
        ));
      }
      batchExcluded.add(model.code);
      batchExcluded.addAll(companions);
    } else {
      items.add(_EndlessBossArrivalItem(model, pos));
      batchExcluded.add(model.code);
      final partnerCode = journeyBondPartnerOf(model.code);
      if (partnerCode != null) batchExcluded.add(partnerCode);
    }
  }
  return items;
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
  game.trackTriadSpawn(comp);
  game.controller.onBossSpawn(model.name);

  // 金角银角羁绊：本体降临时在近旁补一只伙伴，位置相近、属性同批。
  // 伙伴不占本波配额、不再触发配对（防递归）；已成对则不重复生成。
  final partnerCode = journeyBondPartnerOf(model.code);
  if (allowBond && partnerCode != null && !(game._bond?.active ?? false)) {
    final partners = _monsterSource(game)
        .where((m) => m.code == partnerCode && m.isBoss)
        .toList(growable: false);
    if (partners.isNotEmpty) {
      final offset = journeyBossArrivalSpacing(
          game, 'bond_pair_offset', kJourneyBondPairOffset);
      // 按一屏可视跨度排布：右侧放不下则改向左偏，避免边界钳制压扁间距。
      final pairX = position.x + offset <= game.worldSize - 60
          ? position.x + offset
          : position.x - offset;
      _summonEndlessBossAt(
        game,
        partners.first,
        Vector2(
          pairX.clamp(60.0, game.worldSize - 60),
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
Vector2 _endlessBossSpawnPos(
  JourneyFlameGame game, {
  List<Vector2> extraAnchors = const <Vector2>[],
}) {
  final configured =
      game.config?.endlessBossSpreadMinDist ?? kJourneyEndlessBossSpreadMinDist;
  // 独立妖王落点取一屏可视跨度，配置值更大时从配置。
  final minDist = math.max(configured, journeyBossVisibleSpan(game));
  final anchors = <Vector2>[
    for (final m in game.monsters)
      if (!m.isDead && m.model.isBoss) m.home,
    ...extraAnchors,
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
