part of 'journey_flame_game.dart';

/// 妖王战斗状态：交战回血、受击护罩与冲撞相位机。
/// 字段仍由实体持有，这里只承载推进逻辑，避免实体文件堆成上帝类。
extension JourneyMonsterBossStateExt on JourneyMonsterComponent {
  /// 妖王技能专属的战斗中回血（劲节十八公·根须汲取）：交战态按最大
  /// 生命比例持续回复，区别于通用脱战回血；数值走逐怪 combat_regen。
  void regenInCombat(double dt) {
    if (!model.isBoss || !model.hasAbility('root_bind') || hp >= maxHp) {
      return;
    }
    final rate = game.monsterParam(model.code, 'combat_regen', 0.03);
    if (rate <= 0) return;
    hp = math.min(maxHp, hp + maxHp * rate * dt);
  }

  /// 受击写入护罩：按接触伤害×倍数授予，总量不超 maxHp 比例。
  void grantWard(double ratio) {
    if (!model.isBoss || ratio <= 0) return;
    final add = _contactDamage * ratio;
    final cap = maxHp * game.battleNum('boss', 'ward_cap', 0.35);
    ward = math.min(cap, ward + add);
  }

  /// 冲撞状态机：追击近距触发→蓄力预警→锁定方向突进
  /// （速度乘区与玩家移速同档，走位需预判；撞墙由世界边界钳制）
  /// →收招缓速→冷却。各时序与距离走 boss 组参数，缺省沿用内置口径。
  void tickChargeState(double dt, double dist, Vector2 toPlayer,
      {required bool rooted}) {
    if (_chargeCd > 0) {
      _chargeCd -= dt;
    }
    switch (_chargePhase) {
      case 0:
        // 追击态近距触发（定身中不触发）
        if (_aggro &&
            !rooted &&
            _chargeCd <= 0 &&
            skillGcdReady &&
            dist < game.battleNum('boss', 'charge_trigger_dist', 340)) {
          _chargePhase = 1;
          _chargeTimer = game.battleNum('boss', 'charge_windup_sec', 0.7);
          // 冲撞起手占公共冷却，避免紧接着又放周期能力形成连刀
          startSkillGcd();
        }
        break;
      case 1:
        // 蓄力：原地不动（渲染红色预警圈闪烁）
        _chargeTimer -= dt;
        if (_chargeTimer <= 0) {
          _chargeDir = dist > 1 ? toPlayer.normalized() : Vector2(1, 0);
          _chargePhase = 2;
          _chargeTimer = game.battleNum('boss', 'charge_dash_sec', 0.55);
          _chargeHit = false;
        }
        break;
      case 2:
        // 突进：方向锁定，速度乘区与玩家移速同档；定身期间位移跳过
        //（幌金绳对妖王突进同样生效），突进时长照常消耗（root 中即原地停摆）
        _chargeTimer -= dt;
        if (!rooted) {
          position += _chargeDir *
              cappedMonsterSpeed(this) *
              game.battleNum('boss', 'charge_speed_mult', 4.5) *
              dt;
        }
        if (_chargeTimer <= 0) {
          _chargePhase = 3;
          _chargeTimer = game.battleNum('boss', 'charge_recover_sec', 1.0);
        }
        break;
      case 3:
        // 收招：缓速归位追击
        _chargeTimer -= dt;
        if (_chargeTimer <= 0) {
          _chargePhase = 0;
          // 金翅迅影（大鹏）：冲撞冷却减半（params.charge_cd 可调）
          _chargeCd = game.monsterParam(model.code, 'charge_cd',
              model.hasAbility('roc_speed') ? 2.0 : 4.0);
        }
        break;
    }
  }
}
