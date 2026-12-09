part of 'journey_seed.dart';

// ---- 局外玩法种子 ----

/// 还魂复活功德基准价（journey_globals.revive_merit_base）；
/// 实际消耗 = 基准 × 当前角色等级，但封顶 [kJourneyReviveMeritCap]，
/// 单局 1 次（局内控制）。
const int kJourneyReviveMeritBase = 110;

/// 还魂复活功德封顶：基准价随角色等级增长后钳在此值，避免高等级天价
/// （journey_globals.revive_merit_cap 可覆盖）。
const int kJourneyReviveMeritCap = 5500;

/// 角色等级上限（journey_globals.char_level_cap 镜像；满级经验条恒满）。
const int kJourneyCharLevelCap = 99;

/// 开局铺场只数（journey_globals.initial_pack_size 镜像；0=关闭铺场）。
const int kJourneyInitialPackSize = 24;

/// 妖穴集中概率（journey_globals.spawn_den_ratio 镜像，0~1；
/// 刷怪点落入 demon_den 热区的比例）。
const double kJourneySpawnDenRatio = 0.35;

/// 波次关循环层精英混入比例（journey_battle_params.spawn.loop_elite_ratio
/// 镜像）：保护期后每次循环层刷怪抽精英的概率。
const double kJourneySpawnLoopEliteRatio = 0.18;

/// 主线精英波复刷周期（journey_battle_params.spawn.elite_wave_repeat_sec
/// 镜像）：时间轴精英波刷完后按该周期复刷。
const double kJourneyEliteWaveRepeatSec = 45;

/// 关卡同屏总量基准（journey_battle_params.spawn.story_monster_cap 镜像）：
/// 以首关地图面积为基准，运行时按面积放大，让各关怪物密度接近首关。
/// 附近密度由玩家附近刷怪上限与全图落点比例共同控制。
const int kJourneyStoryMonsterCap = 320;

/// 关卡总量缩放的基准地图边长：与首关 worldSize 对齐。
const double kJourneyStoryCapWorldBase = 3360;

/// 关卡同屏总量封顶：限制大地图实体数与遍历开销。
const int kJourneyStoryCapCeiling = 4000;

/// 关卡全图落点比例（journey_battle_params.spawn.story_far_spawn_ratio
/// 镜像）：命中的刷怪在全图均匀取点，其余落在玩家活动环带或妖穴热区。
const double kJourneyStoryFarSpawnRatio = 0.6;

/// 玩家活动环带的四边留白与开局内外径：关卡近环外推以此为起点，
/// 每日/无尽的环带落点与全图落点也复用同一留白口径。
const double kJourneyStoryFarEdgeMargin = 80;
const double kJourneyStoryRingInnerStart = 420;
const double kJourneyStoryRingOuterStart = 1200;

/// 关卡玩家环带的时间外推（journey_battle_params.spawn 同名参数镜像）：
/// 由开局环带线性外推到终局内外径，让新怪逐步铺向外圈；全图分流比例不变。
/// 0 秒时长表示不外推，始终用开局环带。
const double kJourneyStoryRingSpreadSec = 120;
const double kJourneyStoryRingInnerEnd = 1200;
const double kJourneyStoryRingOuterEnd = 2760;

/// 每日游历同屏怪物上限（journey_battle_params.spawn.daily_monster_cap 镜像）。
const int kJourneyDailyMonsterCap = 120;

/// 无尽妖潮同屏怪物上限（journey_battle_params.spawn.endless_monster_cap 镜像）。
const int kJourneyEndlessMonsterCap = 120;

/// 玩家附近刷怪上限（journey_battle_params.spawn.local_spawn_cap 镜像）：
/// 仅关卡模式生效：计数半径内非妖王怪达到该值即停刷，沿途冻结怪
/// 不占用当前位置的补怪额度。
const int kJourneyLocalSpawnCap = 140;

/// 局部刷怪计数半径（journey_battle_params.spawn.local_spawn_radius 镜像）：
/// 与离屏冻结距离对齐，半径内活跃怪计入局部上限。
const double kJourneyLocalSpawnRadius = 1400;

/// 妖王天赋点掉率（journey_globals.talent_drop_rate 镜像，0~1；
/// 末场伏诛判定命中后全账号共享天赋点池 +1；点池不设上限）。
const double kJourneyTalentDropRate = 0.10;

/// 妖王首次降临延迟（秒；journey_globals.boss_spawn_delay_sec 可覆盖）。
const int kJourneyBossSpawnDelaySec = 300;

/// 妖王降临倒计时提醒窗口（秒；journey_globals.boss_warn_sec 可覆盖）：
/// 剩余时间 ≤ 该值时罗盘位展示倒计时，0=关闭提醒。
const int kJourneyBossWarnSec = 10;

/// 妖王阵亡（多场战）到复活/新妖王降临的冷却（秒；
/// journey_globals.boss_respawn_cd_sec 可覆盖）：冷却期间罗盘位展示倒计时，
/// 归零后据点重生（如「三打白骨精」击败一场后等冷却再刷新）。
const int kJourneyBossRespawnCdSec = 10;

/// 妖王降临前的幻影预告时长（秒；journey_battle_params.boss
/// arrival_phantom_sec 可覆盖）：预告展示半透明虚影与读秒，
/// 归零后在原位替换为真身；0=关闭预告、按直接降临处理。
const double kJourneyBossArrivalPhantomSec = 5.0;

/// 幻影试炼入场成型参数（journey_battle_params.phantom 可覆盖）：
/// 角色等级 = 场次挑战难度 × 等级系数，钳到角色等级上限；
/// 维度槽等级由玩家在选卡次数预算内自由分配，不再随难度统一换算。
const double kJourneyPhantomLevelPerDifficulty = 1.5;

/// 幻影试炼场地边长、妖王落点距出生点的距离、降临倒计时（秒）。
const double kJourneyPhantomArenaSize = 1600.0;
const double kJourneyPhantomBossDist = 480.0;
const double kJourneyPhantomBossSpawnDelaySec = 10.0;

/// 幻影试炼解锁门槛：首次通关八十一难后开放。
const int kJourneyPhantomUnlockLevel = 81;

/// 前期发育保护期（秒；journey_globals.early_game_protect_sec 可覆盖）：
/// 期间只刷普通怪，留出发育窗口。
const int kJourneyEarlyGameProtectSec = 60;

/// 保护期结束后精英率每分钟增量（journey_globals.elite_rate_per_min
/// 可覆盖）；实际精英率随时间线性增长并钳到 [kJourneyEliteRateCap]。
const double kJourneyEliteRatePerMin = 0.06;

/// 精英率上限：后期仍保留普通怪，避免盘面全为精英。
const double kJourneyEliteRateCap = 0.60;

