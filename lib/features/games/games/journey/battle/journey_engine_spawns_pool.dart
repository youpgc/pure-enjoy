part of 'journey_flame_game.dart';

/// 精英登场门槛：角色等级未达 journey_globals.elite_min_lv（缺省 15）时，
/// 所有刷怪路径不产出精英；妖王独立降临，不受此门槛限制。
bool eliteSpawnUnlocked(JourneyFlameGame game) =>
    game._charLv >= (game.config?.eliteMinLv ?? kJourneyEliteMinLv);

/// 怪物池与妖王归属解析（远端配置优先、内置种子兜底）：

/// 怪物池：远端 journey_monsters 配置优先，内置种子兜底（SQL 未就绪
/// 或远端行缺失时保证可玩）。
/// - 关卡配置了波次：池=波次怪种 ∪ 本关妖王（波次全权定刷怪内容，
///   区域原著妖怪口径由配置保证）；
/// - 无波次：池=全部普通/精英 + 本关妖王（兜底全向刷怪）。
List<JourneyMonsterModel> _buildPool(JourneyFlameGame game) {
  final remote = game.config?.monsters ?? const <JourneyMonsterModel>[];
  final source = remote.isNotEmpty
      ? List<JourneyMonsterModel>.of(remote)
      : kJourneyMonsterSeed.map(JourneyMonsterModel.fromJson).toList();
  final bossCode = resolveBossCode(game);
  // 逐战编排时把所有场次妖王纳入池，避免后续场次换妖而池里没有该怪。
  final levelId = game.level.id;
  final fightCodes = levelId.isEmpty
      ? const <String>{}
      : game.config?.bossFightsOf(levelId).map((f) => f.bossCode).toSet() ??
          const <String>{};
  final boss = source
      .where((m) =>
          m.isBoss && (m.code == bossCode || fightCodes.contains(m.code)))
      .toList(growable: false);
  if (game.runtime.waves.isNotEmpty) {
    // 波次关：池=波次怪种（映射断裂的行已在 config service 过滤）∪ 妖王
    final waveCodes = <String>{for (final w in game.runtime.waves) w.monsterCode};
    final mobs = source
        .where((m) => !m.isBoss && waveCodes.contains(m.code))
        .toList();
    return <JourneyMonsterModel>[...mobs, ...boss];
  }
  return source
      .where((m) => !m.isBoss || m.code == bossCode || fightCodes.contains(m.code))
      .toList();
}

/// 本关妖王编码：
/// - 无尽/游历（虚拟关 kind=endless/daily）：无妖王模式，恒 null；
/// - 关卡级 boss_code（journey_levels.boss_code）优先：非空即本关妖王
///   （车迟国三关借此各挂虎力/鹿力/羊力，空串=本关显式无妖王战）；
/// - 关卡未配：取区域 boss_code（NULL=原著无妖章回，引擎走「西行里程」口径）；
/// - 远端未就绪/内置兜底快照：回落关卡号区间映射（保可玩）。
String? resolveBossCode(JourneyFlameGame game) {
  if (_isEndless(game) || _isDaily(game)) return null;
  // 幻影试炼：幻影本体取场次配置的 phantom_code（关卡 boss_code 亦同值）。
  if (_isPhantom(game)) {
    final configured = game.phantomStage?.phantomCode;
    if (configured != null && configured.isNotEmpty) return configured;
    final levelBoss = game.level.bossCode;
    return (levelBoss == null || levelBoss.isEmpty) ? null : levelBoss;
  }
  final levelBoss = game.level.bossCode;
  // 关卡显式配置优先：空串=本关无妖王战（走西行里程），非空=覆盖本段妖王。
  if (levelBoss != null) return levelBoss.isEmpty ? null : levelBoss;
  final region = game.config?.regionOf(game.level.regionCode);
  if (game.config?.fromSeed != true && region != null) {
    final configured = region.bossCode;
    return (configured != null && configured.isNotEmpty) ? configured : null;
  }
  return _fallbackBossCode(game.level.levelNo);
}

/// 兜底映射：区域配置未就绪时按关卡区间取妖王（近似原著章回；
/// 无妖章回返回 null，走西行里程口径，与远端 boss_code=NULL 语义一致）。
String? _fallbackBossCode(int levelNo) {
  if (levelNo <= 4) return null; // 序章·长安
  if (levelNo <= 7) return 'yin_jiangjun'; // 双叉岭·寅将军
  if (levelNo <= 9) return null; // 五行山/鹰愁涧
  if (levelNo <= 11) return 'heixiong_jing'; // 黑风山·黑熊精
  if (levelNo <= 12) return null; // 高老庄
  if (levelNo <= 14) return 'huangfeng_jing'; // 黄风岭·黄风怪
  if (levelNo <= 19) return null; // 流沙河/五庄观
  return 'baigu_jing'; // 白虎岭起
}

