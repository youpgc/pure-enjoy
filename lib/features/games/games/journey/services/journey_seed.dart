/// 西行·内置兜底配置。
///
/// 用途：journey_* 配置表尚未部署（SQL 随双端完成后统一交付）或拉取失败时，
/// 基础框架以此数据渲染与自测；数值口径与 SQL 种子保持一致。
/// 部署后远端数据可用即覆盖本兜底。
library;

import '../models/journey_talent_models.dart'
    show
        kJourneyTalentChars,
        kJourneyTalentElements,
        kJourneyTalentBranchTypes,
        kJourneyBranchMaxLv,
        journeyBranchCode;

export 'journey_curve_constants.dart';
export 'journey_growth_constants.dart';

const List<Map<String, dynamic>> kJourneyRegionSeed = <Map<String, dynamic>>[
  {'code': 'wuxingshan', 'name': '五行山', 'seq': 1, 'theme_color': '#5B9BD5'},
  {'code': 'gaolaozhuang', 'name': '高老庄', 'seq': 2, 'theme_color': '#6FBF9A'},
  {'code': 'liushahe', 'name': '流沙河', 'seq': 3, 'theme_color': '#B08968'},
  {'code': 'baibuling', 'name': '白虎岭', 'seq': 4, 'theme_color': '#D4593F'},
];

const List<Map<String, dynamic>> kJourneyLevelSeed = <Map<String, dynamic>>[
  {'level_no': 1, 'title': '金蝉遭贬', 'region_code': 'wuxingshan', 'level_kind': 'story'},
  {'level_no': 2, 'title': '出胎几杀', 'region_code': 'wuxingshan', 'level_kind': 'story'},
  {'level_no': 3, 'title': '满月抛江', 'region_code': 'wuxingshan', 'level_kind': 'story'},
  {'level_no': 4, 'title': '寻亲报冤', 'region_code': 'wuxingshan', 'level_kind': 'story'},
  {'level_no': 5, 'title': '出城逢虎', 'region_code': 'wuxingshan', 'level_kind': 'battle'},
  {'level_no': 6, 'title': '落坑折从', 'region_code': 'wuxingshan', 'level_kind': 'battle'},
  {'level_no': 7, 'title': '双叉岭上', 'region_code': 'wuxingshan', 'level_kind': 'boss', 'boss_fights': 1, 'first_clear_merit': 60},
  {'level_no': 8, 'title': '两界山头', 'region_code': 'wuxingshan', 'level_kind': 'node'},
  {'level_no': 9, 'title': '陡涧换马', 'region_code': 'wuxingshan', 'level_kind': 'node'},
  {'level_no': 10, 'title': '夜被火烧', 'region_code': 'wuxingshan', 'level_kind': 'battle'},
  {'level_no': 11, 'title': '失却袈裟', 'region_code': 'wuxingshan', 'level_kind': 'boss', 'boss_fights': 1, 'first_clear_merit': 80},
  {'level_no': 12, 'title': '收降八戒', 'region_code': 'gaolaozhuang', 'level_kind': 'node'},
  {'level_no': 13, 'title': '黄风怪阻', 'region_code': 'gaolaozhuang', 'level_kind': 'boss', 'boss_fights': 1, 'first_clear_merit': 100},
  {'level_no': 14, 'title': '请求灵吉', 'region_code': 'gaolaozhuang', 'level_kind': 'battle'},
  {'level_no': 15, 'title': '流沙难渡', 'region_code': 'liushahe', 'level_kind': 'node'},
  {'level_no': 16, 'title': '收得沙僧', 'region_code': 'liushahe', 'level_kind': 'node'},
  {'level_no': 17, 'title': '四圣显化', 'region_code': 'liushahe', 'level_kind': 'trial'},
  {'level_no': 18, 'title': '五庄观中', 'region_code': 'liushahe', 'level_kind': 'node'},
  {'level_no': 19, 'title': '难活人参', 'region_code': 'liushahe', 'level_kind': 'battle'},
  {'level_no': 20, 'title': '贬退心猿', 'region_code': 'baibuling', 'level_kind': 'boss', 'boss_fights': 3, 'first_clear_merit': 150},
];

const List<Map<String, dynamic>> kJourneyCharacterSeed =
    <Map<String, dynamic>>[
  {
    'code': 'tang',
    'name': '唐僧',
    'base_hp': 100,
    'base_attack': 4,
    'armor': 20,
    'aura_name': '佛光',
    'aura_desc': '周期回血光环，起手容错最高',
    'aura_params': <String, double>{'regen': 0.8},
    'weapon_code': 'staff_buddha_light',
    'unlock_level_no': 0,
    'unlock_merit_cost': 0,
  },
  {
    'code': 'wukong',
    'name': '悟空',
    'base_hp': 110,
    'base_attack': 10,
    'armor': 30,
    'aura_name': '大圣威压',
    'aura_desc': '击杀概率触发短暂转速提升',
    'aura_params': <String, double>{
      'kill_count': 30,
      'duration': 10,
      'proc_rate': 0.2,
      'buff_sec': 3,
      'spin_amp': 0.3,
    },
    'weapon_code': 'jingubang',
    'unlock_level_no': 8,
    'unlock_merit_cost': 5000,
  },
  {
    'code': 'bajie',
    'name': '八戒',
    'base_hp': 120,
    'base_attack': 6,
    'armor': 50,
    'aura_name': '贪食',
    'aura_desc': '拾取范围+经验获取加成',
    'aura_params': <String, double>{'pickup': 40, 'exp_amp': 0.15},
    'weapon_code': 'jiuchi_paba',
    'unlock_level_no': 12,
    'unlock_merit_cost': 5000,
  },
  {
    'code': 'shaseng',
    'name': '沙僧',
    'base_hp': 120,
    'base_attack': 8,
    'armor': 42,
    'aura_name': '坚韧',
    'aura_desc': '受击减伤/周期护盾',
    // 光环参数均由 journey_character_aura_params 后台可配，此处仅兜底：
    // hurt_reduce 受击减伤比例（与 ward 合流钳上限）、shield_per_level 每级
    // 护盾点数、shield_max 单次授予点数上限、shield_period 护盾周期秒。
    'aura_params': <String, double>{
      'armor': 6,
      'hurt_reduce': 0.1,
      'shield_per_level': 5,
      'shield_max': 200,
      'shield_period': 10,
    },
    'weapon_code': 'jiangyao_bangzhang',
    'unlock_level_no': 16,
    'unlock_merit_cost': 5000,
  },
  // ---- 非取经扩展角色（5；解锁难号按西游记原著出场章节锚定 81 难关名）----
  {
    'code': 'jinjiao',
    'name': '金角大王',
    'base_hp': 125,
    'base_attack': 8,
    'armor': 42,
    'aura_name': '移山劲',
    'aura_desc': '摄魂厚血的抗压前排',
    'aura_params': <String, double>{'armor': 4},
    'weapon_code': 'zijin_gourd',
    'unlock_level_no': 25, // 莲花洞高悬（紫金葫芦被收）
    'unlock_merit_cost': 12000,
  },
  {
    'code': 'honghaier',
    'name': '红孩儿',
    'base_hp': 105,
    'base_attack': 12,
    'armor': 24,
    'aura_name': '三昧真火',
    'aura_desc': '武器伤害 +8%，烈焰淬炼',
    'aura_params': <String, double>{'damage_amp': 0.08},
    'weapon_code': 'huojian_spear',
    'unlock_level_no': 31, // 请圣降妖（观音收为善财童子）
    'unlock_merit_cost': 12000,
  },
  {
    'code': 'nezha',
    'name': '哪吒',
    'base_hp': 115,
    'base_attack': 9,
    'armor': 34,
    'aura_name': '莲花化身',
    'aura_desc': '击杀加速成长的锋锐之姿',
    'aura_params': <String, double>{'exp_amp': 0.15},
    'weapon_code': 'qiankun_circle',
    'unlock_level_no': 40, // 普天神难伏（金兜山助战）
    'unlock_merit_cost': 25000,
  },
  {
    'code': 'laojun',
    'name': '太上老君',
    'base_hp': 100,
    'base_attack': 12,
    'armor': 24,
    'aura_name': '兜率炉火',
    'aura_desc': '炼器炉火淬炼的重击',
    // crit_rate 基础暴击率（暴伤光环的收益前提，缺省 5%）、crit_damage 暴击伤害
    'aura_params': <String, double>{'crit_damage': 0.2, 'crit_rate': 0.05},
    'weapon_code': 'sanmei_fire',
    'unlock_level_no': 41, // 问佛根源（老君收服独角兕）
    'unlock_merit_cost': 25000,
  },
  {
    'code': 'tieshan',
    'name': '铁扇公主',
    'base_hp': 110,
    'base_attack': 9,
    'armor': 26,
    'aura_name': '罡风偃月',
    'aura_desc': '武器伤害 +12%，罡风随身',
    'aura_params': <String, double>{'damage_amp': 0.12},
    'weapon_code': 'bajiao_fan',
    'unlock_level_no': 49, // 收缚魔王（火焰山三调芭蕉扇）
    'unlock_merit_cost': 50000,
  },
];

