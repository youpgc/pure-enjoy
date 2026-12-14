part of 'journey_flame_game.dart';

/// 玩家受击与生命结算：最终减伤区、护盾抵扣与反震、治疗与护盾入账。
/// 与位移、负面态、渲染解耦，便于单独核对承伤链口径。
extension JourneyPlayerCombat on JourneyPlayerComponent {
  /// [rawAmount] 为护甲/最终减伤/护盾抵扣之前的原值，供盾反与盾破震荡取基准；
  /// 未传时以进入本方法的伤害作为原值。[attacker] 决定破盾妖王的加成与反震衰减。
  void takeDamage(
    double amount, {
    bool trueDamage = false,
    bool allowExecute = true,
    JourneyMonsterComponent? attacker,
    double? rawAmount,
  }) {
    if (hp <= 0) return;
    // 无敌帧（三根毫毛免死窗口）：免疫接触伤害，也不触发妖王处决
    if (invulnTimer > 0) return;
    // 妖王处决能力：判定在扣血与护盾抵扣之前，命中直接清血条（穿透护盾）。
    // 持续伤害逐跳结算不走处决，否则领域一跳即清血并显示放大的毒伤飘字。
    if (allowExecute && game.tryExecutePlayer(attacker: attacker)) return;
    final raw = rawAmount ?? amount;
    // 破盾妖王：角色带盾时伤害加成，在减伤与护盾抵扣之前生效
    final shieldBonus = game.shieldBreakBonus(attacker);
    if (shieldBonus > 0) amount *= 1 + shieldBonus;
    if (!trueDamage) {
      // 最终减伤区（乘算在护甲减伤之后）：金刚不坏（ward 维度）与坚韧光环
      // （沙僧）加法合流后统一钳 ward_cap，避免两路独立乘算叠加破上限。
      final wardLv = game.slotLevel('ward');
      final wardRed =
          wardLv > 0 ? game.linearSlotValue('ward', wardLv, 0.04) : 0.0;
      final auraReduce = game.character.code == 'shaseng'
          ? game.character.auraNum('hurt_reduce', 0.1)
          : 0.0;
      final totalReduce = (wardRed + auraReduce).clamp(
        0.0,
        game.battleNum('weapon', 'ward_cap', 0.5).clamp(0.0, 1.0),
      );
      if (totalReduce > 0) amount *= 1 - totalReduce;
    }
    // 护体金光（shield 维度）：护盾先抵扣，余量再进扣血
    final shieldBefore = shield;
    var absorbed = 0.0;
    if (shield > 0) {
      absorbed = math.min(shield, amount);
      shield -= absorbed;
      amount -= absorbed;
      game.controller.hud.shield.value = shield;
    }
    // 盾抵伤害的反震与盾破震荡：均取减伤前原值，避免被护甲/减伤二次缩放
    if (absorbed > 0 && attacker != null) {
      game.resolveShieldReflect(attacker, raw);
    }
    if (shieldBefore > 0 && shield <= 0) {
      game.resolveShieldBurst(raw);
    }
    hp = (hp - amount).clamp(0.0, maxHp);
    // 有效受击：屏幕边框呼吸灯按脉冲重启一次泛红提示
    game.controller.hud.hitPulse.value++;
    // 铜皮铁骨（bajie 特殊能力）：受击后 3s 内进入减伤/击退强化窗口
    if (game.hasAbility('bajie')) {
      game._bajieGuard = 3;
    }
    game.onPlayerHpChanged();
  }

  void heal(double amount) {
    // 倒马毒桩禁疗期间治疗失效
    if (healBlockTimer > 0) return;
    hp = (hp + amount).clamp(0.0, maxHp);
    game.onPlayerHpChanged();
  }

  /// 护盾入账统一入口：拾取物、周期护盾与角色光环共用，上限为最大生命。
  /// 禁疗期间护盾同样失效，与治疗共用倒马毒桩的克制口径。
  void gainShield(double amount) {
    if (amount <= 0 || healBlockTimer > 0) return;
    shield = math.min(maxHp, shield + amount);
    game.controller.hud.shield.value = shield;
  }
}