JourneyMonsterModel? _bossOfRegion(JourneyFlameGame game) =>
    bossModelForFight(game, 1);

/// 按场次解析妖王模型：journey_level_boss_fights 有该场编排则按 boss_code
/// 取（可同关逐场不同妖王）；无编排行时回落现有三级解析，行为与改造前一致。
JourneyMonsterModel? bossModelForFight(
  JourneyFlameGame game,
  int fightNo,
) {
  final source = _monsterSource(game);
  final levelId = game.level.id;
  final fight = levelId.isEmpty
      ? null
      : game.config?.bossFightAt(levelId, fightNo);
  final code = fight?.bossCode ?? resolveBossCode(game);
  if (code == null) return null;
  for (final m in source) {
    if (m.code == code && m.isBoss) return m;
  }
  return null;
}

/// 当前场次的彩蛋/剧情标签（编排表 note）；无编排返回空串。
String bossFightNote(JourneyFlameGame game, int fightNo) {
  final levelId = game.level.id;
  if (levelId.isEmpty) return '';
  return game.config?.bossFightAt(levelId, fightNo)?.note ?? '';
}

/// 怪物全源（远端优先，种子兜底）：主线按 code 取关卡妖王、妖潮期
/// 从全池随机取妖王共用；无尽刷怪池不含妖王，妖王取怪须走全源。
List<JourneyMonsterModel> _monsterSource(JourneyFlameGame game) {
  final remote = game.config?.monsters ?? const <JourneyMonsterModel>[];
  return remote.isNotEmpty
      ? List<JourneyMonsterModel>.of(remote)
      : kJourneyMonsterSeed.map(JourneyMonsterModel.fromJson).toList();
}

/// 经验池兜底曲线：后台未配该波或新列未部署时，按波号推演每波总量、
/// 精英数与强度倍率，保证「每波 50~120 只、每波有精英」的节奏始终成立。
/// 总量与倍率都用整数算式取整，和后台、线上配置同口径：浮点累加在
/// 半整数边界会取整偏 1 只，整数算式不受表示误差影响。
int endlessWaveCount(int waveNo) =>
    math.min(120, (505 + 7 * (waveNo - 1)) ~/ 10);

int endlessEliteCount(int waveNo) => math.min(14, 2 + waveNo ~/ 8);

double endlessWaveBuff(int waveNo) => (100 + 3 * waveNo) / 100;

/// 分阶怪池：等级与波次双因子换挡——精英段按换挡档取对应经验档，
/// 普通段按换挡档抬高血量门槛，战力成长可先于波次进度进入高档位；
/// 高档位仍能回落到全池，避免候选为空时断刷。
List<JourneyMonsterModel> endlessTierPool(
  JourneyFlameGame game, {
  required int waveNo,
  required bool elite,
}) {
  final all = game.pool.where((m) => !m.isBoss).toList(growable: false);
  final tier = _endlessTier(game, waveNo).round();
  if (elite) {
    final lo = tier <= 10 ? 0 : (tier <= 60 ? 40 : 120);
    final hi = tier <= 10 ? 35 : (tier <= 60 ? 120 : 200);
    final band = all
        .where((m) => m.isElite && m.expDrop >= lo && m.expDrop <= hi)
        .toList(growable: false);
    if (band.isNotEmpty) return band;
    return all.where((m) => m.isElite).toList(growable: false);
  }
  final commons = all.where((m) => !m.isElite).toList(growable: false);
  final hpGain =
      game.battleNum('endless', 'common_hp_gain', kJourneyCommonHpGain);
  final hpGate = 200 + tier * hpGain;
  if (tier < 40) {
    final low =
        commons.where((m) => m.baseHp <= hpGate).toList(growable: false);
    if (low.isNotEmpty) return low;
  }
  return commons.isNotEmpty ? commons : all;
}