/// 法宝种子不携带 attr_key：该列在法宝模型与引擎中均无消费方，被动数值统一走武器参数表。
const List<Map<String, dynamic>> kJourneyWeaponSeed = <Map<String, dynamic>>[
  // 角色对应（4，初始环绕参数=引擎兜底口径，后台 journey_weapons 可调）
  {'code': 'jingubang', 'name': '金箍棒', 'category': 'active', 'attack_kind': 'orbit', 'description': '多段快转环，收割节奏最快', 'character_code': 'wukong',
   'orbit_speed': 4.0, 'inner_radius': 26, 'outer_radius': 96, 'blade_width': 22, 'base_damage': 13, 'starter_effect': 'pierce'},
  {'code': 'jiuchi_paba', 'name': '九齿钉耙', 'category': 'active', 'attack_kind': 'orbit', 'description': '多件宽环慢转，覆盖面最大', 'character_code': 'bajie',
   'orbit_speed': 2.4, 'inner_radius': 22, 'outer_radius': 126, 'blade_width': 30, 'base_damage': 11, 'starter_effect': 'knockback'},
  {'code': 'jiangyao_bangzhang', 'name': '降妖宝杖', 'category': 'active', 'attack_kind': 'orbit', 'description': '少件慢转重击', 'character_code': 'shaseng',
   'orbit_speed': 2.0, 'inner_radius': 26, 'outer_radius': 92, 'blade_width': 26, 'base_damage': 21, 'starter_effect': 'burn'},
  {'code': 'staff_buddha_light', 'name': '九环锡杖·佛光', 'category': 'active', 'attack_kind': 'orbit', 'description': '观音所赐九环锡杖：均衡环绕，佛光回血光环', 'character_code': 'tang',
   'orbit_speed': 3.3, 'inner_radius': 26, 'outer_radius': 104, 'blade_width': 24, 'base_damage': 14, 'starter_effect': 'lifesteal'},
  // 常规主动（5）：随角色解锁自动入池，按 attack_kind 常驻并行攻击（非环绕）。
  {'code': 'qiankun_circle', 'name': '乾坤圈', 'category': 'active', 'attack_kind': 'boomerang', 'description': '乾坤圈掷出回旋：中距连续命中', 'character_code': 'nezha',
   'base_damage': 16, 'base_interval_ms': 900, 'projectile_speed': 360, 'range_px': 300, 'pierce': 99, 'starter_effect': ''},
  {'code': 'sanmei_fire', 'name': '八卦炉真火', 'category': 'active', 'attack_kind': 'aura', 'description': '兜率宫八卦炉焰：少件重击带灼烧', 'character_code': 'laojun',
   'base_damage': 17, 'base_interval_ms': 1200, 'aoe_radius': 110, 'starter_effect': 'burn'},
  {'code': 'huojian_spear', 'name': '火尖枪', 'category': 'active', 'attack_kind': 'projectile', 'description': '火尖枪燎原：长杆点火，命中灼烧', 'character_code': 'honghaier',
   'base_damage': 18, 'base_interval_ms': 320, 'projectile_speed': 420, 'range_px': 480, 'pierce': 2, 'starter_effect': 'burn'},
  {'code': 'bajiao_fan', 'name': '芭蕉扇', 'category': 'active', 'attack_kind': 'beam', 'description': '芭蕉扇罡风：宽扇慢转，覆盖面最大', 'character_code': 'tieshan',
   'base_damage': 16, 'base_interval_ms': 1200, 'range_px': 420, 'starter_effect': ''},
  {'code': 'zijin_gourd', 'name': '紫金葫芦', 'category': 'active', 'attack_kind': 'magnet', 'description': '紫金葫芦摄魂：领域真伤，扩大拾取', 'character_code': 'jinjiao',
   'base_damage': 14, 'base_interval_ms': 1500, 'aoe_radius': 120, 'starter_effect': 'lifesteal'},
  // 被动加持（6）
  {'code': 'jindou_cloud', 'name': '筋斗云', 'category': 'passive', 'attack_kind': '', 'description': '移速提升'},
  {'code': 'pantao', 'name': '蟠桃', 'category': 'passive', 'attack_kind': '', 'description': '生命上限+回复'},
  {'code': 'renshen_guo', 'name': '人参果', 'category': 'passive', 'attack_kind': '', 'description': '经验加成'},
  {'code': 'bishui_pearl', 'name': '避水珠', 'category': 'passive', 'attack_kind': '', 'description': '环绕转速提升'},
  {'code': 'dingfeng_pearl', 'name': '定风丹', 'category': 'passive', 'attack_kind': '', 'description': '灵吉菩萨定风丹：全环半径提升'},
  {'code': 'shelizi', 'name': '舍利子', 'category': 'passive', 'attack_kind': '', 'description': '伤害提升'},
  // 特效触发（3）
  {'code': 'kunxian_rope', 'name': '幌金绳', 'category': 'effect', 'attack_kind': '', 'description': '莲花洞幌金绳：概率定身'},
  {'code': 'fanshang_thorns', 'name': '反伤荆棘', 'category': 'effect', 'attack_kind': '', 'description': '受击反伤'},
  {'code': 'baoji_thunder', 'name': '暴击雷引', 'category': 'effect', 'attack_kind': '', 'description': '暴击闪电链'},
  // 西游扩展批（功德解锁：3 被动 + 3 特效；relic_unlocks 定价）
  {'code': 'sanheng_mao', 'name': '三根毫毛', 'category': 'passive', 'attack_kind': '', 'description': '致命伤触发无敌效果并恢复少量生命值'},
  {'code': 'yujing_ping', 'name': '玉净瓶甘露', 'category': 'passive', 'attack_kind': '', 'description': '每 20 秒回复 20% 生命'},
  {'code': 'huoyan_jingjing', 'name': '火眼金睛', 'category': 'passive', 'attack_kind': '', 'description': '精英与妖王受伤 +20%'},
  {'code': 'zijin_ling', 'name': '紫金铃', 'category': 'effect', 'attack_kind': '', 'description': '命中 3 次引发妖火爆裂'},
  {'code': 'jinggang_zhuo', 'name': '金刚琢', 'category': 'effect', 'attack_kind': '', 'description': '周期套取最近妖物并使其虚弱'},
  {'code': 'yinyang_ping', 'name': '阴阳二气瓶', 'category': 'effect', 'attack_kind': '', 'description': '周期吸纳妖物定身灼烧'},
  // 西游新法宝批（被动 3 + 特效 3；功德解锁，数值走 weapon_params）
  {'code': 'jinlan_kasha', 'name': '锦襕袈裟', 'category': 'passive', 'attack_kind': '', 'description': '观音所赐，护体护甲提升'},
  {'code': 'feilong_staff', 'name': '飞龙宝杖', 'category': 'passive', 'attack_kind': '', 'description': '灵吉菩萨宝杖，命中击退增强'},
  {'code': 'bihuo_zhao', 'name': '辟火罩', 'category': 'passive', 'attack_kind': '', 'description': '观音辟火罩，减免火系伤害'},
  {'code': 'huntian_ling', 'name': '混天绫', 'category': 'effect', 'attack_kind': '', 'description': '哪吒混天绫，命中拖拽妖物近身'},
  {'code': 'fenghuo_lun', 'name': '风火轮', 'category': 'effect', 'attack_kind': '', 'description': '哪吒风火轮，点燃妖物并逐代扩散灼烧'},
  {'code': 'qixing_jian', 'name': '七星剑', 'category': 'effect', 'attack_kind': '', 'description': '金角七星剑，暴击对精英妖王追加真伤'},
  {'code': 'juyao_fan', 'name': '聚妖幡', 'category': 'effect', 'attack_kind': '', 'description': '招妖法幡，周期吸引范围妖物主动来攻'},
  {'code': 'zhaoyao_jing', 'name': '照妖镜', 'category': 'passive', 'attack_kind': '', 'description': '护盾抵伤时按减伤前伤害反震来源妖物'},
  {'code': 'zhenyao_zhong', 'name': '震妖钟', 'category': 'passive', 'attack_kind': '', 'description': '护盾破碎时向周围妖物造成范围震荡'},
];

