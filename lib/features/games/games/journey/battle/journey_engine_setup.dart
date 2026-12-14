part of 'journey_flame_game.dart';

/// 相机焦点在视口中的纵向位置：角色投影下移，为顶部血条与通知轨让位。
const double kJourneyCameraAnchorY = 0.64;

/// 对局世界装配：地图/相机/参照物/玩家/渲染层一次性初始化。
extension JourneyWorldSetup on JourneyFlameGame {
  void setupWorld() {
    final size = worldSize;
    bossPos = avoidSafeValley(this, () {
      final angle = rng.nextDouble() * math.pi * 2;
      // 幻影试炼采用固定落点距离，其余模式沿地图比例取据点。
      final dist = _isPhantom(this)
          ? battleNum('phantom', 'boss_start_dist', kJourneyPhantomBossDist)
          : size * (0.32 + rng.nextDouble() * 0.13);
      return Vector2(
        (size / 2 + math.cos(angle) * dist).clamp(320.0, size - 320),
        (size / 2 + math.sin(angle) * dist).clamp(320.0, size - 320),
      );
    });

    // 使用 FlameGame 自带的 world/camera（自建会与 game.world/game.camera
    // 错位成两套坐标系：实体进默认世界、相机查错相机 → 实体全部不可见）。
    // 角色投影落在屏幕 64% 高度：顶部让出血条与通知轨，
    // 角色中心不被满宽血条覆盖；下方仍留摇杆与战斗视野。
    camera.viewfinder.anchor = const Anchor(0.5, kJourneyCameraAnchorY);
    // 焦点钳制必须按锚点算，不能用 Flame 的 considerViewport（它按
    // anchor=center 对称收缩边界）。视口相对焦点上伸 anchor×vh、下伸
    // (1-anchor)×vh，故焦点允许区间为 [anchor×vh, world-(1-anchor)×vh]，
    // 钳在此区间可让可视矩形恰好贴住世界上/下沿，不露黑边也不出屏。
    _applyCameraBounds();
    _cameraBoundsReady = true;

    // 参照物运行时状态：破坏标记 + 可击破血量表（hp<=0 行视为一击破坏）
    _mapObjDead = List<bool>.filled(runtime.mapObjects.length, false);
    for (var i = 0; i < runtime.mapObjects.length; i++) {
      final o = runtime.mapObjects[i];
      if (o.kind == 'breakable' && o.hp > 0) {
        _mapObjHp[i] = o.hp.toDouble();
      }
    }

    world.add(JourneyWorldBackground(
      worldSize: size,
      themeColor: controller.themeColor,
      seed: level.levelNo,
      bossPos: bossPos,
      mapObjects: runtime.mapObjects,
      isObjDestroyed: (i) => _mapObjDead[i],
    ));

    player = JourneyPlayerComponent(
      game: this,
      position: Vector2(size / 2, size / 2),
      maxHp: character.baseHp.toDouble(),
    );
    world.add(player);
    world.add(JourneyOrbitWeapons(game: this));
    // 并行攻击单位：图鉴已解锁常规法宝按 attack_kind 常驻攻击。
    final units = JourneyAttackUnits(game: this);
    attackUnits = units;
    world.add(units);
    world.add(JourneyAttackUnitRenderer(units: units)..priority = 12);
    // 妖王技能实体层（弹道/预警/领域）置于飘字层之下。
    world.add(bossSkillLayer..priority = 18);
    // 飘字/闪电等瞬时反馈置顶：priority 高于并行单位渲染层(12)。
    world.add(fxLayer..priority = 20);
    camera.follow(player);

    bossStartDist = (bossPos - player.position).length;
    // 罗盘「里」换算基准（距妖王 = 接近度 × 基准距离 ÷25，1 里=25 单位）
    debugPrint('罗盘基准: lv=${level.levelNo} boss=${bossModel?.code} '
        'startDist=${bossStartDist.toStringAsFixed(0)} '
        'bossPos=$bossPos player=${player.position} worldSize=$size');
  }

  /// 按视口与锚点重算相机焦点钳制矩形。
  /// 视口尚未就绪（首帧 virtualSize 为 0）时退化为整幅世界边界，
  /// 待 onGameResize 拿到真实视口后重设。
  void _applyCameraBounds() {
    final world = worldSize;
    final viewport = camera.viewport.virtualSize;
    if (viewport.x <= 0 || viewport.y <= 0) {
      camera.setBounds(
        Rectangle.fromLTWH(0, 0, world, world),
        considerViewport: false,
      );
      return;
    }
    const anchorY = kJourneyCameraAnchorY;
    final top = anchorY * viewport.y;
    final bottom = world - (1 - anchorY) * viewport.y;
    camera.setBounds(
      Rectangle.fromLTRB(
        viewport.x / 2,
        top,
        world - viewport.x / 2,
        bottom > top ? bottom : top,
      ),
      considerViewport: false,
    );
  }
}