/// 兜底刷怪选怪（波次缺失时的遭遇战来源）：
/// - 精英等级门槛：未达 elite_min_lv 全程不产出精英，只走普通怪；
/// - 生态轮换（角色等级分带线 10/16/26，分档血量阈值 600/大型血线，
///   在精英门槛之上生效）——精英登场分阶：10 级前只小型精英、
///   26 级前不见大型精英、之后全量；
///   大型血线由后台配置（默认 1600），下调后 20 级窗口即可遭遇高经验精英，
///   低级不撞顶阶精英、高级不刷低阶小精英；
/// - 普怪退场曲线：16 级起出现概率线性衰减、26 级绝迹（只刷精英）。
///   能力上升后小怪不再刷，遭遇战换成可秒杀的精英——爽感锚点迁移；
///   铺场（allowElite=false）与保护期不受轮换影响；
/// - 保护期内不产生精英；保护期过后按局内时间线性增长并钳上限
///   （分带轮换之外的既有精英率口径）。
JourneyMonsterModel? _pickMonster(
  JourneyFlameGame game, {
  bool allowElite = true,
}) {
  final pool = game.pool.where((m) => !m.isBoss).toList();
  if (pool.isEmpty) return null;
  final protectSec =
      (game.config?.earlyGameProtectSec ?? kJourneyEarlyGameProtectSec)
          .toDouble();
  final elapsed = game._elapsed;
  final charLv = game._charLv;
  final eliteLargeHp =
      game.config?.ecoEliteLargeHp ?? kJourneyEcoEliteLargeHp;
  final eliteInLv = game.config?.ecoEliteInLv ?? kJourneyEcoEliteInLv;
  final eliteMidHp = game.config?.ecoEliteMidHp ?? kJourneyEcoEliteMidHp;
  final fadeLv = game.config?.ecoCommonFadeLv ?? kJourneyEcoCommonFadeLv;
  final outLv = game.config?.ecoCommonOutLv ?? kJourneyEcoCommonOutLv;
  final eliteReady = allowElite && eliteSpawnUnlocked(game);
  final elites = eliteReady
      ? _ecologyElitePool(
          pool,
          charLv,
          eliteLargeHp,
          eliteInLv: eliteInLv,
          eliteMidHp: eliteMidHp,
          commonOutLv: outLv,
        )
      : <JourneyMonsterModel>[];

  // 渐退分母为零时退回全普通怪，避免配置倒置导致除零或负占比。
  final fadeSpan = outLv - fadeLv;
  final pCommon = (eliteReady &&
          elapsed >= protectSec &&
          charLv > fadeLv &&
          fadeSpan > 0)
      ? (1.0 - (charLv - fadeLv) / fadeSpan).clamp(0.0, 1.0)
      : 1.0;
  if (pCommon < 1.0 &&
      elites.isNotEmpty &&
      game.rng.nextDouble() >= pCommon) {
    return elites[game.rng.nextInt(elites.length)];
  }

  final eliteRate = (elapsed < protectSec || !eliteReady)
      ? 0.0
      : (((elapsed - protectSec) / 60.0) *
              (game.config?.eliteRatePerMin ?? kJourneyEliteRatePerMin))
          .clamp(0.0, game.config?.eliteRateCap ?? kJourneyEliteRateCap);
  if (eliteRate > 0 && elites.isNotEmpty && game.rng.nextDouble() < eliteRate) {
    return elites[game.rng.nextInt(elites.length)];
  }
  // 普通怪单独取样：保护期内排除高血「伪普通」怪，未命中精英率时
  // 也不把精英混进随机结果
  final commons = pool
      .where((m) => !m.isElite && (elapsed >= protectSec || m.baseHp <= 200))
      .toList();
  final fallback = pool.where((m) => !m.isElite).toList();
  final candidates = commons.isNotEmpty
      ? commons
      : (fallback.isNotEmpty ? fallback : pool);
  return candidates[game.rng.nextInt(candidates.length)];
}

/// 波次关精英供给池：严格取本关配置精英（波次怪种 ∪ 本关妖王，排除妖王），
/// 保持本关原著怪种口径，不跨章节回落全源。精英槽怪种由配置保证为精英，
/// 循环层混入与精英波复刷均从本池取，供给完全由关卡配置驱动。
/// 复用生态分阶，避免低等级撞上顶阶精英。
JourneyMonsterModel? _pickWaveElite(JourneyFlameGame game) {
  final largeHp = game.config?.ecoEliteLargeHp ?? kJourneyEcoEliteLargeHp;
  final local = _ecologyElitePool(
    game.pool.where((m) => !m.isBoss).toList(),
    game._charLv,
    largeHp,
    eliteInLv: game.config?.ecoEliteInLv ?? kJourneyEcoEliteInLv,
    eliteMidHp: game.config?.ecoEliteMidHp ?? kJourneyEcoEliteMidHp,
    commonOutLv: game.config?.ecoCommonOutLv ?? kJourneyEcoCommonOutLv,
  );
  return local.isEmpty ? null : local[game.rng.nextInt(local.length)];
}

/// 生态轮换精英分阶池：按角色等级限定登场档位（小型 ≤中型血线 /
/// 中型 ≤大型血线 / 大型 >大型血线）；分档线均由后台配置，分档为空时
/// 回落全量精英池防死局。
List<JourneyMonsterModel> _ecologyElitePool(
  List<JourneyMonsterModel> pool,
  int charLv,
  double largeHp, {
  int eliteInLv = kJourneyEcoEliteInLv,
  double eliteMidHp = kJourneyEcoEliteMidHp,
  int commonOutLv = kJourneyEcoCommonOutLv,
}) {
  final elites = pool.where((m) => m.isElite).toList();
  if (elites.isEmpty) return elites;
  final band = charLv < eliteInLv
      ? elites.where((m) => m.baseHp <= eliteMidHp).toList()
      : charLv < commonOutLv
          ? elites.where((m) => m.baseHp <= largeHp).toList()
          : elites;
  return band.isNotEmpty ? band : elites;
}