const List<Map<String, dynamic>> kJourneyMonsterSeed = <Map<String, dynamic>>[
  // 五行山段（关 1~11）
  {'code': 'yin_jiangjun', 'ability_key': 'tiger_pounce', 'name': '寅将军', 'ai_tier': 'boss', 'base_hp': 3800, 'base_speed': 58, 'contact_damage': 22, 'size_scale': 1.9, 'exp_drop': 50, 'merit_drop': 20},
  {'code': 'yao_pig', 'name': '野猪精', 'ai_tier': 'normal', 'base_hp': 40, 'base_speed': 60, 'contact_damage': 8, 'size_scale': 1.0, 'exp_drop': 5},
  {'code': 'lang_yao', 'name': '狼妖', 'ai_tier': 'normal', 'base_hp': 30, 'base_speed': 92, 'contact_damage': 6, 'size_scale': 0.9, 'exp_drop': 5},
  {'code': 'hou_yao', 'name': '猴妖', 'ai_tier': 'normal', 'base_hp': 35, 'base_speed': 80, 'contact_damage': 7, 'size_scale': 0.95, 'exp_drop': 5},
  {'code': 'xiong_yao', 'name': '黑熊妖卒', 'ai_tier': 'elite', 'base_hp': 120, 'base_speed': 62, 'contact_damage': 11, 'size_scale': 1.35, 'exp_drop': 14},
  {'code': 'heixiong_jing', 'ability_key': 'black_wind', 'name': '黑熊精', 'ai_tier': 'boss', 'base_hp': 5000, 'base_speed': 55, 'contact_damage': 24, 'size_scale': 2.0, 'exp_drop': 60, 'merit_drop': 20},
  // 高老庄段（关 12~14）
  {'code': 'zhu_yao', 'name': '猪妖', 'ai_tier': 'normal', 'base_hp': 60, 'base_speed': 58, 'contact_damage': 10, 'size_scale': 1.05, 'exp_drop': 7},
  {'code': 'shan_chao', 'name': '山魈', 'ai_tier': 'normal', 'base_hp': 55, 'base_speed': 74, 'contact_damage': 9, 'size_scale': 1.0, 'exp_drop': 7},
  {'code': 'diao_yao', 'name': '雕妖', 'ai_tier': 'normal', 'base_hp': 48, 'base_speed': 100, 'contact_damage': 8, 'size_scale': 0.85, 'exp_drop': 7},
  {'code': 'huangfeng_jing', 'name': '黄风怪', 'ability_key': 'swift_wind', 'ai_tier': 'boss', 'base_hp': 9000, 'base_speed': 60, 'contact_damage': 29, 'size_scale': 2.1, 'exp_drop': 90, 'merit_drop': 30},
  // 流沙河段（关 15~19）
  {'code': 'shui_yao', 'name': '水妖', 'ai_tier': 'normal', 'base_hp': 85, 'base_speed': 55, 'contact_damage': 12, 'size_scale': 1.05, 'exp_drop': 9},
  {'code': 'sha_yao', 'name': '沙妖', 'ai_tier': 'normal', 'base_hp': 75, 'base_speed': 68, 'contact_damage': 11, 'size_scale': 1.0, 'exp_drop': 9},
  {'code': 'he_guai', 'name': '河怪', 'ai_tier': 'elite', 'base_hp': 220, 'base_speed': 52, 'contact_damage': 15, 'size_scale': 1.4, 'exp_drop': 20},
  // 白虎岭段（关 20）
  {'code': 'gutou_bing', 'name': '骷髅兵', 'ai_tier': 'normal', 'base_hp': 110, 'base_speed': 64, 'contact_damage': 14, 'size_scale': 1.0, 'exp_drop': 12},
  {'code': 'baigu_yaozu', 'name': '白骨妖卒', 'ai_tier': 'normal', 'base_hp': 95, 'base_speed': 76, 'contact_damage': 13, 'size_scale': 0.95, 'exp_drop': 12},
  {'code': 'yemao_jing', 'name': '野猫精', 'ai_tier': 'elite', 'base_hp': 260, 'base_speed': 88, 'contact_damage': 16, 'size_scale': 1.3, 'exp_drop': 26},
  {'code': 'baigu_jing', 'name': '白骨精', 'ability_key': 'bone_split', 'ai_tier': 'boss', 'base_hp': 24000, 'base_speed': 52, 'contact_damage': 35, 'size_scale': 2.3, 'exp_drop': 220, 'merit_drop': 60},
  // 原著妖王群像（白虎岭之后各章回实际妖怪，区域 boss_code 驱动）
  {'code': 'huangpao_guai', 'ability_key': 'inner_core', 'name': '黄袍怪', 'ai_tier': 'boss', 'base_hp': 34000, 'base_speed': 54, 'contact_damage': 38, 'size_scale': 2.3, 'exp_drop': 260, 'merit_drop': 70},
  {'code': 'jinjiao_dawang', 'name': '金角大王', 'ability_key': 'gourd_pull', 'ai_tier': 'boss', 'base_hp': 42000, 'base_speed': 52, 'contact_damage': 42, 'size_scale': 2.4, 'exp_drop': 320, 'merit_drop': 80},
  {'code': 'shili_guai', 'ability_key': 'fake_body', 'name': '狮猁怪', 'ai_tier': 'boss', 'base_hp': 50000, 'base_speed': 52, 'contact_damage': 45, 'size_scale': 2.4, 'exp_drop': 380, 'merit_drop': 90},
  {'code': 'honghaier', 'name': '圣婴大王·红孩儿', 'ability_key': 'samadhi_fire', 'ai_tier': 'boss', 'base_hp': 60000, 'base_speed': 58, 'contact_damage': 48, 'size_scale': 2.3, 'exp_drop': 460, 'merit_drop': 100},
  {'code': 'tuolong', 'ability_key': 'water_prison', 'name': '鼍龙', 'ai_tier': 'boss', 'base_hp': 68000, 'base_speed': 54, 'contact_damage': 48, 'size_scale': 2.4, 'exp_drop': 520, 'merit_drop': 110},
  {'code': 'huli_daxian', 'ability_key': 'five_thunder', 'name': '虎力大仙', 'ai_tier': 'boss', 'base_hp': 76000, 'base_speed': 52, 'contact_damage': 51, 'size_scale': 2.4, 'exp_drop': 580, 'merit_drop': 120},
  {'code': 'linggan_dawang', 'ability_key': 'ice_seal', 'name': '灵感大王', 'ai_tier': 'boss', 'base_hp': 84000, 'base_speed': 54, 'contact_damage': 51, 'size_scale': 2.5, 'exp_drop': 640, 'merit_drop': 130},
  {'code': 'dujiao_si', 'name': '独角兕大王', 'ability_key': 'iron_horn', 'ai_tier': 'boss', 'base_hp': 92000, 'base_speed': 52, 'contact_damage': 54, 'size_scale': 2.5, 'exp_drop': 700, 'merit_drop': 140},
  {'code': 'xiezi_jing', 'name': '蝎子精', 'ability_key': 'poison_mist', 'ai_tier': 'boss', 'base_hp': 100000, 'base_speed': 56, 'contact_damage': 54, 'size_scale': 2.4, 'exp_drop': 760, 'merit_drop': 150},
  {'code': 'liuer_mihou', 'ability_key': 'mirror', 'name': '六耳猕猴', 'ai_tier': 'boss', 'base_hp': 108000, 'base_speed': 60, 'contact_damage': 58, 'size_scale': 2.3, 'exp_drop': 820, 'merit_drop': 160},
  {'code': 'niu_mowang', 'name': '牛魔王', 'ability_key': 'unmovable', 'ai_tier': 'boss', 'base_hp': 116000, 'base_speed': 54, 'contact_damage': 61, 'size_scale': 2.6, 'exp_drop': 880, 'merit_drop': 170},
  {'code': 'jiutou_chong', 'name': '九头虫', 'ability_key': 'blood_frenzy', 'ai_tier': 'boss', 'base_hp': 124000, 'base_speed': 56, 'contact_damage': 61, 'size_scale': 2.5, 'exp_drop': 940, 'merit_drop': 180},
  {'code': 'shibagong', 'ability_key': 'root_bind', 'name': '劲节十八公', 'ai_tier': 'boss', 'base_hp': 130000, 'base_speed': 50, 'contact_damage': 61, 'size_scale': 2.4, 'exp_drop': 990, 'merit_drop': 190},
  {'code': 'huangmei_dawang', 'ability_key': 'golden_bag', 'name': '黄眉大王', 'ai_tier': 'boss', 'base_hp': 138000, 'base_speed': 52, 'contact_damage': 64, 'size_scale': 2.5, 'exp_drop': 1050, 'merit_drop': 200},
  {'code': 'honglin_mang', 'ability_key': 'devour', 'name': '红鳞大蟒', 'ai_tier': 'boss', 'base_hp': 144000, 'base_speed': 56, 'contact_damage': 64, 'size_scale': 2.6, 'exp_drop': 1100, 'merit_drop': 210},
  {'code': 'sai_taishui', 'ability_key': 'three_bells', 'name': '赛太岁', 'ai_tier': 'boss', 'base_hp': 150000, 'base_speed': 54, 'contact_damage': 67, 'size_scale': 2.5, 'exp_drop': 1160, 'merit_drop': 220},
  {'code': 'baiyan_mojun', 'name': '百眼魔君', 'ability_key': 'spider_web', 'ai_tier': 'boss', 'base_hp': 156000, 'base_speed': 54, 'contact_damage': 67, 'size_scale': 2.5, 'exp_drop': 1220, 'merit_drop': 230},
  {'code': 'dapeng', 'name': '大鹏金翅雕', 'ability_key': 'roc_speed', 'ai_tier': 'boss', 'base_hp': 162000, 'base_speed': 60, 'contact_damage': 70, 'size_scale': 2.6, 'exp_drop': 1280, 'merit_drop': 240},
  {'code': 'bailu_jing', 'ability_key': 'spear_thrust', 'name': '白鹿精', 'ai_tier': 'boss', 'base_hp': 168000, 'base_speed': 54, 'contact_damage': 70, 'size_scale': 2.4, 'exp_drop': 1330, 'merit_drop': 250},
  {'code': 'laoshu_jing', 'ability_key': 'earth_trap', 'name': '金鼻白毛老鼠精', 'ai_tier': 'boss', 'base_hp': 174000, 'base_speed': 56, 'contact_damage': 74, 'size_scale': 2.3, 'exp_drop': 1390, 'merit_drop': 260},
  {'code': 'nanshan_dawang', 'ability_key': 'plum_flower', 'name': '南山大王', 'ai_tier': 'boss', 'base_hp': 180000, 'base_speed': 54, 'contact_damage': 74, 'size_scale': 2.4, 'exp_drop': 1450, 'merit_drop': 270},
  {'code': 'jiuling_yuansheng', 'ability_key': 'nine_seize', 'name': '九灵元圣', 'ai_tier': 'boss', 'base_hp': 186000, 'base_speed': 52, 'contact_damage': 77, 'size_scale': 2.7, 'exp_drop': 1510, 'merit_drop': 280},
  {'code': 'pihan_dawang', 'ability_key': 'ice_charge', 'name': '辟寒大王', 'ai_tier': 'boss', 'base_hp': 192000, 'base_speed': 54, 'contact_damage': 77, 'size_scale': 2.5, 'exp_drop': 1570, 'merit_drop': 290},
  {'code': 'yutu_jing', 'ability_key': 'moon_guard', 'name': '玉兔精', 'ai_tier': 'boss', 'base_hp': 198000, 'base_speed': 58, 'contact_damage': 80, 'size_scale': 2.3, 'exp_drop': 1630, 'merit_drop': 300},
  // 原著精英妖将
  {'code': 'yinjiao_dawang', 'name': '银角大王', 'ai_tier': 'boss', 'ability_key': 'gourd_pull', 'base_hp': 40000, 'base_speed': 54, 'contact_damage': 41, 'size_scale': 2.4, 'exp_drop': 310, 'merit_drop': 78},
  {'code': 'hu_xianfeng', 'name': '虎先锋', 'ai_tier': 'elite', 'base_hp': 1500, 'base_speed': 66, 'contact_damage': 20, 'size_scale': 1.7, 'exp_drop': 80},
  {'code': 'luli_daxian', 'ability_key': 'deer_belly', 'name': '鹿力大仙', 'ai_tier': 'boss', 'base_hp': 68000, 'base_speed': 58, 'contact_damage': 48, 'size_scale': 2.3, 'exp_drop': 520, 'merit_drop': 110},
  {'code': 'yangli_daxian', 'ability_key': 'ram_oil', 'name': '羊力大仙', 'ai_tier': 'boss', 'base_hp': 70000, 'base_speed': 60, 'contact_damage': 49, 'size_scale': 2.3, 'exp_drop': 540, 'merit_drop': 115},
  {'code': 'youlai_qu', 'name': '有来有去', 'ai_tier': 'elite', 'base_hp': 3200, 'base_speed': 62, 'contact_damage': 28, 'size_scale': 1.4, 'exp_drop': 125},
  {'code': 'yumian_gongzhu', 'name': '玉面公主', 'ai_tier': 'elite', 'base_hp': 2600, 'base_speed': 64, 'contact_damage': 26, 'size_scale': 1.5, 'exp_drop': 110},
  {'code': 'benboer_ba', 'name': '奔波儿灞', 'ai_tier': 'elite', 'base_hp': 3000, 'base_speed': 56, 'contact_damage': 28, 'size_scale': 1.7, 'exp_drop': 120},
  {'code': 'zhizhu_jing', 'name': '蜘蛛精', 'ai_tier': 'elite', 'base_hp': 3400, 'base_speed': 62, 'contact_damage': 30, 'size_scale': 1.7, 'exp_drop': 130},
  {'code': 'qingshi_jing', 'name': '青狮精', 'ai_tier': 'boss', 'ability_key': 'devour', 'base_hp': 128000, 'base_speed': 54, 'contact_damage': 62, 'size_scale': 2.6, 'exp_drop': 980, 'merit_drop': 190},
  {'code': 'baixiang_jing', 'name': '白象精', 'ai_tier': 'boss', 'ability_key': 'trunk_coil', 'base_hp': 122000, 'base_speed': 52, 'contact_damage': 60, 'size_scale': 2.7, 'exp_drop': 950, 'merit_drop': 185},
  {'code': 'huangshi_jing', 'name': '黄狮精', 'ai_tier': 'elite', 'base_hp': 4600, 'base_speed': 58, 'contact_damage': 34, 'size_scale': 1.9, 'exp_drop': 160},
  {'code': 'bishu_dawang', 'name': '辟暑大王', 'ai_tier': 'elite', 'base_hp': 5000, 'base_speed': 56, 'contact_damage': 36, 'size_scale': 2.0, 'exp_drop': 170},
  {'code': 'bichen_dawang', 'name': '辟尘大王', 'ai_tier': 'elite', 'base_hp': 5400, 'base_speed': 56, 'contact_damage': 36, 'size_scale': 2.0, 'exp_drop': 180},
  // 原著妖卒
  {'code': 'xiao_zuanfeng', 'name': '小钻风', 'ai_tier': 'normal', 'base_hp': 2000, 'base_speed': 70, 'contact_damage': 26, 'size_scale': 1.2, 'exp_drop': 40},
  // 试炼幻影神佛（与 journey_phantom_stages.phantom_code 一一对应；数值取线上 journey_monsters，
  // 远端配置缺失时兜底仍可完成幻影关，不因 Boss 解析不到而卡死进度）。
  {'code': 'guanyin', 'name': '观音菩萨', 'sprite_key': 'guanyin', 'ai_tier': 'boss', 'base_hp': 234000, 'base_speed': 58, 'contact_damage': 90, 'size_scale': 2.5, 'exp_drop': 1940, 'merit_drop': 355},
  {'code': 'nezha', 'name': '哪吒', 'sprite_key': 'nezha', 'ai_tier': 'boss', 'base_hp': 204000, 'base_speed': 64, 'contact_damage': 84, 'size_scale': 2.2, 'exp_drop': 1690, 'merit_drop': 310},
  {'code': 'erlang_shen', 'name': '二郎神', 'sprite_key': 'erlang_shen', 'ai_tier': 'boss', 'base_hp': 210000, 'base_speed': 62, 'contact_damage': 88, 'size_scale': 2.5, 'exp_drop': 1740, 'merit_drop': 320},
  {'code': 'tieshan_gongzhu', 'name': '铁扇公主', 'sprite_key': 'tieshan_gongzhu', 'ai_tier': 'boss', 'base_hp': 216000, 'base_speed': 56, 'contact_damage': 90, 'size_scale': 2.4, 'exp_drop': 1790, 'merit_drop': 330},
  {'code': 'zhenyuanzi', 'name': '镇元子', 'sprite_key': 'zhenyuanzi', 'ai_tier': 'boss', 'base_hp': 204000, 'base_speed': 54, 'contact_damage': 86, 'size_scale': 2.6, 'exp_drop': 1690, 'merit_drop': 310},
  {'code': 'pansi_dawang', 'name': '盘丝大王', 'sprite_key': 'pansi_dawang', 'ai_tier': 'boss', 'base_hp': 198000, 'base_speed': 58, 'contact_damage': 82, 'size_scale': 2.4, 'exp_drop': 1640, 'merit_drop': 300},
  {'code': 'qing_shi_jing', 'name': '青狮精', 'sprite_key': 'qing_shi_jing', 'ai_tier': 'boss', 'base_hp': 228000, 'base_speed': 54, 'contact_damage': 94, 'size_scale': 2.7, 'exp_drop': 1890, 'merit_drop': 350},
  {'code': 'bai_xiang_jing', 'name': '白象精', 'sprite_key': 'bai_xiang_jing', 'ai_tier': 'boss', 'base_hp': 222000, 'base_speed': 52, 'contact_damage': 92, 'size_scale': 2.7, 'exp_drop': 1840, 'merit_drop': 340},
  {'code': 'diyu_guwang', 'name': '地府鬼王', 'sprite_key': 'diyu_guwang', 'ai_tier': 'boss', 'base_hp': 200000, 'base_speed': 52, 'contact_damage': 86, 'size_scale': 2.6, 'exp_drop': 1660, 'merit_drop': 305},
  {'code': 'taishang_laojun', 'name': '太上老君', 'sprite_key': 'taishang_laojun', 'ai_tier': 'boss', 'base_hp': 230000, 'base_speed': 50, 'contact_damage': 95, 'size_scale': 2.6, 'exp_drop': 1900, 'merit_drop': 350},
  {'code': 'rulai', 'name': '如来佛祖', 'sprite_key': 'rulai', 'ai_tier': 'boss', 'base_hp': 240000, 'base_speed': 50, 'contact_damage': 96, 'size_scale': 2.8, 'exp_drop': 2000, 'merit_drop': 360},
];

