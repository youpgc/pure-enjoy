import 'package:flutter/material.dart';

/// 西行·独立画风单一源。
///
/// 「水墨鎏金」基调：深墨底 + 鎏金主色 + 朱砂点睛；游戏内全部页面
/// （hub/关卡/角色/天赋/图鉴/局内）共用本文件 token，禁止散落硬编码色值。
class JourneyTheme {
  JourneyTheme._();

  // ---- 底色体系 ----
  static const Color bgDeep = Color(0xFF16121F);
  static const Color bgBase = Color(0xFF1E1829);
  static const Color panel = Color(0xFF2A2138);
  static const Color panelRaised = Color(0xFF352A48);
  static const Color panelStroke = Color(0xFF4A3B63);

  // ---- 主色 ----
  static const Color gold = Color(0xFFE8C470);
  static const Color goldDeep = Color(0xFFB98F3E);
  static const Color goldSoft = Color(0xFFF6E3B4);
  static const Color cinnabar = Color(0xFFD4593F);
  static const Color jade = Color(0xFF6FBF9A);

  // ---- 文字 ----
  static const Color textPrimary = Color(0xFFF3EAD8);
  static const Color textSecondary = Color(0xFFB7A99A);
  static const Color textFaint = Color(0xFF7E7189);

  // ---- 状态 ----
  static const Color locked = Color(0xFF544B63);
  static const Color success = jade;
  static const Color danger = cinnabar;

  // ---- HUD 槽位描边（维度槽/被动加持/触发法宝三排同源）----
  static const Color slotDimension = gold;
  static const Color slotPassive = Color(0xFF7FA8E0);
  static const Color slotEffect = Color(0xFFC9A0E8);
  static const Color slotMax = Color(0xFFE8C470); // 满级槽框与角标
  static const Color cooldownSec = Color(0xFFFF9B7A); // 冷却倒计时秒数
  static const Color cooldownMask = Color(0x99000000); // 冷却扇形蒙层

  // ---- 玩家负面态色（HUD 角标、角色光效、飘字同源）----
  static const Color debuffPoison = Color(0xFF7FA85C); // 中毒
  static const Color debuffDot = cinnabar; // 持续伤（灼烧/绞杀/困形）
  static const Color debuffRoot = Color(0xFF9AD5C8); // 定身
  static const Color debuffHealBlock = Color(0xFFB07CD4); // 禁疗
  static const Color debuffImprison = Color(0xFFD4A017); // 困形
  static const Color debuffBlind = Color(0xFFD98AD9); // 致盲
  static const Color debuffChill = Color(0xFF7FA8D8); // 减速
  static const Color debuffArmorBreak = Color(0xFFE8703A); // 破甲
  static const Color debuffSeal = Color(0xFFC8A24A); // 封印
  static const Color debuffDrain = Color(0xFFB08A3C); // 套取增益
  static const Color debuffSting = debuffHealBlock; // 毒刺叠层
  static const Color debuffSilk = Color(0xFFD4709A); // 情丝叠层
  static const Color debuffConfuse = Color(0xFFC46BB6); // 意乱情迷（摇杆反转）

  /// 负面态角标字号：紧凑胶囊与折叠计数共用。
  static const double badgeFontSize = 10;

  // ---- 怪物状态环色（局内怪物减益环，与玩家负面态语义独立）----
  static const Color monsterBurn = Color(0xFFE8703A); // 灼烧
  static const Color monsterRoot = Color(0xFF9AD5C8); // 定身
  static const Color monsterWeak = Color(0xFFB07CD4); // 虚弱
  static const Color monsterChill = Color(0xFF7FA8D8); // 减速
  static const Color monsterHunt = Color(0xFFD4593F); // 寻猎
  static const Color monsterBell = Color(0xFFD98AD9); // 铃印
  static const Color monsterSeed = Color(0xFFF08A5C); // 火种
  static const Color monsterFrenzy = Color(0xFFE04545); // 血怒

