part of 'journey_flame_game.dart';

/// 玩家强制位移登记：妖王冲撞/技能牵引逐帧推进，与摇杆输入相互独立。
/// 与西行里程解耦；复活时统一清空，避免冻结位移在复活后继续推进。
extension JourneyPlayerForcedDisplacement on JourneyPlayerComponent {
  /// 妖王冲撞命中：沿冲撞方向把角色撞开，距离逐帧推进（不瞬移）；
  /// 与摇杆同向时按差额封顶，避免叠加加速。无敌帧期间免疫冲撞击退，
  /// 与免疫伤害口径一致。
  void applyChargeKnock(Vector2 dir, double distance) {
    if (invulnTimer > 0 || distance <= 0 || dir.length < 0.001) return;
    _chargeKnockDir = dir.normalized();
    _chargeKnockSpeed = distance / JourneyPlayerComponent._chargeKnockDuration;
    _chargeKnockLeft = distance;
  }

  /// 妖王技能牵引命中：沿 [dir] 把角色渐进推移 [distance]（摄魂拉向妖王、
  /// 神风推离妖王）。[duration] 仅为期望时长，实际速度钳到玩家移速的
  /// [_skillShiftSpeedRatio]，且玩家主动同向移动时按差额封顶（不叠加
  /// 加速），反向摇杆可净挣脱；连续命中重置为单次距离、方向取最新来源，
  /// 控制时长有界，多妖王混战不会叠加成长期锁定。无敌帧只挡新命中，
  /// 不中断已登记的位移。
  void applySkillShift(Vector2 dir, double distance, double duration) {
    if (invulnTimer > 0 ||
        distance <= 0 ||
        dir.length < 0.001 ||
        duration <= 0) {
      return;
    }
    // 速度上限取玩家当前移速的一定比例：玩家移速随升级/筋斗云增长，
    // 牵引上限同步水涨船高，但始终低于玩家，反向摇杆始终能净挣脱。
    final escapeSpeed =
        game.baseSpeed *
        game.effectiveMoveSpeedAmp *
        JourneyPlayerComponent._skillShiftSpeedRatio;
    _skillShiftSpeed = math.min(distance / duration, escapeSpeed);
    _skillShiftDir = dir.normalized();
    // 连续命中重置为单次距离（方向取最新）而非累加，使控制时长有界：
    // 多妖王混战下不会叠加成长期锁定，玩家总能在单段位移后挣脱。
    _skillShiftLeft = distance;
  }

  /// 清除未走完的强制位移（还魂复活时调用）：死亡瞬间正在进行的牵引/
  /// 冲撞被暂停冻结，复活后若继续推进会出现「幽灵位移」把刚复活的角色
  /// 拉走。复活后重新受击会再次登记，无需保留本局残留。
  void clearForcedDisplacement() {
    _chargeKnockLeft = 0;
    _skillShiftLeft = 0;
  }
}