/// 五行天赋分支种子（4 角色 × 5 系 × 3 分支 = 60 行）：分支树制——每系
/// core 本源枝 8 层（核心属性）/ growth 生息枝 5 层（第二属性）/
/// sig 化形枝 3 层（标志强化），点亮双消耗（1 天赋点 + cost_base×
/// 层号 功德），本源枝自由修、下一组需本系与生我者系前一组均修满的
/// 分组解锁在 App 端判定。

/// 系 → (core, growth, sig) 每层数值（与 SQL 种子一致）。
const Map<String, List<num>> _kJourneyBranchValue =
    <String, List<num>>{
  'metal': <num>[0.03, 0.05, 1],
  'wood': <num>[8, 0.3, 1],
  'water': <num>[0.02, 0.04, 1],
  'fire': <num>[0.03, 0.015, 1],
  'earth': <num>[1, 8, 1],
};

/// 系 → (core, growth, sig) attr_key。
const Map<String, List<String>> _kJourneyBranchAttr =
    <String, List<String>>{
  'metal': <String>['attack', 'crit_damage', 'signature_metal'],
  'wood': <String>['max_hp', 'regen', 'signature_wood'],
  'water': <String>['attack_speed', 'exp_gain', 'signature_water'],
  'fire': <String>['damage_amp', 'crit_rate', 'signature_fire'],
  'earth': <String>['armor', 'pickup_range', 'signature_earth'],
};

/// 系 → (core, growth, sig) 每层效果说明。
const Map<String, List<String>> _kJourneyBranchDesc =
    <String, List<String>>{
  'metal': <String>[
    '每层 攻击力 +3%',
    '每层 暴击伤害 +5%',
    '每层 武器伤害 +5%',
  ],
  'wood': <String>[
    '每层 生命上限 +8',
    '每层 自动回复 +0.3/秒',
    '点亮 回复翻倍+生命上限+10%；3 层 回复+1/秒',
  ],
  'water': <String>[
    '每层 环绕转速 +2%',
    '每层 经验获取 +4%',
    '每层 环绕转速突破 +5%',
  ],
  'fire': <String>[
    '每层 武器伤害 +3%',
    '每层 暴击率 +1.5%',
    '每层 武器伤害 +5%',
  ],
  'earth': <String>[
    '每层 护甲 +1',
    '每层 拾取范围 +8',
    '点亮 拾取磁吸全屏；每层 护甲 +1.5',
  ],
};

/// 分支中文名（名称拼接用）。
const Map<String, String> _kJourneyBranchNames = <String, String>{
  'core': '本源',
  'growth': '生息',
  'sig': '化形',
};

/// 基础功德价（第 n 层消耗 = 此值 × n；与 SQL cost_base 默认一致）。
const int _kJourneyTrackCostBase = 30;

/// 加强点（五系修满 80 层后第 81 点）固定功德价（里程碑式封顶，
/// 不随层数平方膨胀；与 cost_base 解耦，后台可按需调 journey_globals）。
const int kJourneyTalentEnhanceCost = 1500;

const Map<String, String> _kJourneyTalentCharNames = <String, String>{
  'tang': '唐僧',
  'wukong': '悟空',
  'bajie': '八戒',
  'shaseng': '沙僧',
  'nezha': '哪吒',
  'honghaier': '红孩儿',
  'tieshan': '铁扇公主',
  'laojun': '太上老君',
  'jinjiao': '金角大王',
};

const Map<String, String> _kJourneyTalentElementNames = <String, String>{
  'metal': '锐金',
  'wood': '青木',
  'water': '玄水',
  'fire': '离火',
  'earth': '厚土',
};

List<Map<String, dynamic>> buildJourneyTalentBranchSeed() =>
    <Map<String, dynamic>>[
      for (final char in kJourneyTalentChars)
        for (final element in kJourneyTalentElements)
          for (final (i, branch) in kJourneyTalentBranchTypes.indexed)
            {
              'character_code': char,
              'element': element,
              'branch_type': branch,
              'branch_code': journeyBranchCode(char, element, branch),
              'seq': i + 1,
              'name': '${_kJourneyTalentCharNames[char]}'
                  '·${_kJourneyTalentElementNames[element]}'
                  '·${_kJourneyBranchNames[branch]}',
              'attr_key': _kJourneyBranchAttr[element]![i],
              'value_per_level': _kJourneyBranchValue[element]![i],
              'max_lv': kJourneyBranchMaxLv[branch],
              'cost_base': _kJourneyTrackCostBase,
              'effect_desc': _kJourneyBranchDesc[element]![i],
            },
    ];