  // ---- 能力/护体光效色（玩家能力激活态，与怪物状态环语义独立）----
  static const Color auraNezha = Color(0xFFFFB27A); // 哪吒·三头六臂
  static const Color auraLaojun = Color(0xFFF08A5C); // 老君·兜率炉火
  static const Color auraWukong = Color(0xFFF6D98A); // 大圣威压
  static const Color auraFumo = Color(0xFFFFE9A8); // 伏魔就绪
  static const Color auraGuard = Color(0xFFC9A86A); // 八戒护体

  // ---- 周期回复飘字色 ----
  static const Color recoveryDew = Color(0xFF9AD5C3); // 玉净瓶甘露青

  // ---- 妖王视觉色（预警圈、冲撞残影、血条）----
  static const Color bossDashTrail = Color(0xFF8E2F3C); // 冲撞残影深红

  // ---- 特效结构色（状态环基线、刻点与槽底，非状态语义）----
  static const Color glyphWhite = Color(0xFFFFFFFF); // 飘字贴图调制基色
  static const Color ringBaseline = Color(0x33999999); // 状态环基线灰
  static const Color fenghuoMark = Color(0xFFFFF3D0); // 风火轮传代刻点暖白
  static const Color hpBarTrack = Color(0x66000000); // 血条底槽

  // ---- 品质档（法宝/卡牌通用，低→高）----
  static const List<Color> qualityColors = <Color>[
    Color(0xFF8D8698), // 凡品
    Color(0xFF6FBF9A), // 良品
    Color(0xFF5B9BD5), // 上品
    Color(0xFFE8C470), // 极品
  ];

  // ---- 五行色 ----
  static const Map<String, Color> elementColors = <String, Color>{
    'metal': Color(0xFFE8C470),
    'wood': Color(0xFF6FBF9A),
    'water': Color(0xFF5B9BD5),
    'fire': Color(0xFFD4593F),
    'earth': Color(0xFFB08968),
  };

  static const Map<String, String> elementNames = <String, String>{
    'metal': '金',
    'wood': '木',
    'water': '水',
    'fire': '火',
    'earth': '土',
  };

  // ---- 形状 ----
  static const double radiusPanel = 16;
  static const double radiusCard = 14;
  static const double radiusButton = 12;
  static const double strokeW = 1.0;

  // ---- 字级 ----
  // 显式关闭继承装饰：App 全局主题链路可能向 DefaultTextStyle 注入
  // underline（对局内所有 Text 均继承合并），西行文字一律无下划线。
  static const TextStyle titleLg = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.bold,
    color: textPrimary,
    decoration: TextDecoration.none,
  );
  static const TextStyle title = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.bold,
    color: textPrimary,
    decoration: TextDecoration.none,
  );
  static const TextStyle body = TextStyle(
    fontSize: 14,
    color: textPrimary,
    decoration: TextDecoration.none,
  );
  static const TextStyle caption = TextStyle(
    fontSize: 12,
    color: textSecondary,
    decoration: TextDecoration.none,
  );
  static const TextStyle faint = TextStyle(
    fontSize: 11,
    color: textFaint,
    decoration: TextDecoration.none,
  );

  /// 页面统一底（深墨渐变，全页面共用）
  static BoxDecoration pageDecoration() => const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[bgDeep, bgBase],
        ),
      );

  /// 面板容器修饰
  static BoxDecoration panelDecoration({Color? color, Color? stroke}) =>
      BoxDecoration(
        color: color ?? panel,
        borderRadius: BorderRadius.circular(radiusPanel),
        border: Border.all(color: stroke ?? panelStroke, width: strokeW),
      );

  /// 金色主按钮修饰
  static BoxDecoration goldButton({bool pressed = false}) => BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: pressed
              ? <Color>[goldDeep, goldDeep]
              : <Color>[goldSoft, gold, goldDeep],
        ),
        borderRadius: BorderRadius.circular(radiusButton),
        border: Border.all(color: goldDeep, width: 1),
        boxShadow: pressed
            ? null
            : <BoxShadow>[
                BoxShadow(
                  color: goldDeep.withValues(alpha: 0.35),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
      );
}
