part of 'journey_flame_game.dart';

/// 怪物阶段能力与死亡结算（extension，同 library 访问宿主私有成员）：
/// 法天象地（牛魔王）、分魂化形（白骨精），以及无尽妖潮白骨精的
/// 多场分魂重生。由 takeDamage 在扣血/反伤/处决后统一委托调用。
extension JourneyMonsterStage on JourneyMonsterComponent {
  /// 法天象地（牛魔王）：血量首次跌破阈值后接触伤害永久提升（每场一次）。
  void _maybeUnmovable() {
    if (isDecoy ||
        !model.hasAbility('unmovable') ||
        giantTriggered ||
        hp <= 0 ||
        hp >= maxHp * game.monsterParam(model.code, 'giant_hp', 0.5)) {
      return;
    }
    giantTriggered = true;
    _contactDamageVal *= game.monsterParam(model.code, 'giant_damage', 1.4);
    game.spawnFloatText(
      position + Vector2(0, -radius - 14),
      '法天象地！',
      const Color(0xFFE04545),
    );
  }

  /// 分魂化形（白骨精）：血量首次跌破阈值分裂 2 只妖卫（每场一次）。
  void _maybeBoneSplit() {
    if (isDecoy ||
        !model.hasAbility('bone_split') ||
        splitDone ||
        hp <= 0 ||
        hp >= maxHp * game.battleNum('monster', 'split_hp_ratio', 0.5)) {
      return;
    }
    splitDone = true;
    _spawnBoneSplinters();
  }

  /// 白骨妖卫 ×2：白骨精分魂（精英属性，血量 40% buff，落位本体两侧）。
  void _spawnBoneSplinters() {
    final pool = game.pool.where((m) => m.code == 'baigu_yaozu').toList();
    if (pool.isEmpty) return;
    final model = pool.first;
    for (var i = 0; i < 2; i++) {
      final comp = JourneyMonsterComponent(
        game: game,
        model: model,
        buffMult: buffMult * game.battleNum('monster', 'split_hp_mult', 0.4),
        position: position + Vector2(i == 0 ? -46 : 46, 0),
      );
      // 继承本体波次标记：无尽妖潮除尽推进不漏分裂怪
      comp.endlessWave = endlessWave;
      game.monsters.add(comp);
      game.world.add(comp);
    }
    game.spawnFloatText(
      position + Vector2(0, -radius - 14),
      '分魂化形！',
      const Color(0xFFB07CD4),
    );
  }

  /// 无尽妖潮白骨精是否还有分魂场次：仅无尽模式的白骨精本体生效，
  /// 已击败场次未达「总场次-1」时再死只重生、不伏诛（总场次由
  /// endless.baigu_fights 配置，兜底 kJourneyEndlessBaiguFights）。
  bool get hasEndlessRevive =>
      game.level.kind == 'endless' &&
      model.code == 'baigu_jing' &&
      endlessFightStage <
          game.battleNum('endless', 'baigu_fights', kJourneyEndlessBaiguFights)
                  .round() -
              1;

  /// 原地分魂重生：血量回满、场次递增，按单场增量增强血量与接触伤害
  /// （复用 stage_hp_gain/stage_damage_gain，每场只乘一次增量，避免按
  /// 累计场次复利叠乘）；重置分魂标记使每场重新触发化形。落点/波次/
  /// 领地保持原值，不破坏无尽除尽推进的存活判定。
  void reviveEndlessBoss() {
    final stageHpGain = game.battleNum('boss', 'stage_hp_gain', 0.30);
    final stageDmgGain = game.battleNum('boss', 'stage_damage_gain', 0.25);
    maxHp = maxHp * (1 + stageHpGain);
    hp = maxHp;
    _contactDamageVal = _contactDamageVal * (1 + stageDmgGain);
    endlessFightStage++;
    // 每场复活都重置分魂标记：白骨精每一场重新化形出 2 只妖卫。
    splitDone = false;
    // 解除等待态：复活后重新进入索敌/施法/受击流程。
    endlessReviveIn = 0;
    _resetCombatStateOnRevive();
  }

  /// 分魂复活时清空上一场残留的战斗状态：等待期 update 提前返回，
  /// 冻结了技能公共冷却、周期技能计时、妖王形态计数、定身、虚弱、减速、
  /// 寻猎、击退、灼烧、熄火压制与冲撞计时；重现时一并归位，避免带着
  /// 旧负面态、护罩、形态相位与冲撞相位重新接战。
  void _resetCombatStateOnRevive() {
    _skillGcd = 0;
    _abilityTimers.clear();
    _boneForm = 0;
    _bellPhase = 0;
    ward = 0;
    rootTimer = 0;
    weakenTimer = 0;
    slowTimer = 0;
    slowFactor = 1;
    lureTimer = 0;
    knockbackCd = 0;
    lingHits = 0;
    clearBurn();
    burnPurgeTimer = 0;
    clearKnockback();
    // 冲撞状态机归位：避免上场突进相位/冷却带入新一场，复活即撞一次。
    _chargePhase = 0;
    _chargeTimer = 0;
    _chargeCd = 0;
    _chargeHit = false;
    _chargeDir = Vector2.zero();
  }

  /// 阶段能力 → 死亡结算的统一入口。顺序与拆分前一致：先阶段技，
  /// 再处理归零；无尽白骨精未打满场次时分魂重生而非真正伏诛。
  void handleStageAndDeath() {
    _maybeUnmovable();
    _maybeBoneSplit();
    if (hp > 0) return;
    // 无尽妖潮白骨精：总场次未打满时，本次击败只作为一次分魂重生。
    // 收益照常走 onMonsterKilled（功德/经验/掉落/击杀统计每次都结算），
    // 但不移除组件、不置死亡态——波次清空按 !isDead && endlessWave 判定，
    // 存活才不会误推波；不在 game.boss 分支内，不误触末场伏诛结算。
    if (hasEndlessRevive) {
      game.onMonsterKilled(this);
      // 击败收益照常结算，但不立即重现：复用关卡兵解语义，罗盘与横幅
      // 展示复活倒计时，等待由逐帧驱动，到期原地满血复活。等待期沿用
      // 非交战态，避免继续索敌施法。
      final secs = game.config?.bossRespawnCdSec ?? kJourneyBossRespawnCdSec;
      endlessReviveIn = secs.toDouble();
      game.controller.hud.bossSpawnIn.value = secs;
      game.controller.hud.banner.value = '妖王兵解 · $secs 秒后重现';
      _aggro = false;
      return;
    }
    // 金角银角羁绊：先倒者离场等救援、窗口内第二只倒下双杀；
    // 接管后由状态机决定是否结算，避免单杀即发收益或触发伏诛。
    if (game.onBondMonsterDown(this)) return;
    isDead = true;
    game.onMonsterKilled(this);
    removeFromParent();
  }
}