/// 三选一基础值成长卡兜底（远端 journey_upgrade_cards 优先）。
/// 名称与数值入表，展示文案由引擎按 code + 数值生成；类内均匀随机抽取，
/// enabled=false 不入池。抽卡权重只在四类之间配置。
const List<Map<String, dynamic>> kJourneyUpgradeCardSeed =
    <Map<String, dynamic>>[
  {'code': 'attack', 'name': '伏魔真力', 'value': 50, 'enabled': true, 'sort_order': 1},
  {'code': 'move_speed', 'name': '筋斗云气', 'value': 0.09, 'enabled': true, 'sort_order': 2},
  {'code': 'max_hp', 'name': '蟠桃益气', 'value': 20, 'enabled': true, 'sort_order': 3},
  {'code': 'regen', 'name': '木灵回春', 'value': 1.0, 'enabled': true, 'sort_order': 4},
  {'code': 'pickup_range', 'name': '紫金磁引', 'value': 18, 'enabled': true, 'sort_order': 5},
];

/// 武器维度槽定义兜底（远端 journey_weapon_slots 优先；8 槽上限 9 级 + clone 槽）。
/// 6 主动槽=维度槽：初始武器占 1 特效槽（角色映射见引擎），空槽由
/// 三选一「习得」卡填入；每级效果/上限为运营配置，此处仅兜底。
const List<Map<String, dynamic>> kJourneySlotDefSeed =
    <Map<String, dynamic>>[
  {'code': 'radius', 'name': '臂展', 'kind': 'attribute', 'base_value': 14, 'effect_per_level': '武器臂长 +14', 'max_level': 9, 'value_per_level': 14},
  {'code': 'speed', 'name': '转速', 'kind': 'attribute', 'base_value': 0.1, 'effect_per_level': '环绕转速 +10%', 'max_level': 9, 'value_per_level': 0.1},
  {'code': 'damage', 'name': '伤害', 'kind': 'attribute', 'base_value': 0.2, 'effect_per_level': '武器伤害 +20%', 'max_level': 9, 'value_per_level': 0.2},
  {'code': 'knockback', 'name': '击退', 'kind': 'effect', 'base_value': 10, 'effect_per_level': '击退 +6', 'max_level': 9, 'value_per_level': 4},
  {'code': 'lifesteal', 'name': '汲取', 'kind': 'effect', 'base_value': 0.03, 'effect_per_level': '命中回血 3%', 'max_level': 9, 'value_per_level': 0.015},
  {'code': 'pierce', 'name': '穿刺', 'kind': 'effect', 'base_value': 0.1, 'effect_per_level': '无视护甲 10%', 'max_level': 9, 'value_per_level': 0.025},
  {'code': 'magnet', 'name': '磁吸', 'kind': 'effect', 'base_value': 40, 'effect_per_level': '拾取范围 +40', 'max_level': 9, 'value_per_level': 40},
  {'code': 'burn', 'name': '灼烧', 'kind': 'effect', 'base_value': 20, 'effect_per_level': '点燃 20/秒', 'max_level': 9, 'value_per_level': 20},
  // 分身上限 5（总扇叶 = 本尊 1 + 分身 5 = 6，引擎钳 ≤6；与远端 max_level=5 对齐）
  {'code': 'clone', 'name': '分身', 'kind': 'attribute', 'base_value': 1, 'effect_per_level': '+1 尊武器分身', 'max_level': 5},
  // 暴击体系补全（暴击/暴伤/护甲局内成长路径；暴击率钳 60%、暴伤钳 200%）
  {'code': 'crit_rate', 'name': '暴击', 'kind': 'attribute', 'base_value': 0.05, 'effect_per_level': '暴击率 +5%', 'max_level': 9},
  {'code': 'crit_damage', 'name': '暴伤', 'kind': 'attribute', 'base_value': 0.06, 'effect_per_level': '暴击伤害 +6%', 'max_level': 9, 'value_per_level': 0.06},
  {'code': 'armor', 'name': '护甲', 'kind': 'attribute', 'base_value': 5, 'effect_per_level': '护甲 +5', 'max_level': 9, 'value_per_level': 5},
  // 新维度槽（扩展角色玩法）：抽取权重只在四类之间配置，类内均匀随机。
  {'code': 'vitality', 'name': '生机', 'kind': 'attribute', 'base_value': 0.05, 'effect_per_level': '生命上限 +5%', 'max_level': 9, 'value_per_level': 0.05},
  {'code': 'cloud', 'name': '腾云', 'kind': 'attribute', 'base_value': 0.05, 'effect_per_level': '移动速度 +5%', 'max_level': 9, 'value_per_level': 0.05},
  {'code': 'ward', 'name': '金刚', 'kind': 'attribute', 'base_value': 0.04, 'effect_per_level': '受击减伤 +4%', 'max_level': 9, 'value_per_level': 0.04},
  {'code': 'recovery', 'name': '回元', 'kind': 'effect', 'base_value': 0.05, 'effect_per_level': '每 4 秒按缺失生命 5% 回复', 'max_level': 9, 'value_per_level': 0.05, 'period_sec': 4},
  {'code': 'shield', 'name': '护体', 'kind': 'effect', 'base_value': 10, 'effect_per_level': '每 4 秒获额外护盾', 'max_level': 9, 'value_per_level': 10, 'period_sec': 4},
  {'code': 'slow', 'name': '缚灵', 'kind': 'effect', 'base_value': 0.06, 'effect_per_level': '臂展内妖物减速 6%', 'max_level': 9, 'value_per_level': 0.06},
  // 金钟罩：盾抵反震的基础倍率，按等级×每级增量叠加照妖镜额外倍率
  {'code': 'reflect', 'name': '金钟罩', 'kind': 'attribute', 'base_value': 0.15, 'effect_per_level': '盾抵反震倍率 +15%', 'max_level': 9, 'value_per_level': 0.15},
  // 处决：任意伤害后残血斩杀；普通怪血线 1%+每级增量，妖王按绝对血线双钳
  {'code': 'execute', 'name': '处决', 'kind': 'attribute', 'base_value': 0.02, 'effect_per_level': '血量低于斩杀线触发处决', 'max_level': 9, 'value_per_level': 0.0175},
  // 低血增益：每缺失 10% 血量升 1 档，到 10% 血量阈值封顶
  {'code': 'bloodlust', 'name': '嗜血', 'kind': 'attribute', 'base_value': 0.06, 'effect_per_level': '低血攻速 +6%/档', 'max_level': 9, 'value_per_level': 0.06},
  {'code': 'desperation', 'name': '背水一战', 'kind': 'attribute', 'base_value': 0.0333, 'effect_per_level': '低血增伤 +3.3%/档', 'max_level': 9, 'value_per_level': 0.0333333333},
  // 超音速：静态移速每超出基准 30 px/s 计一档，按等级增伤，自身不加移速
  {'code': 'supersonic', 'name': '超音速', 'kind': 'attribute', 'base_value': 0.033, 'effect_per_level': '高移速获得增伤', 'max_level': 9, 'value_per_level': 0.0333333333},
  // 重击：按等级降低环绕转速换单次命中增伤，降速量钳到乘区下限
  {'code': 'heavy_strike', 'name': '重击', 'kind': 'attribute', 'base_value': 0.1, 'effect_per_level': '转速−5%/级·增伤+10%/级', 'max_level': 9, 'value_per_level': 0.10},
  // 负重：按等级降低移速乘区换单次命中增伤，降速量钳到乘区下限，与超音速互斥
  {'code': 'burden', 'name': '负重', 'kind': 'attribute', 'base_value': 0.1, 'effect_per_level': '移速−5%/级·增伤+10%/级', 'max_level': 9, 'value_per_level': 0.10},
  // 命中特效：乾坤加盾（1~9 级 20~100 点）、淬毒（1~9 级 5%~30%/秒·5 秒）
  {'code': 'qiankun', 'name': '乾坤', 'kind': 'effect', 'base_value': 20, 'effect_per_level': '命中获护盾 20~100', 'max_level': 9, 'value_per_level': 10},
  {'code': 'poison', 'name': '淬毒', 'kind': 'effect', 'base_value': 0.05, 'effect_per_level': '命中中毒 5%~30%/秒·5秒', 'max_level': 9, 'value_per_level': 0.03125},
];

/// 试炼幻影阵容：神佛/道祖等正派仙尊不进常规妖王池，只作为试炼幻影关卡
/// 的对手与备选新角色候选。此处集中登记，供无尽妖潮排除、图鉴档位标注、
/// 关卡编排共用；与 journey_monsters 的 code 同键空间。
const Set<String> kJourneyPhantomBossCodes = <String>{
  'zhenyuanzi',
  'erlang_shen',
  'tieshan_gongzhu',
  'rulai',
  'pansi_dawang',
  'bai_xiang_jing',
  'qing_shi_jing',
  'guanyin',
  'nezha',
  'diyu_guwang',
  'taishang_laojun',
};

