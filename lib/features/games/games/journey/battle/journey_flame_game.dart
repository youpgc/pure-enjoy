import 'dart:async' as dart_async; // 别名避开 flame 同名 Timer，经验条动画用
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flame/components.dart';
import 'package:flame/experimental.dart' show Rectangle;
import 'package:flame/game.dart';
import 'package:flame/particles.dart';
import 'package:flutter/material.dart' hide Colors;
import 'package:flutter/scheduler.dart' show SchedulerBinding, SchedulerPhase;

import '../../../../../services/error_reporter.dart';
import '../models/journey_models.dart';
import '../services/journey_config_service.dart';
import '../services/journey_progress_service.dart';
import '../services/journey_seed.dart';
import 'journey_battle_controller.dart';
import 'journey_sprites.dart';

part 'journey_engine_world.dart';
part 'journey_engine_setup.dart';
part 'journey_engine_player.dart';
part 'journey_engine_monster_effects.dart';
part 'journey_boss_skill_layer.dart';
part 'journey_engine_boss_skill_effects.dart';
part 'journey_engine_boss_skills.dart';
part 'journey_engine_boss_skills_new.dart';
part 'journey_engine_monsters.dart';
part 'journey_engine_monster_boss_state.dart';
part 'journey_engine_monster_visuals.dart';
part 'journey_engine_boss_arrival.dart';
part 'journey_engine_boss_hud.dart';
part 'journey_engine_config_access.dart';
part 'journey_engine_abilities.dart';
part 'journey_engine_ability_state.dart';
part 'journey_engine_weapons.dart';
part 'journey_engine_slot_attributes.dart';
part 'journey_engine_blade_hits.dart';
part 'journey_engine_hp_scaling.dart';
part 'journey_engine_supersonic.dart';
part 'journey_engine_heavy_strike.dart';
part 'journey_engine_burden.dart';
part 'journey_engine_attack_units.dart';
part 'journey_engine_attack_models.dart';
part 'journey_engine_attack_forms.dart';
part 'journey_engine_attack_beam_fx.dart';
part 'journey_weapon_render.dart';
part 'journey_engine_slot_display.dart';
part 'journey_engine_choices.dart';
part 'journey_weapon_effect_texts.dart';
part 'journey_engine_kit.dart';
part 'journey_engine_lifecycle.dart';
part 'journey_engine_fx.dart';
part 'journey_engine_fx_glyphs.dart';
part 'journey_engine_fx_presets.dart';
part 'journey_engine_fx_textures.dart';
part 'journey_engine_particle_fx.dart';
part 'journey_engine_particle_kinds.dart';
part 'journey_engine_particle_shapes.dart';
part 'journey_engine_visibility.dart';
part 'journey_engine_loot.dart';
part 'journey_engine_damage.dart';
part 'journey_engine_shield.dart';
part 'journey_engine_execute.dart';
part 'journey_engine_spawns.dart';
part 'journey_engine_spawn_gate.dart';
part 'journey_engine_spawns_elite.dart';
part 'journey_engine_spawns_pool.dart';
part 'journey_engine_endless.dart';
part 'journey_engine_phantom.dart';
part 'journey_engine_monster_sleep.dart';
part 'journey_engine_interact.dart';
part 'journey_engine_grid.dart';
part 'journey_engine_exp.dart';
part 'journey_engine_minimap.dart';
part 'journey_engine_bounds.dart';
part 'journey_engine_curve.dart';
part 'journey_engine_growth.dart';
part 'journey_engine_autohunt.dart';

