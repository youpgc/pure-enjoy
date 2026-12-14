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
import '../widgets/journey_theme.dart';
import 'journey_battle_controller.dart';
import 'journey_sprites.dart';

part 'journey_engine_world.dart';
part 'journey_engine_setup.dart';
part 'journey_engine_player.dart';
part 'journey_engine_player_forced_disp.dart';
part 'journey_engine_player_combat.dart';
part 'journey_engine_player_hud.dart';
part 'journey_engine_player_dot.dart';
part 'journey_engine_player_recovery.dart';
part 'journey_engine_player_collision.dart';
part 'journey_engine_monster_effects.dart';
part 'journey_boss_skill_layer.dart';
part 'journey_engine_boss_skill_effects.dart';
part 'journey_engine_boss_skills.dart';
part 'journey_engine_boss_skills_new.dart';
part 'journey_engine_boss_skills_rare.dart';
part 'journey_engine_monsters.dart';
part 'journey_engine_monster_stage.dart';
part 'journey_engine_bond.dart';
part 'journey_engine_triad.dart';
part 'journey_engine_lifecycle_recovery.dart';
part 'journey_engine_endless_pool.dart';
part 'journey_engine_boss_timers.dart';
part 'journey_engine_frame_tick.dart';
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
part 'journey_engine_choices_draw.dart';
part 'journey_engine_choices_refresh.dart';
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
part 'journey_engine_boss_post.dart';
part 'journey_engine_bootstrap.dart';
part 'journey_engine_interact_state.dart';
part 'journey_engine_spawn_gate.dart';
part 'journey_engine_spawns_elite.dart';
part 'journey_engine_spawns_pool.dart';
part 'journey_engine_endless.dart';
part 'journey_engine_endless_arrival.dart';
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
part 'journey_engine_frame_flow.dart';

/// 西行·Flame 对局主类：平铺大地图全向自由探索，环绕法宝周期收割；
/// 妖王驻守地图据点，循罗盘击杀通关，接触伤害全局 0.5s 节拍。
class JourneyFlameGame extends FlameGame
    with
        JourneyWeaponMixin,
        JourneyDamageTickMixin,
        JourneyLootMixin,
        JourneySpawnMixin,
        JourneyResumeGateMixin,
        JourneyAbilityStateMixin,
        JourneyInteractStateMixin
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

  /// 幻影试炼当前场次配置（由 phantomStageCode 回查配置快照）。
  JourneyPhantomStageModel? phantomStage;

  /// 幻影试炼护卫重召状态：剩余可重召次数、冷却计时、是否已触发本轮重召。
  int phantomRecallLeft = 0;
  double phantomRecallCd = 0;
  bool _phantomRecallArmed = false;

  /// 平铺大地图边长：全向可走，规模随关号递增并可由后台参数覆盖；
  /// 无尽妖潮用小地图（2000）保持遭遇密度，幻影试炼用独立小场地。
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

  /// 降临预告虚影（纯表现，不参与战斗）；一批妖王各有一只，真身降临时由引擎撤除。
  final List<JourneyBossArrivalPhantom> bossArrivalPhantoms = [];

  /// 无尽妖潮降临预约：幻影期间先定怪与落点，归零再落真身。
  _EndlessBossArrival? _endlessBossArrival;

  /// 金角银角羁绊状态：配对成员、救援倒计时与复活场次。
  JourneyBondState? _bond;

  /// 同场组状态：按组 id 分别记录绑定成员与全灭判定（无复活羁绊）。
  final Map<String, JourneyTriadState> _triads =
      <String, JourneyTriadState>{};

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

  /// 汲取 1s 滑动窗口（时刻, 数值）：合计钳到最大生命回血比例上限；
  /// 乾坤下次可获盾时刻：全局冷却，与 _elapsed 同源、暂停冻结。
  final _lifestealHeals = <(double, double)>[];
  double _qiankunShieldReadyAt = 0;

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

  /// 世界与相机已装配完成：onGameResize 在 onLoad 之前也会触发，
  /// 此时关卡数据未就绪，需等此位置位后才可重算相机边界。
  bool _cameraBoundsReady = false;

  /// 无尽妖潮末波终局结算已排程（防每帧重复挂延时定时器）。
  bool _endlessSettleScheduled = false;

  /// 末波功成横幅播完后的自动结算定时器；终局清场时取消，避免退出对局后
  /// 仍持有引擎引用。
  dart_async.Timer? _endlessSettleTimer;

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

  /// 上一次三选一展示但未被选中的非基础卡键（维度槽/被动/触发）。
  /// 下次抽卡轮空一轮，避免同类卡连续出现；基础属性卡不受限。
  final Set<String> _lastShownUnpicked = <String>{};

  /// 本次选卡会话展示过的非基础卡键（含刷新前的旧卡）：刷新重抽时累积，
  /// 选卡时据此刷新轮空集合并在结算后清空，形成跨轮滚动避让链。
  final Set<String> _currentShownNonBase = <String>{};

  // ---- 周身环绕武器（电风扇模型）----
  /// 初始武器（角色特性法宝）从角色容器延伸到外环旋转收割；6 主动槽=维度槽，
  /// 初始武器占 1 特效槽，空槽由三选一习得卡填入（上限见 journey_weapon_slots）；被动加持占 6 格。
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

  /// 幻影试炼进场攻击加成：成型后写入，按最终属性等比放大攻击基数。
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
  Future<void> onLoad() async => bootstrapOnLoad();

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    // 视口尺寸变化后焦点边界需按新尺寸重算；世界未装配完成时跳过。
    if (_cameraBoundsReady) _applyCameraBounds();
  }

  @override
  void update(double dt) {
    if (shouldSkipFrameTick(this, dt)) return;
    super.update(dt);
    tickFrame(dt);
  }
}