/// 维度槽解锁规则内置种子（镜像 journey_unlock_entries 的 slot 门控）。
/// 配置表未加载/失败时兜底，避免门控槽在离线或配置异常时开局入池；
/// 基础六槽（radius/speed/damage/lifesteal/pierce/armor）无规则=直接可用。
const List<Map<String, dynamic>> kJourneyUnlockEntrySeed =
    <Map<String, dynamic>>[
  {'code': 'slot:execute', 'target_kind': 'slot', 'target_code': 'execute', 'condition_type': 'achievement', 'condition_value': 'journey_first_clear_20', 'merit_cost': 6000, 'remark': '处决·三打白骨精'},
  {'code': 'slot:bloodlust', 'target_kind': 'slot', 'target_code': 'bloodlust', 'condition_type': 'boss_killed', 'condition_value': 'honghaier', 'merit_cost': 6000, 'remark': '嗜血·伏诛红孩儿'},
  {'code': 'slot:heavy_strike', 'target_kind': 'slot', 'target_code': 'heavy_strike', 'condition_type': 'boss_killed', 'condition_value': 'jiuling_yuansheng', 'merit_cost': 6000, 'remark': '重击·伏诛九灵元圣'},
  {'code': 'slot:burden', 'target_kind': 'slot', 'target_code': 'burden', 'condition_type': 'boss_killed', 'condition_value': 'baixiang_jing', 'merit_cost': 5000, 'remark': '负重·伏诛白象精'},
  {'code': 'slot:desperation', 'target_kind': 'slot', 'target_code': 'desperation', 'condition_type': 'boss_killed', 'condition_value': 'niu_mowang', 'merit_cost': 5000, 'remark': '背水一战·伏诛牛魔王'},
  {'code': 'slot:reflect', 'target_kind': 'slot', 'target_code': 'reflect', 'condition_type': 'achievement', 'condition_value': 'journey_kills_5000', 'merit_cost': 5000, 'remark': '金钟罩·伏魔万夫'},
  {'code': 'slot:crit_damage', 'target_kind': 'slot', 'target_code': 'crit_damage', 'condition_type': 'achievement', 'condition_value': 'journey_merit_2000', 'merit_cost': 5000, 'remark': '暴伤·功德圆满'},
  {'code': 'slot:supersonic', 'target_kind': 'slot', 'target_code': 'supersonic', 'condition_type': 'boss_killed', 'condition_value': 'dapeng', 'merit_cost': 5000, 'remark': '超音速·伏诛大鹏金翅雕'},
  {'code': 'slot:clone', 'target_kind': 'slot', 'target_code': 'clone', 'condition_type': 'boss_killed', 'condition_value': 'liuer_mihou', 'merit_cost': 4500, 'remark': '分身·伏诛六耳猕猴'},
  {'code': 'slot:crit_rate', 'target_kind': 'slot', 'target_code': 'crit_rate', 'condition_type': 'achievement', 'condition_value': 'journey_kills_1000', 'merit_cost': 4000, 'remark': '暴击·降妖百户'},
  {'code': 'slot:qiankun', 'target_kind': 'slot', 'target_code': 'qiankun', 'condition_type': 'boss_killed', 'condition_value': 'dujiao_si', 'merit_cost': 4000, 'remark': '乾坤·伏诛独角兕'},
  {'code': 'slot:poison', 'target_kind': 'slot', 'target_code': 'poison', 'condition_type': 'boss_killed', 'condition_value': 'xiezi_jing', 'merit_cost': 4000, 'remark': '淬毒·伏诛蝎子精'},
  {'code': 'slot:ward', 'target_kind': 'slot', 'target_code': 'ward', 'condition_type': 'level_cleared', 'condition_value': '20', 'merit_cost': 4000, 'remark': '金刚·通关第20难'},
  {'code': 'slot:vitality', 'target_kind': 'slot', 'target_code': 'vitality', 'condition_type': 'total_kills', 'condition_value': '1000', 'merit_cost': 3000, 'remark': '生机·累计击杀1000'},
  {'code': 'slot:shield', 'target_kind': 'slot', 'target_code': 'shield', 'condition_type': 'merit_earned', 'condition_value': '5000', 'merit_cost': 3000, 'remark': '护体·累计功德5000'},
  {'code': 'slot:recovery', 'target_kind': 'slot', 'target_code': 'recovery', 'condition_type': 'achievement', 'condition_value': 'journey_revive_first', 'merit_cost': 3000, 'remark': '回元·还魂初试'},
  {'code': 'slot:slow', 'target_kind': 'slot', 'target_code': 'slow', 'condition_type': 'boss_killed', 'condition_value': 'huangmei_dawang', 'merit_cost': 3000, 'remark': '缚灵·伏诛黄眉大王'},
  {'code': 'slot:cloud', 'target_kind': 'slot', 'target_code': 'cloud', 'condition_type': 'none', 'merit_cost': 2000, 'remark': '腾云·纯功德直购'},
  {'code': 'slot:magnet', 'target_kind': 'slot', 'target_code': 'magnet', 'condition_type': 'none', 'merit_cost': 1500, 'remark': '磁吸·纯功德直购'},
];

// ---- 局外玩法种子（M3；镜像 SQL 种子 feature_journey_m3_20261105）----

/// 还魂复活功德基准价（journey_globals.revive_merit_base）；
/// 实际消耗 = 基准 × 当前角色等级，但封顶 [kJourneyReviveMeritCap]，
/// 单局 1 次（局内控制）。
const int kJourneyReviveMeritBase = 60;

/// 还魂复活功德封顶：基准价随角色等级增长后钳在此值，避免高等级天价
/// （journey_globals.revive_merit_cap 可覆盖）。
const int kJourneyReviveMeritCap = 2000;

/// 角色等级上限（journey_globals.char_level_cap 镜像；满级经验条恒满）。
const int kJourneyCharLevelCap = 99;

/// 开局铺场只数（journey_globals.initial_pack_size 镜像；0=关闭铺场）。
const int kJourneyInitialPackSize = 24;

/// 妖穴集中概率（journey_globals.spawn_den_ratio 镜像，0~1；
/// 刷怪点落入 demon_den 热区的比例）。
const double kJourneySpawnDenRatio = 0.35;

/// 波次关循环层精英混入比例（journey_battle_params.spawn.loop_elite_ratio
/// 镜像）：保护期后每次循环层刷怪抽精英的概率。
const double kJourneySpawnLoopEliteRatio = 0.18;

/// 主线精英波复刷周期（journey_battle_params.spawn.elite_wave_repeat_sec
/// 镜像）：时间轴精英波刷完后按该周期复刷。
const double kJourneyEliteWaveRepeatSec = 45;

/// 关卡同屏总量基准（journey_battle_params.spawn.story_monster_cap 镜像）：
/// 以首关地图面积为基准，运行时按面积放大，让各关怪物密度接近首关。
/// 附近密度由玩家附近刷怪上限与全图落点比例共同控制。
const int kJourneyStoryMonsterCap = 320;

/// 关卡总量缩放的基准地图边长：与首关 worldSize 对齐。
const double kJourneyStoryCapWorldBase = 3360;

/// 关卡同屏总量封顶：限制大地图实体数与遍历开销。
const int kJourneyStoryCapCeiling = 4000;

/// 关卡全图落点比例（journey_battle_params.spawn.story_far_spawn_ratio
/// 镜像）：命中的刷怪在全图均匀取点，其余落在玩家活动环带或妖穴热区。
const double kJourneyStoryFarSpawnRatio = 0.6;

/// 关卡全图落点的四边留白：与本模式开局铺场共用，独立于无尽边界参数。
const double kJourneyStoryFarEdgeMargin = 80;

/// 每日游历同屏怪物上限（journey_battle_params.spawn.daily_monster_cap 镜像）。
const int kJourneyDailyMonsterCap = 120;

/// 无尽妖潮同屏怪物上限（journey_battle_params.spawn.endless_monster_cap 镜像）。
const int kJourneyEndlessMonsterCap = 120;

/// 玩家附近刷怪上限（journey_battle_params.spawn.local_spawn_cap 镜像）：
/// 仅关卡模式生效：计数半径内非妖王怪达到该值即停刷，沿途冻结怪
/// 不占用当前位置的补怪额度。
const int kJourneyLocalSpawnCap = 140;

/// 局部刷怪计数半径（journey_battle_params.spawn.local_spawn_radius 镜像）：
/// 与离屏冻结距离对齐，半径内活跃怪计入局部上限。
const double kJourneyLocalSpawnRadius = 1400;

/// 妖王天赋点掉率（journey_globals.talent_drop_rate 镜像，0~1；
/// 末场伏诛判定命中后全账号共享天赋点池 +1；点池不设上限）。
const double kJourneyTalentDropRate = 0.10;

/// 妖王首次降临延迟（秒；journey_globals.boss_spawn_delay_sec 可覆盖）。
const int kJourneyBossSpawnDelaySec = 300;

/// 妖王降临倒计时提醒窗口（秒；journey_globals.boss_warn_sec 可覆盖）：
/// 剩余时间 ≤ 该值时罗盘位展示倒计时，0=关闭提醒。
const int kJourneyBossWarnSec = 10;

/// 妖王阵亡（多场战）到复活/新妖王降临的冷却（秒；
/// journey_globals.boss_respawn_cd_sec 可覆盖）：冷却期间罗盘位展示倒计时，
/// 归零后据点重生（如「三打白骨精」击败一场后等冷却再刷新）。
const int kJourneyBossRespawnCdSec = 10;

/// 妖王降临前的幻影预告时长（秒；journey_battle_params.boss
/// arrival_phantom_sec 可覆盖）：预告展示半透明虚影与读秒，
/// 归零后在原位替换为真身；0=关闭预告、按直接降临处理。
const double kJourneyBossArrivalPhantomSec = 5.0;

/// 前期发育保护期（秒；journey_globals.early_game_protect_sec 可覆盖）：
/// 期间只刷普通怪，留出发育窗口。
const int kJourneyEarlyGameProtectSec = 60;

/// 保护期结束后精英率每分钟增量（journey_globals.elite_rate_per_min
/// 可覆盖）；实际精英率随时间线性增长并钳到 [kJourneyEliteRateCap]。
const double kJourneyEliteRatePerMin = 0.06;

/// 精英率上限：后期仍保留普通怪，避免盘面全为精英。
const double kJourneyEliteRateCap = 0.60;