/// 西行·Flame 对局主类：平铺大地图全向自由探索，环绕法宝周期收割；
/// 妖王驻守地图据点，循罗盘击杀通关，接触伤害全局 0.5s 节拍。
class JourneyFlameGame extends FlameGame
    with
        JourneyWeaponMixin,
        JourneyDamageTickMixin,
        JourneyLootMixin,
        JourneySpawnMixin,
        JourneyResumeGateMixin,
        JourneyAbilityStateMixin
    implements JourneyWeaponHost {
  JourneyFlameGame({
    required this.level,
    required this.character,
    required this.controller,
    this.loadout = const JourneyLoadout(),
    this.monsterCap = 120,
    this.config,
    this.runtime = const JourneyLevelRuntime(),
  });
  final JourneyLevelModel level;
  final JourneyCharacterModel character;
  @override
  final JourneyBattleController controller;
  final JourneyLoadout loadout;

  /// 配置快照引用：怪物池/区域（boss_code）配置化数据源；null=内置兜底。
  final JourneyConfigSnapshot? config;

  /// 单关运行时配置（波次/热区/参照物，按 level_id 从远端拉取）。
  /// 空配置 → 引擎走兜底全向刷怪。
  final JourneyLevelRuntime runtime;

  /// 同屏怪物实体上限的构造期兜底：由 journey_globals.monster_cap 下发，
  /// 对局中每日/无尽取 spawn 组上限、关卡改走玩家附近活跃怪门控。
  final int monsterCap;

  /// 试炼幻影当前场次配置（由 phantomStageCode 回查配置快照）。
  JourneyPhantomStageModel? phantomStage;

  /// 试炼幻影护卫重召状态：剩余可重召次数、冷却计时、是否已触发本轮重召。
  int phantomRecallLeft = 0;
  double phantomRecallCd = 0;
  bool _phantomRecallArmed = false;

  /// 平铺大地图边长：全向可走，规模随关号递增（配置化随 SQL 批次落地）；
  /// 无尽妖潮用小地图（2000）保持遭遇密度，试炼幻影用独立小场地。
  double get worldSize => _isPhantom(this)
      ? battleNum('phantom', 'arena_size', kJourneyPhantomArenaSize)
      : _isEndless(this)
          ? 2000
          : 3200 + level.levelNo * 160.0;

  /// 妖王据点坐标（开局确定性生成，远离出生点）。
  late final Vector2 bossPos;

  /// 进局时出生点到据点的距离（罗盘接近度基准）。
  double bossStartDist = 1;

  @override
  late JourneyPlayerComponent player;
  final List<JourneyMonsterComponent> monsters = <JourneyMonsterComponent>[];
  final List<JourneyPickupComponent> pickups = <JourneyPickupComponent>[];

  /// 远怪挂摘休眠调度计时（0.2 秒一轮，摊平批量摘挂）。
  double _monsterSleepTimer = 0;

  late List<JourneyMonsterModel> pool;
  JourneyMonsterModel? bossModel;
  JourneyMonsterComponent? boss;

  /// 降临预告虚影（纯表现，不参与战斗）；真身降临时由引擎撤除。
  JourneyBossArrivalPhantom? bossArrivalPhantom;

  /// 无尽妖潮降临预约：幻影期间先定怪与落点，归零再落真身。
  _EndlessBossArrival? _endlessBossArrival;

  /// 大血条当前展示的妖王队列（最多三条，顺序稳定）：一只一条横幅；
  /// 在列妖王不因走位重排，新进按优先级插入，退出后其余顺位上移。
  final List<JourneyMonsterComponent> hudTrackedBosses =
      <JourneyMonsterComponent>[];

  /// 妖王接战序号：每次进入交战态递增，作为「最新交战」的选取依据。
  int bossEngageSeq = 0;

  late final math.Random rng = math.Random(level.levelNo);

  // ---- 运行状态 ----
  double _elapsed = 0, _exp = 0, _expNeed = 12;

  /// 满级经验累计标记：满级瞬间经验归零、分母改显 max，此后额外经验
  /// 继续入账并封顶数值上限，不再升级。等级上限提高时该态可退出，
  /// 经验回到常规需求曲线（预留给等级上限突破等扩展）。
  bool _postMaxExpAccumulating = false;

  /// 妖王首次降临倒计时（秒）：0 = 本关无据点妖王或妖王已降临。
  double _bossSpawnCountdown = 0;

  /// 妖王阵亡后到复活/新妖王降临的冷却倒计时（秒）：0 = 无冷却/非多场战。
  double _bossRespawnCountdown = 0;
  int _charLv = 1, _kills = 0, _meritCoins = 0;

  /// 已达成境界档位（进局从 0 档起，突破只结增量；结算在 exp part）。
  int _realmReached = 0;

  /// 西行里程累计（世界单位，1 里=25 单位）：玩家本局实际净位移之和。
  /// 无妖主线章回（非每日游历）以「里程达标」为通关口径，
  /// 挂机/定身/撞墙不累计，替代旧的纯时长坚持口径。
  double traveledUnits = 0;

  /// 汲取滑动窗口：记录最近 1s 内每次实际回复的（时刻, 数值），合计钳到
  /// 最大生命 10%，防多目标高频命中的叠乘失控；时刻与 _elapsed 同源，
  /// 暂停期同步冻结。
  final List<(double, double)> _lifestealHeals = <(double, double)>[];

  /// 分类型击杀累计（monster_code → 本局次数；击杀图鉴上报源）。
  final Map<String, int> killsByCode = <String, int>{};
  bool _ended = false;
  bool get isEnded => _ended;

  /// 引擎真实角色等级（连升时 hud.level 由两段式动画延迟同步，
  /// 续弹弹窗标题取此值避免显示滞后一级）。
  int get charLevel => _charLv;

  /// 本局有效时长（秒）：暂停、升级选卡与等待摇杆接管期间不累计。
  double get elapsedSec => _elapsed;

  /// 待结算的升级次数（连升时不堆叠弹窗，逐个出卡）。
  int _pendingLevelUps = 0;

  /// 升级选卡导致的引擎暂停（区别于暂停键），最后一张选完才恢复。
  bool _pausedByLevelUp = false;

  /// 引擎当前是否因升级选卡而暂停（暂停键恢复时需据此跳过 resume，
  /// 否则选卡期间世界会被误恢复运行）。
  bool get isPausedForLevelUp => _pausedByLevelUp;

  // 全图追猎（仅无尽，局外开关 + 本波剩余数/血量条件达成时开启，波末自动关闭；详见 autohunt part）
  bool autoHuntSetting = false, _autoHuntActive = false;

  /// 当前妖王战场次（0-based；bossFights>1 时打完一场增强再战）。
  int _bossStage = 0;

  /// 能力派发上下文：派发某个能力期间，monsterParam 优先读该能力专属参数。
  /// 仅在同步派发窗口内置位，派发结束即清除，避免跨能力串值。
  ({String monsterCode, String abilityKey})? _abilityParamContext;

  /// 妖王伏诛（末场击杀后）：等待玩家抉择「结算离开/继续游玩」；
  /// 继续游玩后无妖王（罗盘距离导航已移除），循环刷怪照常成长。
  bool _bossDefeated = false;

  /// 无尽妖潮末波终局结算已排程（防每帧重复挂延时定时器）。
  bool _endlessSettleScheduled = false;

  /// 妖王是否已伏诛（暂停面板「提前结算」按钮显隐依据）。
  bool get bossDefeated => _bossDefeated;

  /// 悟空「大圣威压」：击杀触发的短暂转速增益剩余时间。
  double _wukongBuffTimer = 0;

  // 角色专属天赋·特殊能力状态字段见 JourneyAbilityStateMixin（ability_state part）。

  /// 计时槽冷却快照的 HUD 同步节流累加器（20fps）。
  double _slotCdSyncTimer = 0;

  /// 环绕旋转方向（局外设置）：1=顺时针，-1=逆时针；对局页进局时注入。
  double spinDirection = 1.0;

  // ---- 经验条两段式动画（exp part 驱动）----
  /// 待播放「充满→归零」的升级段数（连升排队，逐段播放）。
  int _expFillPending = 0;

  /// 当前段充满→归零的定时器（null=无段在播；UI 写入口径见 exp part）。
  dart_async.Timer? _expFillTimer;

  /// 小地图采样计时（minimap part）：0.25s 一次。
  double _minimapTimer = 0;

  // ---- 暴击体系（§8）----
  /// 暴击率（局外天赋注入+局内暴击维度槽，引擎钳 ≤0.60）与暴击伤害
  /// 乘区（基准 1.5，天赋化形/局内暴伤槽增量，钳 [1.0, 2.0]）。
  @override
  double critRate = 0;
  @override
  double critDamage = 1.5;

  /// 通用战斗参数·数值（journey_battle_params 后台配置；未配置回落 [fallback]）。
  /// [group]/[key] 定位参数，内置常量兜底保证未配置行为不变。
  @override
  double battleNum(String group, String key, double fallback) =>
      config?.battleNum(group, key, fallback) ?? fallback;

  /// 维度槽定义缓存（slotDefMap 惰性构建一次；对局内配置不变）。
  Map<String, JourneySlotDefModel>? _slotDefCache;

  @override
  JourneySlotDefModel? slotDefOf(String code) {
    final map = _slotDefCache ??= config?.slotDefMap() ?? const {};
    return map[code];
  }

  // ---- 特效触发法宝（§6）----
  /// 已激活的触发型法宝（kunxian_rope/fanshang_thorns/baoji_thunder）。
  final Set<String> effectWeapons = <String>{};

  /// 特效渲染层（浮动文字/闪电连线/破坏残屑），world 内置顶。
  late final JourneyFxLayer fxLayer = JourneyFxLayer(this);

  /// 妖王技能实体层（弹道/预警/领域），挂载于特效层之下。
  late final JourneyBossSkillLayer bossSkillLayer = JourneyBossSkillLayer(this);

  /// 并行攻击单位：图鉴已解锁常规法宝按 attack_kind 常驻攻击；
  /// 组件在 setupWorld 挂载，进局装配完成后由 rebuild 填充单位。
  JourneyAttackUnits? attackUnits;

  /// 空间哈希网格（节点12 性能）：每帧重建，武器/接触伤害只查附近候选。
  final JourneySpatialGrid spatialGrid = JourneySpatialGrid();

  // ---- 参照物运行时状态（§7/§2）----
  /// 参照物破坏标记（下标对齐 runtime.mapObjects）。
  late List<bool> _mapObjDead;

  /// 可击破参照物剩余血量（仅 kind=breakable 且 hp>0 的行；
  /// 行 hp<=0 未入表=一击破坏）。
  final Map<int, double> _mapObjHp = <int, double>{};

  /// 已触发的里程碑参照物（同一参照物只报一次）。
  final Set<int> _milestoneHit = <int>{};

  /// 参照物按扇叶独立命中豁免（时长取 weapon.hit_cd）：
  /// 无豁免时高伤一帧即破坏，hp 配置失去「累积破坏」意义。
  final Map<int, List<double>> _mapObjHitCd = <int, List<double>>{};

  // ---- 还魂复活（§3）/ 宝箱炼化（§6）----
  /// 本局剩余还魂次数（还魂丹口径：功德直接购买，单局 1 次）。
  int revivesLeft = 1;

  /// 还魂确认弹窗占用标记（防 takeDamage 重入连弹）。
  bool _revivePending = false;

  /// 本局是否已炼化（宝箱流水线一次性；渲染变化由对局页承接）。
  bool evolved = false;

  /// 炼化伤害倍率（配方 evo_mult 后台可配，炼化时写入；
  /// 品阶刷新持续乘算，保证增幅不因升级刷新而丢失）。
  double evoMult = 1.6;

  /// 炼化确认弹窗占用标记。
  bool _alchemyPending = false;

  /// 上一次三选一展示但未被选中的非基础卡键（维度槽/被动/触发）。
  /// 下次抽卡轮空一轮，避免同类卡连续出现；基础属性卡不受限。
  final Set<String> _lastShownUnpicked = <String>{};

  /// 本次三选一展示的非基础卡键；选卡时据此刷新轮空集合。
  Set<String> _currentShownNonBase = <String>{};

  // ---- 周身环绕武器（电风扇模型）----
  /// 初始武器（角色特性法宝，1 件）从角色容器延伸到外环旋转收割。
  /// 6 主动槽=维度槽（属性/特效）：初始武器占 1 特效槽，空槽由三选一
  /// 「习得」卡填入，各维度带等级上限（journey_weapon_slots 配置）；
  /// 被动加持占被动槽 6 格。
  @override
  JourneyWeaponArm? weaponArm;

  /// 初始武器编码（环绕渲染取该武器纯内容 SVG）。
  late final String weaponCode = character.weaponCode;

  /// 武器维度槽（≤6：初始特效槽 + 习得维度）。
  @override
  final List<JourneyWeaponSlot> weaponSlots = <JourneyWeaponSlot>[];
  final List<String> passiveSlotCodes = <String>[]; // 被动槽（≤6）

  @override
  double spinAmp = 1.0; // 全局转速加成乘区

  /// 扇叶数：1 条本体扇叶 + 分身槽每级 1 条分身（等角间隔，命中同效；
  /// 兜底 seed 无 clone 行时=1）；身外身法增益期间临时 +1 分身扇叶。
  /// 单局上限：分身≤5，总扇叶（本体+分身）≤6（运营可配 clone 上限 5）。
  int get bladeCount => math.min(
        1 + slotLevel('clone') + (_shenfenTimer > 0 ? 1 : 0),
        kJourneyMaxBlades,
      );

  // ---- 局内成长（三选一应用的加成）----
  @override
  double damageAmp = 1.0;

  /// 攻击力%合计（伤害公式固定：与武器增伤%加法合流进 damageAmpTotal）。
  double attackAmp = 0;

  /// 额外增伤合计：累加提供通用增伤的被动法宝（当前为舍利子），
  /// 对所有伤害通道通用（含绕开命中链的毒/灼烧/领域/反震/荆棘）。
  /// 与武器增伤（damageAmp）分轨：武器增伤只加成武器伤害，额外增伤加成全部。
  double extraAmp = 0;

  /// 试炼幻影进场攻击加成：成型后写入，按最终属性等比放大攻击基数。
  double phantomAttackBoost = 0;
  @override
  double moveSpeedAmp = 1.0;

  /// 等级成长累计的基础攻击力（每级叠加，独立于法宝品阶）。
  double levelAttackTotal = 0;

  /// 攻击力成长卡累计值（钳在 attackUpgradeCap 内）。
  double cardAttackTotal = 0;

  /// 经验获取乘区（八戒「贪食」光环）。
  double expAmp = 1.0;

  /// 角色法宝内置基准伤害（分级表缺失时的兜底，_buildStarterArm 写入）。
  double weaponBaseDamage = 14.0;

  @override
  Future<void> onLoad() async {
    pool = _buildPool(this);
    // 每日游历按图怪物池（journey_daily_maps.monster_pool，后台逐图可配；
    // 空=内置全怪池兜底）：非空时过滤刷怪池（妖王本就被 _buildPool 排除）；
    // 过滤后空池（怪种失效/误配妖王）回落全池并上报，保「配置断裂可玩」
    if (_isDaily(this)) {
      final codes = config?.dailyMapOf(level.regionCode)?.monsterPool;
      if (codes != null && codes.isNotEmpty) {
        final filtered =
            pool.where((m) => codes.contains(m.code)).toList(growable: true);
        if (filtered.isNotEmpty) {
          pool = filtered;
        } else {
          ErrorReporter.reportMessage(
            '每日游历 ${level.regionCode} 怪物池全部失效，回落全怪池',
            module: 'games',
            level: 'warning',
          );
        }
      }
    }
    // 试炼幻影：先回查场次配置（强度/护卫/重召依赖），再解析妖王降临。
    initPhantomStage();
    bossModel = _bossOfRegion(this);
    initWaveProgress(this);

    await JourneyFxTextures.ensureInitialized();
    setupWorld();

    // 妖王首次降临倒计时：试炼幻影用自己的降临延迟，末段沿用降临幻影预告；
    // 其余模式按全局延迟留出发育窗口。
    _bossSpawnCountdown = bossModel == null
        ? 0
        : (_isPhantom(this)
            ? battleNum('phantom', 'boss_spawn_delay_sec',
                kJourneyPhantomBossSpawnDelaySec)
            : (config?.bossSpawnDelaySec ?? kJourneyBossSpawnDelaySec))
            .toDouble();
    // 其余模式照常铺场；试炼幻影护卫在入场成型后布置，强度按成型等级结算。
    if (!_isPhantom(this)) {
      seedInitialPack(this);
    }
    // 面包屑铜钱：沿出生点→据点直线均匀撒 6 枚（无妖章回落随机方向）
    _seedBreadcrumbCoins();
    // 无尽妖潮 / 每日游历：进场即亮「功成」结算钮（随时可主动结算，按当前
    // 进度入账）；HUD 通知调度到帧尾（onLoad 处于构建期，防 markNeedsBuild）
    if (_isEndless(this) || _isDaily(this)) {
      _bossDefeated = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        controller.hud.bossDefeated.value = true;
      });
    }
    // 先建立角色武器臂（分身起步 1），再叠光环与天赋注入
    _buildStarterArm();
    _applyCharacterKit();
    _applyLoadout();
    // 试炼幻影：按场次属性提升与进场自选注入（预置槽/法宝），再按难度补齐等级。
    applyPhantomLoadout();
    applyPhantomMaturity();
    // 护卫在成型后铺场，血量按成型等级结算，与降临幻影强度同源。
    if (_isPhantom(this)) {
      seedPhantomGuards();
    }
    // 并行攻击单位在环绕臂与局外注入完成后构建（数值依赖 _charLv 与 config）。
    attackUnits?.rebuild();

    // onLoad 发生于 GameWidget 挂载（构建）期：HUD 通知一律调度到帧尾，
    // 防 ValueListenableBuilder markNeedsBuild during build 异常
    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.hud.maxHp.value = player.maxHp;
      controller.hud.hp.value = player.hp;
      controller.hud.shield.value = player.shield;
      controller.hud.realmTitle.value = realmTitle;
      // 无妖章回（原著无妖）：罗盘位口径分派——每日游历不展示通关条件/提示
      // （进图即亮「功成」、随时可结算）；无妖主线章回=西行里程（位移累计，挂机不可达成）
      controller.hud.hasBoss.value = bossModel != null;
      if (bossModel == null && !_isDaily(this) && !_isEndless(this)) {
        controller.hud.travelBased.value = true;
        controller.hud.travelLeft.value = travelTargetLi;
      }
      controller.hud.bossStartDist.value = bossStartDist;
    });
  }

  @override
  void update(double dt) {
    // 布局期防护：GameWidget 布局期的 resize 空刷（dt=0 tick）可能同步跑
    // update，此时写 HUD ValueNotifier 会触发 markNeedsBuild during build
    // （错误日志#1）；该 tick 无推进，直接跳过。
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      return;
    }
    // dt=0 的空 tick 来自 GameWidget 布局期的 resize 刷新（发生在 Flutter
    // build 阶段内）。引擎状态全部是积分型（计时器累加/位移步进），0 步进
    // 无需刷新；若照常执行，拾取判定/妖王生成/通关结算等副作用会在 build
    // 阶段弹出 UI 或触发 HUD 通知，导致 markNeedsBuild during build 异常。
    if (dt <= 0) return;
    // 等待摇杆接管：引擎循环已恢复以维持画布持续重绘（避免透明画布露出
    // 底色呈灰屏），但世界推进仍冻结，直到玩家按摇杆解除门禁。
    if (resumeOnJoystick) return;
    super.update(dt);
    if (_wukongBuffTimer > 0) {
      _wukongBuffTimer -= dt;
    }
    // 特殊能力计时递减：身外身法增益窗口 / 铜皮铁骨减伤窗口
    if (_shenfenTimer > 0) _shenfenTimer -= dt;
    if (_bajieGuard > 0) _bajieGuard -= dt;
    tickAutoHunt(this); // 全图追猎：逐帧判定，波末/选卡期关闭
    if (_ended || _pendingLevelUps > 0) return;
    _elapsed += dt;

    tickAbilities(dt);

    // 无妖章回收口：满足通关条件后罗盘位归零隐藏，结算按钮亮起，
    // 游玩照常（不主动结算，由玩家决定）
    // 每日游历不做通关条件限制/提示（进图即亮「功成」、随时可结算），
    // 不进入里程口径；仅无妖主线章回按西行里程亮结算按钮（挂机/定身无里程不可达成）
    if (bossModel == null &&
        !_isEndless(this) &&
        !_isDaily(this) &&
        !_isPhantom(this)) {
      final target = travelTargetLi;
      final unitsPerLi = battleNum('player', 'units_per_li', 25);
      final left =
          (target - traveledUnits / unitsPerLi).ceil().clamp(0, target);
      if (left != controller.hud.travelLeft.value) {
        controller.hud.travelLeft.value = left;
      }
      if (traveledUnits >= target * unitsPerLi && !_bossDefeated) {
        _markClearedAvailable('西行功成');
      }
    }

    tickBossSpawnCountdown(this, dt);
    // 妖王阵亡冷却（多场战）：归零后据点重生并播「妖王降临」横幅
    tickBossRespawnCountdown(this, dt);
    // 无尽妖潮幻影到期：按预约的怪与落点替换为真身
    tickEndlessBossArrival(this, dt);

    updateSpawns(this, dt);
    // 远怪挂摘：先按距离摘下/挂回组件树，再重建网格，确保网格只含在场怪
    tickMonsterSleep(this, dt);
    // 空间哈希（节点12）：刷怪后每帧重建，供武器/接触伤害查询附近候选
    spatialGrid.rebuild(monsters);
    // 环绕武器先结算命中，并行法宝随后补刀，保证武器命中是主要伤害来源。
    updateWeapons(this, dt);
    attackUnits?.step(dt);
    updateDamageTick(this, dt);
    // 大血条统一同步：全部实体与伤害结算后选取展示目标，避免多妖王串台
    syncBossHud(this);
    checkMilestones();
    _sampleMinimap(dt);

    // 清理已死亡/已拾取实体
    monsters.removeWhere((m) => m.isDead);
    pickups.removeWhere((p) => p.isMounted == false);
  }
}
