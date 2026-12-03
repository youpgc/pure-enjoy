part of 'journey_flame_game.dart';

/// 玩家周期回复与禁疗计时：木系回复、金身佛光、玉净瓶甘露共用此段，
/// 禁疗期一律失效；无敌帧计时随本段推进。
extension JourneyPlayerRecovery on JourneyPlayerComponent {
  void tickRecoveryAndAbilities(double dt) {
    // 木系自动回复（倒马毒桩禁疗期间失效）
    if (regen > 0 && healBlockTimer <= 0) {
      _regenTimer += dt;
      if (_regenTimer >= 1) {
        _regenTimer -= 1;
        if (hp < maxHp) {
          hp = (hp + regen).clamp(0.0, maxHp);
          game.onPlayerHpChanged();
        }
      }
    }
    if (healBlockTimer > 0) {
      healBlockTimer -= dt;
    }

    // 金身佛光（tang 特殊能力）：周期回复最大生命比例（禁疗期间失效）。
    // 计时到周期即停住，满血不空转；一旦缺血立即回血并重新计时。
    if (game.hasAbility('tang') && healBlockTimer <= 0) {
      final period = game.battleNum('ability', 'tang_heal_period_sec', 10);
      if (game._jinshenTimer < period) {
        game._jinshenTimer = math.min(period, game._jinshenTimer + dt);
      }
      if (game._jinshenTimer >= period && hp < maxHp) {
        game._jinshenTimer = 0;
        final amount =
            maxHp * game.battleNum('ability', 'tang_heal_ratio', 0.08);
        hp = (hp + amount).clamp(0.0, maxHp);
        game.onPlayerHpChanged();
        game.spawnFloatText(
          position + Vector2(0, -36),
          '金身佛光 +${amount.round()}',
          JourneyTheme.goldSoft,
        );
      }
    }

    // 无敌帧（三根毫毛）：递减计时，期间免疫接触伤害
    if (invulnTimer > 0) {
      invulnTimer -= dt;
    }

    // 玉净瓶甘露（扩展被动）：周期回复 heal 比例生命（params.period/params.heal；
    // 禁疗期间失效）。计时到周期即停住，满血不空转；一旦缺血立即回血并重新计时。
    if (game.passiveSlotCodes.contains('yujing_ping') && healBlockTimer <= 0) {
      final period = game.weaponParam('yujing_ping', 'period', 20);
      if (_ganluTimer < period) {
        _ganluTimer = math.min(period, _ganluTimer + dt);
      }
      if (_ganluTimer >= period && hp < maxHp) {
        _ganluTimer = 0;
        final amount = maxHp * game.weaponParam('yujing_ping', 'heal', 0.20);
        hp = (hp + amount).clamp(0.0, maxHp);
        game.onPlayerHpChanged();
        game.spawnFloatText(
          position + Vector2(0, -36),
          '甘露 +${amount.round()}',
          JourneyTheme.recoveryDew,
        );
      }
    }
  }
}