/// 掉落表种子（journey_drops；4 组 11 行镜像 SQL 种子，weight=0 行
/// 不掉落，breakable 组「空掉落」行 pickup_code 为 null）。
const List<Map<String, dynamic>> kJourneyDropSeed =
    <Map<String, dynamic>>[
  {'table_code': 'monster_normal', 'source_kind': 'monster', 'pickup_code': 'xianghuo', 'weight': 100, 'qty_min': 1, 'qty_max': 2},
  {'table_code': 'monster_normal', 'source_kind': 'monster', 'pickup_code': 'gongde_tongqian', 'weight': 12, 'qty_min': 2, 'qty_max': 5},
  {'table_code': 'monster_normal', 'source_kind': 'monster', 'pickup_code': 'pantao_pickup', 'weight': 2, 'qty_min': 1, 'qty_max': 1},
  {'table_code': 'monster_normal', 'source_kind': 'monster', 'pickup_code': 'huxin_dan', 'weight': 8, 'qty_min': 1, 'qty_max': 1},
  {'table_code': 'monster_elite', 'source_kind': 'monster', 'pickup_code': 'xianghuo', 'weight': 100, 'qty_min': 2, 'qty_max': 4},
  {'table_code': 'monster_elite', 'source_kind': 'monster', 'pickup_code': 'gongde_tongqian', 'weight': 30, 'qty_min': 4, 'qty_max': 8},
  {'table_code': 'monster_elite', 'source_kind': 'monster', 'pickup_code': 'baoxiang', 'weight': 100, 'qty_min': 1, 'qty_max': 1},
  {'table_code': 'monster_elite', 'source_kind': 'monster', 'pickup_code': 'huxin_dan', 'weight': 15, 'qty_min': 1, 'qty_max': 1},
  {'table_code': 'monster_boss', 'source_kind': 'monster', 'pickup_code': 'baoxiang', 'weight': 100, 'qty_min': 1, 'qty_max': 1},
  {'table_code': 'monster_boss', 'source_kind': 'monster', 'pickup_code': 'gongde_tongqian', 'weight': 100, 'qty_min': 10, 'qty_max': 20},
  {'table_code': 'monster_boss', 'source_kind': 'monster', 'pickup_code': 'huxin_dan', 'weight': 25, 'qty_min': 1, 'qty_max': 1},
  {'table_code': 'breakable_default', 'source_kind': 'breakable', 'pickup_code': null, 'weight': 40, 'qty_min': 0, 'qty_max': 0},
  {'table_code': 'breakable_default', 'source_kind': 'breakable', 'pickup_code': 'gongde_tongqian', 'weight': 45, 'qty_min': 1, 'qty_max': 3},
  {'table_code': 'breakable_default', 'source_kind': 'breakable', 'pickup_code': 'pantao_pickup', 'weight': 8, 'qty_min': 1, 'qty_max': 1},
  // 后期（21+ 难）掉落分档：高价值拾取物权重上调（App 端 levelNo>20 切换）
  {'table_code': 'monster_normal_late', 'source_kind': 'monster', 'pickup_code': 'xianghuo', 'weight': 100, 'qty_min': 2, 'qty_max': 4},
  {'table_code': 'monster_normal_late', 'source_kind': 'monster', 'pickup_code': 'gongde_tongqian', 'weight': 18, 'qty_min': 4, 'qty_max': 8},
  {'table_code': 'monster_normal_late', 'source_kind': 'monster', 'pickup_code': 'yaodan', 'weight': 6, 'qty_min': 1, 'qty_max': 1},
  {'table_code': 'monster_normal_late', 'source_kind': 'monster', 'pickup_code': 'lingzhu', 'weight': 3, 'qty_min': 1, 'qty_max': 1},
  {'table_code': 'monster_normal_late', 'source_kind': 'monster', 'pickup_code': 'jinding', 'weight': 2, 'qty_min': 1, 'qty_max': 1},
  {'table_code': 'monster_normal_late', 'source_kind': 'monster', 'pickup_code': 'huxin_dan', 'weight': 12, 'qty_min': 1, 'qty_max': 1},
  {'table_code': 'monster_elite_late', 'source_kind': 'monster', 'pickup_code': 'xianghuo', 'weight': 100, 'qty_min': 3, 'qty_max': 6},
  {'table_code': 'monster_elite_late', 'source_kind': 'monster', 'pickup_code': 'gongde_tongqian', 'weight': 35, 'qty_min': 8, 'qty_max': 16},
  {'table_code': 'monster_elite_late', 'source_kind': 'monster', 'pickup_code': 'baoxiang', 'weight': 100, 'qty_min': 1, 'qty_max': 1},
  {'table_code': 'monster_elite_late', 'source_kind': 'monster', 'pickup_code': 'yaodan', 'weight': 25, 'qty_min': 1, 'qty_max': 2},
  {'table_code': 'monster_elite_late', 'source_kind': 'monster', 'pickup_code': 'lingzhu', 'weight': 15, 'qty_min': 1, 'qty_max': 1},
  {'table_code': 'monster_elite_late', 'source_kind': 'monster', 'pickup_code': 'jinding', 'weight': 10, 'qty_min': 1, 'qty_max': 1},
  {'table_code': 'monster_elite_late', 'source_kind': 'monster', 'pickup_code': 'huxin_dan', 'weight': 20, 'qty_min': 1, 'qty_max': 1},
  {'table_code': 'monster_boss_late', 'source_kind': 'monster', 'pickup_code': 'baoxiang', 'weight': 100, 'qty_min': 1, 'qty_max': 1},
  {'table_code': 'monster_boss_late', 'source_kind': 'monster', 'pickup_code': 'gongde_tongqian', 'weight': 100, 'qty_min': 20, 'qty_max': 40},
  {'table_code': 'monster_boss_late', 'source_kind': 'monster', 'pickup_code': 'yaodan', 'weight': 60, 'qty_min': 2, 'qty_max': 4},
  {'table_code': 'monster_boss_late', 'source_kind': 'monster', 'pickup_code': 'lingzhu', 'weight': 40, 'qty_min': 1, 'qty_max': 2},
  {'table_code': 'monster_boss_late', 'source_kind': 'monster', 'pickup_code': 'jinding', 'weight': 30, 'qty_min': 1, 'qty_max': 2},
  {'table_code': 'monster_boss_late', 'source_kind': 'monster', 'pickup_code': 'huxin_dan', 'weight': 30, 'qty_min': 1, 'qty_max': 1},
];

/// 炼化配方种子（journey_evo_recipes；9 条镜像 SQL 种子，
/// 表顺序 seq = 宝箱同时满足多配方时的判定优先级）。
const List<Map<String, dynamic>> kJourneyEvoRecipeSeed =
    <Map<String, dynamic>>[
  {'seq': 1, 'weapon_code': 'jingubang', 'required_passive_code': 'jindou_cloud', 'required_passive_lv': 1, 'result_code': 'dasheng_form', 'result_name': '大圣形态'},
  {'seq': 2, 'weapon_code': 'jiuchi_paba', 'required_passive_code': 'pantao', 'required_passive_lv': 1, 'result_code': 'tianpeng_armor', 'result_name': '天蓬战甲'},
  {'seq': 3, 'weapon_code': 'jiangyao_bangzhang', 'required_passive_code': 'bishui_pearl', 'required_passive_lv': 1, 'result_code': 'fumo_staff', 'result_name': '伏魔宝杖'},
  {'seq': 4, 'weapon_code': 'staff_buddha_light', 'required_passive_code': 'dingfeng_pearl', 'required_passive_lv': 1, 'result_code': 'jinshen_light', 'result_name': '金身佛光'},
  {'seq': 5, 'weapon_code': 'qiankun_circle', 'required_passive_code': 'bishui_pearl', 'required_passive_lv': 1, 'result_code': 'nezha_triform', 'result_name': '三头六臂'},
  {'seq': 6, 'weapon_code': 'huojian_spear', 'required_passive_code': 'shelizi', 'required_passive_lv': 1, 'result_code': 'sheng_ying_fire', 'result_name': '圣婴真火'},
  {'seq': 7, 'weapon_code': 'zijin_gourd', 'required_passive_code': 'pantao', 'required_passive_lv': 1, 'result_code': 'zijin_hulu', 'result_name': '紫金红葫芦·装天'},
  {'seq': 8, 'weapon_code': 'sanmei_fire', 'required_passive_code': 'renshen_guo', 'required_passive_lv': 1, 'result_code': 'bagua_furnace', 'result_name': '八卦炉·九转金丹'},
  {'seq': 9, 'weapon_code': 'bajiao_fan', 'required_passive_code': 'dingfeng_pearl', 'required_passive_lv': 1, 'result_code': 'luocha_fan', 'result_name': '罗刹芭蕉扇'},
];

/// 图鉴解锁种子（journey_relic_unlocks；4 件强法宝，
/// 解锁 = 达成成就 + 功德定价，未解锁不进三选一候选池）。
const List<Map<String, dynamic>> kJourneyRelicUnlockSeed =
    <Map<String, dynamic>>[
  {'seq': 1, 'weapon_code': 'kunxian_rope', 'achievement_code': 'journey_kills_5000', 'merit_cost': 300},
  {'seq': 2, 'weapon_code': 'fanshang_thorns', 'achievement_code': 'journey_first_clear_7', 'merit_cost': 200},
  {'seq': 3, 'weapon_code': 'baoji_thunder', 'achievement_code': 'journey_kills_1000', 'merit_cost': 400},
  // zijin_gourd 直购行已退役（改 jinjiao 角色绑定特性法宝，随角色解锁）
];

/// 拾取物配置种子（journey_pickups；code/effect/value 镜像已部署种子）。
const List<Map<String, dynamic>> kJourneyPickupConfigSeed =
    <Map<String, dynamic>>[
  {'code': 'xianghuo', 'name': '香火', 'effect': 'exp', 'value': 1, 'radius': 12, 'magnet_range': 40},
  {'code': 'gongde_tongqian', 'name': '功德铜钱', 'effect': 'merit', 'value': 3, 'radius': 12, 'magnet_range': 40},
  {'code': 'pantao_pickup', 'name': '蟠桃', 'effect': 'heal', 'value': 15, 'radius': 12, 'magnet_range': 40},
  {'code': 'baoxiang', 'name': '宝箱', 'effect': 'chest', 'value': 0, 'radius': 16, 'magnet_range': 0},
  {'code': 'yaodan', 'name': '妖丹', 'effect': 'exp', 'value': 30, 'radius': 12, 'magnet_range': 40},
  {'code': 'lingzhu', 'name': '灵珠', 'effect': 'heal', 'value': 80, 'radius': 12, 'magnet_range': 40},
  {'code': 'jinding', 'name': '功德金锭', 'effect': 'merit', 'value': 30, 'radius': 13, 'magnet_range': 40},
  {'code': 'huxin_dan', 'name': '护心丹', 'effect': 'shield', 'value': 40, 'radius': 12, 'magnet_range': 40},
];

