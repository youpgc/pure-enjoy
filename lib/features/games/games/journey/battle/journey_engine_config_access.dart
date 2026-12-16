part of 'journey_flame_game.dart';

/// 宿主对配置快照的读取入口（数值/文本/槽定义），与对局状态无耦合，
/// 从宿主拆出以降低主文件行数；方法经私有 extension 在同 library 内可见。

extension JourneyConfigAccess on JourneyFlameGame {
  /// 法宝数值参数（journey_weapon_params 后台配置；行缺失回落 fallback）。
  double weaponParam(String code, String key, double fallback) =>
      config?.weaponParam(code, key, fallback) ?? fallback;

  /// 妖王能力参数（journey_monster_params 后台配置；行缺失回落 fallback）。
  /// 派发上下文命中时优先读能力专属参数，解决多能力共享键串值。
  double monsterParam(String monsterCode, String key, double fallback) {
    final ctx = _abilityParamContext;
    if (ctx != null && ctx.monsterCode == monsterCode) {
      return abilityParam(monsterCode, ctx.abilityKey, key, fallback);
    }
    return config?.monsterParam(monsterCode, key, fallback) ?? fallback;
  }

  /// 能力作用域参数（能力专属 > 怪物级 > 内置兜底）；
  /// 一妖多能力时同名的共享参数键按能力各取一套值。
  double abilityParam(
    String monsterCode,
    String abilityKey,
    String key,
    double fallback,
  ) =>
      config?.abilityParam(monsterCode, abilityKey, key, fallback) ?? fallback;

  /// 玩家基础移速（player.base_speed；缺省用内置值）。
  double get baseSpeed =>
      battleNum('player', 'base_speed', JourneyPlayerComponent.baseSpeed);

  /// 每里世界单位数（里程换算除数）：钳到正数，后台误配 0/负时回落 25，
  /// 杜绝除零与负里程。里程目标与剩余里程共用本口径，避免两处脱节。
  double get unitsPerLi {
    final v = battleNum('player', 'units_per_li', 25);
    return v > 0 ? v : 25;
  }

  /// 通用战斗参数·文本（枚举型，未配置回落 fallback）。
  String battleText(String group, String key, String fallback) =>
      config?.battleText(group, key, fallback) ?? fallback;

  /// 护甲减伤曲线分母 K（journey_globals.armor_curve_k；缺省 80）。
  double get armorCurveK =>
      config?.armorCurveK ?? kJourneyArmorCurveK;

  /// 怪物侧护甲减伤上限（journey_globals.monster_armor_reduction_cap；
  /// 缺省 72%，与玩家侧独立钳制，保 150~200 甲档位区分度）。
  double get monsterArmorCap =>
      config?.monsterArmorCap ?? kJourneyMonsterArmorCap;

  /// 维度槽周期秒数（period_sec 后台配置；0/缺失回落 [fallback]）。
  /// 回元/护体等周期槽的文案与真实触发周期同源，避免两处口径脱节。
  double slotPeriod(String code, double fallback) {
    final v = slotDefOf(code)?.periodSec ?? 0;
    return v > 0 ? v : fallback;
  }

  /// 基础值成长卡每级数值（journey_upgrade_cards.value）：表已配置则用表值，
  /// 否则回落 [fallback]（由调用方传 globals 存量值，兼容表未部署）。
  double upgradeCardValue(String code, double fallback) {
    final v = config?.upgradeCardMap()[code]?.value ?? 0;
    return v > 0 ? v : fallback;
  }

  /// 对局怪物上限：每日/无尽为固定地图的全场存活上限；关卡以首关地图
  /// 为基准按面积放大，让大地图各关的怪物密度与首关接近，并封顶限制
  /// 实体数。journey_globals.monster_cap 仅作构造期兜底。
  int get effectiveMonsterCap {
    final String key;
    final double fallback;
    if (level.kind == 'daily') {
      key = 'daily_monster_cap';
      fallback = kJourneyDailyMonsterCap.toDouble();
    } else if (level.kind == 'endless') {
      key = 'endless_monster_cap';
      fallback = kJourneyEndlessMonsterCap.toDouble();
    } else {
      key = 'story_monster_cap';
      fallback = kJourneyStoryMonsterCap.toDouble();
    }
    final v = battleNum('spawn', key, fallback);
    final base = (v > 0 ? v : fallback).round().clamp(10, 500);
    if (level.kind == 'daily' || level.kind == 'endless') return base;
    final ratio = worldSize / kJourneyStoryCapWorldBase;
    final scaled = (base * ratio * ratio).round();
    return scaled.clamp(base, kJourneyStoryCapCeiling);
  }

  /// 关卡全图落点比例：0=全部落玩家环带，1=全部全图均匀。
  double get storyFarSpawnRatio {
    const fallback = kJourneyStoryFarSpawnRatio;
    final v = battleNum('spawn', 'story_far_spawn_ratio', fallback);
    return v.clamp(0.0, 1.0);
  }

  /// 玩家附近刷怪上限：仅关卡模式参与刷怪门控。
  int get localSpawnCap {
    final fallback = kJourneyLocalSpawnCap.toDouble();
    final v = battleNum('spawn', 'local_spawn_cap', fallback);
    return (v > 0 ? v : fallback).round().clamp(10, 300);
  }

  /// 玩家附近刷怪计数半径：仅关卡模式参与刷怪门控。
  double get localSpawnRadius {
    const fallback = kJourneyLocalSpawnRadius;
    final v = battleNum('spawn', 'local_spawn_radius', fallback);
    return (v > 0 ? v : fallback).clamp(400.0, 3000.0);
  }

  /// 关卡玩家环带外推时长（秒）：0=不外推，恒定开局环带。
  double get storyRingSpreadSec {
    const fallback = kJourneyStoryRingSpreadSec;
    final v = battleNum('spawn', 'story_ring_spread_sec', fallback);
    return v.clamp(0.0, 600.0);
  }

  /// 关卡玩家环带终局内径 / 外径（外推满时）。
  double get storyRingInnerEnd {
    const fallback = kJourneyStoryRingInnerEnd;
    final v = battleNum('spawn', 'story_ring_inner_end', fallback);
    return (v > 0 ? v : fallback).clamp(420.0, 3000.0);
  }

  double get storyRingOuterEnd {
    const fallback = kJourneyStoryRingOuterEnd;
    final v = battleNum('spawn', 'story_ring_outer_end', fallback);
    return (v > 0 ? v : fallback).clamp(1200.0, 4000.0);
  }
}