// ---- 每日游历·特色地图（journey_daily_maps 后台可配；此为离线兜底种子，
//      运营在管理后台增删地图后以远端列表为准）----

/// 游历地图兜底种子（code/名称/主题色/里程碑里数/功成时长）；
/// 主题色驱动地图渲染，里数为进关里程碑播报口径。
const List<Map<String, dynamic>> kJourneyDailyMapSeed = <Map<String, dynamic>>[
  {'code': 'huaguoshan', 'name': '花果山', 'theme_color': '#6FBF9A', 'milestone_li': 800, 'description': '猴王故里，沿途铜钱雨不断', 'sort': 1},
  {'code': 'gaolaozhuang', 'name': '高老庄', 'theme_color': '#B08968', 'milestone_li': 1200, 'description': '田园庄院，庄稼间妖气隐现', 'sort': 2},
  {'code': 'huangfengling', 'name': '黄风岭', 'theme_color': '#D4A73F', 'milestone_li': 1600, 'description': '黄沙漫岭，妖风裹挟而行', 'sort': 3},
  {'code': 'liushahe', 'name': '流沙河', 'theme_color': '#5B9BD5', 'milestone_li': 2000, 'description': '八百里流沙，鹅毛难浮', 'sort': 4},
  {'code': 'huoyanshan', 'name': '火焰山', 'theme_color': '#D4593F', 'milestone_li': 2600, 'description': '八百里火焰，寸草不生', 'sort': 5},
];

/// 试炼幻影场次兜底种子（journey_phantom_stages）：一神佛一场，tier=1..11
/// 决定每日解锁顺序；难度/自选数量/护卫重召/强度/奖励逐场递增。
/// 与 kJourneyPhantomBossCodes 同 code 键空间（journey_monsters）。
const List<Map<String, dynamic>> kJourneyPhantomStageSeed =
    <Map<String, dynamic>>[
  {'code': 'phantom_guanyin', 'name': '观音幻影', 'description': '南海潮音，净瓶甘露', 'tier': 1, 'phantom_code': 'guanyin', 'enabled': true, 'monster_pool': '', 'guard_count': 8, 'guard_elite_count': 0, 'guard_recall_count': 1, 'guard_recall_size': 6, 'guard_recall_cd_sec': 2, 'attr_boost_pct': 0.40, 'slot_pick_count': 3, 'weapon_pick_count': 2, 'difficulty': 20, 'buff_mult': 1.0, 'reward_merit': 2000, 'reward_talent': 1, 'achievement_code': '', 'duration_target_sec': 600, 'sort_order': 1},
  {'code': 'phantom_nezha', 'name': '哪吒幻影', 'description': '莲花化身，三头六臂', 'tier': 2, 'phantom_code': 'nezha', 'enabled': true, 'monster_pool': '', 'guard_count': 10, 'guard_elite_count': 1, 'guard_recall_count': 1, 'guard_recall_size': 8, 'guard_recall_cd_sec': 2, 'attr_boost_pct': 0.48, 'slot_pick_count': 3, 'weapon_pick_count': 2, 'difficulty': 25, 'buff_mult': 1.1, 'reward_merit': 2400, 'reward_talent': 1, 'achievement_code': '', 'duration_target_sec': 600, 'sort_order': 2},
  {'code': 'phantom_erlang', 'name': '二郎幻影', 'description': '天眼照妖，梅山七圣', 'tier': 3, 'phantom_code': 'erlang_shen', 'enabled': true, 'monster_pool': '', 'guard_count': 12, 'guard_elite_count': 1, 'guard_recall_count': 2, 'guard_recall_size': 8, 'guard_recall_cd_sec': 2, 'attr_boost_pct': 0.56, 'slot_pick_count': 4, 'weapon_pick_count': 2, 'difficulty': 30, 'buff_mult': 1.2, 'reward_merit': 2800, 'reward_talent': 1, 'achievement_code': '', 'duration_target_sec': 600, 'sort_order': 3},
  {'code': 'phantom_tieshan', 'name': '铁扇幻影', 'description': '芭蕉扇起，八百里熄火', 'tier': 4, 'phantom_code': 'tieshan_gongzhu', 'enabled': true, 'monster_pool': '', 'guard_count': 12, 'guard_elite_count': 1, 'guard_recall_count': 2, 'guard_recall_size': 10, 'guard_recall_cd_sec': 2, 'attr_boost_pct': 0.64, 'slot_pick_count': 4, 'weapon_pick_count': 3, 'difficulty': 35, 'buff_mult': 1.3, 'reward_merit': 3200, 'reward_talent': 1, 'achievement_code': '', 'duration_target_sec': 600, 'sort_order': 4},
  {'code': 'phantom_zhenyuanzi', 'name': '镇元幻影', 'description': '五庄观主，袖里乾坤', 'tier': 5, 'phantom_code': 'zhenyuanzi', 'enabled': true, 'monster_pool': '', 'guard_count': 14, 'guard_elite_count': 2, 'guard_recall_count': 2, 'guard_recall_size': 10, 'guard_recall_cd_sec': 2, 'attr_boost_pct': 0.72, 'slot_pick_count': 4, 'weapon_pick_count': 3, 'difficulty': 40, 'buff_mult': 1.4, 'reward_merit': 3600, 'reward_talent': 1, 'achievement_code': '', 'duration_target_sec': 600, 'sort_order': 5},
  {'code': 'phantom_pansi', 'name': '盘丝幻影', 'description': '盘丝洞主，情丝千缕', 'tier': 6, 'phantom_code': 'pansi_dawang', 'enabled': true, 'monster_pool': '', 'guard_count': 14, 'guard_elite_count': 2, 'guard_recall_count': 2, 'guard_recall_size': 12, 'guard_recall_cd_sec': 2, 'attr_boost_pct': 0.80, 'slot_pick_count': 5, 'weapon_pick_count': 3, 'difficulty': 45, 'buff_mult': 1.5, 'reward_merit': 4000, 'reward_talent': 1, 'achievement_code': '', 'duration_target_sec': 600, 'sort_order': 6},
  {'code': 'phantom_qingshi', 'name': '青狮幻影', 'description': '狮驼岭主，一口吞天', 'tier': 7, 'phantom_code': 'qing_shi_jing', 'enabled': true, 'monster_pool': '', 'guard_count': 16, 'guard_elite_count': 2, 'guard_recall_count': 3, 'guard_recall_size': 12, 'guard_recall_cd_sec': 2, 'attr_boost_pct': 0.88, 'slot_pick_count': 5, 'weapon_pick_count': 3, 'difficulty': 50, 'buff_mult': 1.6, 'reward_merit': 4400, 'reward_talent': 1, 'achievement_code': '', 'duration_target_sec': 600, 'sort_order': 7},
  {'code': 'phantom_baixiang', 'name': '白象幻影', 'description': '狮驼岭主，象鼻绞山', 'tier': 8, 'phantom_code': 'bai_xiang_jing', 'enabled': true, 'monster_pool': '', 'guard_count': 16, 'guard_elite_count': 2, 'guard_recall_count': 3, 'guard_recall_size': 12, 'guard_recall_cd_sec': 2, 'attr_boost_pct': 0.96, 'slot_pick_count': 5, 'weapon_pick_count': 4, 'difficulty': 55, 'buff_mult': 1.7, 'reward_merit': 4800, 'reward_talent': 1, 'achievement_code': '', 'duration_target_sec': 600, 'sort_order': 8},
  {'code': 'phantom_diyu', 'name': '地府幻影', 'description': '幽冥教主，生死簿上', 'tier': 9, 'phantom_code': 'diyu_guwang', 'enabled': true, 'monster_pool': '', 'guard_count': 18, 'guard_elite_count': 3, 'guard_recall_count': 3, 'guard_recall_size': 14, 'guard_recall_cd_sec': 2, 'attr_boost_pct': 1.04, 'slot_pick_count': 6, 'weapon_pick_count': 4, 'difficulty': 60, 'buff_mult': 1.8, 'reward_merit': 5200, 'reward_talent': 1, 'achievement_code': '', 'duration_target_sec': 600, 'sort_order': 9},
  {'code': 'phantom_laojun', 'name': '老君幻影', 'description': '兜率宫主，金刚琢下', 'tier': 10, 'phantom_code': 'taishang_laojun', 'enabled': true, 'monster_pool': '', 'guard_count': 18, 'guard_elite_count': 3, 'guard_recall_count': 3, 'guard_recall_size': 14, 'guard_recall_cd_sec': 2, 'attr_boost_pct': 1.12, 'slot_pick_count': 6, 'weapon_pick_count': 4, 'difficulty': 65, 'buff_mult': 1.9, 'reward_merit': 5600, 'reward_talent': 1, 'achievement_code': '', 'duration_target_sec': 600, 'sort_order': 10},
  {'code': 'phantom_rulai', 'name': '如来幻影', 'description': '灵山之主，五指山下', 'tier': 11, 'phantom_code': 'rulai', 'enabled': true, 'monster_pool': '', 'guard_count': 20, 'guard_elite_count': 3, 'guard_recall_count': 4, 'guard_recall_size': 16, 'guard_recall_cd_sec': 2, 'attr_boost_pct': 1.20, 'slot_pick_count': 6, 'weapon_pick_count': 5, 'difficulty': 70, 'buff_mult': 2.0, 'reward_merit': 6000, 'reward_talent': 2, 'achievement_code': '', 'duration_target_sec': 600, 'sort_order': 11},
];

/// 维度槽互斥组兜底种子（journey_slot_exclusive_groups）：配置表未就绪时
/// 保证互斥规则仍生效；表已加载但为空代表运营关闭全部互斥。
const List<Map<String, dynamic>> kJourneySlotExclusiveGroupSeed =
    <Map<String, dynamic>>[
  {'code': 'move_speed_amp', 'name': '移速增伤路线', 'slot_codes': 'supersonic,burden', 'sort_order': 10, 'enabled': true},
];
