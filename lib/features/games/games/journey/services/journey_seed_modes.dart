part of 'journey_seed.dart';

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

/// 幻影试炼场次兜底种子（journey_phantom_stages，tier=1..11）：
/// 逐场配置难度、自选、护卫、强度与奖励；tier 决定解锁顺序。
const List<Map<String, dynamic>> kJourneyPhantomStageSeed =
    <Map<String, dynamic>>[
  {'code': 'phantom_guanyin', 'name': '观音幻影', 'description': '南海潮音，净瓶甘露', 'tier': 1, 'phantom_code': 'guanyin', 'enabled': true, 'monster_pool': '', 'guard_count': 8, 'guard_elite_count': 0, 'guard_recall_count': 1, 'guard_recall_size': 6, 'guard_recall_cd_sec': 2, 'attr_boost_pct': 0.40, 'slot_pick_count': 3, 'slot_card_count': 10, 'base_card_count': 18, 'weapon_pick_count': 2, 'difficulty': 20, 'buff_mult': 1.0, 'reward_merit': 2000, 'reward_talent': 1, 'achievement_code': '', 'sort_order': 1},
  {'code': 'phantom_nezha', 'name': '哪吒幻影', 'description': '莲花化身，三头六臂', 'tier': 2, 'phantom_code': 'nezha', 'enabled': true, 'monster_pool': '', 'guard_count': 10, 'guard_elite_count': 1, 'guard_recall_count': 1, 'guard_recall_size': 8, 'guard_recall_cd_sec': 2, 'attr_boost_pct': 0.48, 'slot_pick_count': 3, 'slot_card_count': 11, 'base_card_count': 25, 'weapon_pick_count': 2, 'difficulty': 25, 'buff_mult': 1.1, 'reward_merit': 2400, 'reward_talent': 1, 'achievement_code': '', 'sort_order': 2},
  {'code': 'phantom_erlang', 'name': '二郎幻影', 'description': '天眼照妖，梅山七圣', 'tier': 3, 'phantom_code': 'erlang_shen', 'enabled': true, 'monster_pool': '', 'guard_count': 12, 'guard_elite_count': 1, 'guard_recall_count': 2, 'guard_recall_size': 8, 'guard_recall_cd_sec': 2, 'attr_boost_pct': 0.56, 'slot_pick_count': 4, 'slot_card_count': 12, 'base_card_count': 31, 'weapon_pick_count': 2, 'difficulty': 30, 'buff_mult': 1.2, 'reward_merit': 2800, 'reward_talent': 1, 'achievement_code': '', 'sort_order': 3},
  {'code': 'phantom_tieshan', 'name': '铁扇幻影', 'description': '芭蕉扇起，八百里熄火', 'tier': 4, 'phantom_code': 'tieshan_gongzhu', 'enabled': true, 'monster_pool': '', 'guard_count': 12, 'guard_elite_count': 1, 'guard_recall_count': 2, 'guard_recall_size': 10, 'guard_recall_cd_sec': 2, 'attr_boost_pct': 0.64, 'slot_pick_count': 4, 'slot_card_count': 13, 'base_card_count': 37, 'weapon_pick_count': 3, 'difficulty': 35, 'buff_mult': 1.3, 'reward_merit': 3200, 'reward_talent': 1, 'achievement_code': '', 'sort_order': 4},
  {'code': 'phantom_zhenyuanzi', 'name': '镇元幻影', 'description': '五庄观主，袖里乾坤', 'tier': 5, 'phantom_code': 'zhenyuanzi', 'enabled': true, 'monster_pool': '', 'guard_count': 14, 'guard_elite_count': 2, 'guard_recall_count': 2, 'guard_recall_size': 10, 'guard_recall_cd_sec': 2, 'attr_boost_pct': 0.72, 'slot_pick_count': 4, 'slot_card_count': 14, 'base_card_count': 43, 'weapon_pick_count': 3, 'difficulty': 40, 'buff_mult': 1.4, 'reward_merit': 3600, 'reward_talent': 1, 'achievement_code': '', 'sort_order': 5},
  {'code': 'phantom_pansi', 'name': '盘丝幻影', 'description': '盘丝洞主，情丝千缕', 'tier': 6, 'phantom_code': 'pansi_dawang', 'enabled': true, 'monster_pool': '', 'guard_count': 14, 'guard_elite_count': 2, 'guard_recall_count': 2, 'guard_recall_size': 12, 'guard_recall_cd_sec': 2, 'attr_boost_pct': 0.80, 'slot_pick_count': 5, 'slot_card_count': 15, 'base_card_count': 50, 'weapon_pick_count': 3, 'difficulty': 45, 'buff_mult': 1.5, 'reward_merit': 4000, 'reward_talent': 1, 'achievement_code': '', 'sort_order': 6},
  {'code': 'phantom_qingshi', 'name': '青狮幻影', 'description': '狮驼岭主，一口吞天', 'tier': 7, 'phantom_code': 'qing_shi_jing', 'enabled': true, 'monster_pool': '', 'guard_count': 16, 'guard_elite_count': 2, 'guard_recall_count': 3, 'guard_recall_size': 12, 'guard_recall_cd_sec': 2, 'attr_boost_pct': 0.88, 'slot_pick_count': 5, 'slot_card_count': 16, 'base_card_count': 56, 'weapon_pick_count': 3, 'difficulty': 50, 'buff_mult': 1.6, 'reward_merit': 4400, 'reward_talent': 1, 'achievement_code': '', 'sort_order': 7},
  {'code': 'phantom_baixiang', 'name': '白象幻影', 'description': '狮驼岭主，象鼻绞山', 'tier': 8, 'phantom_code': 'bai_xiang_jing', 'enabled': true, 'monster_pool': '', 'guard_count': 16, 'guard_elite_count': 2, 'guard_recall_count': 3, 'guard_recall_size': 12, 'guard_recall_cd_sec': 2, 'attr_boost_pct': 0.96, 'slot_pick_count': 5, 'slot_card_count': 17, 'base_card_count': 62, 'weapon_pick_count': 4, 'difficulty': 55, 'buff_mult': 1.7, 'reward_merit': 4800, 'reward_talent': 1, 'achievement_code': '', 'sort_order': 8},
  {'code': 'phantom_diyu', 'name': '地府幻影', 'description': '幽冥教主，生死簿上', 'tier': 9, 'phantom_code': 'diyu_guwang', 'enabled': true, 'monster_pool': '', 'guard_count': 18, 'guard_elite_count': 3, 'guard_recall_count': 3, 'guard_recall_size': 14, 'guard_recall_cd_sec': 2, 'attr_boost_pct': 1.04, 'slot_pick_count': 6, 'slot_card_count': 18, 'base_card_count': 68, 'weapon_pick_count': 4, 'difficulty': 60, 'buff_mult': 1.8, 'reward_merit': 5200, 'reward_talent': 1, 'achievement_code': '', 'sort_order': 9},
  {'code': 'phantom_laojun', 'name': '老君幻影', 'description': '兜率宫主，金刚琢下', 'tier': 10, 'phantom_code': 'taishang_laojun', 'enabled': true, 'monster_pool': '', 'guard_count': 18, 'guard_elite_count': 3, 'guard_recall_count': 3, 'guard_recall_size': 14, 'guard_recall_cd_sec': 2, 'attr_boost_pct': 1.12, 'slot_pick_count': 6, 'slot_card_count': 19, 'base_card_count': 75, 'weapon_pick_count': 4, 'difficulty': 65, 'buff_mult': 1.9, 'reward_merit': 5600, 'reward_talent': 1, 'achievement_code': '', 'sort_order': 10},
  {'code': 'phantom_rulai', 'name': '如来幻影', 'description': '灵山之主，五指山下', 'tier': 11, 'phantom_code': 'rulai', 'enabled': true, 'monster_pool': '', 'guard_count': 20, 'guard_elite_count': 3, 'guard_recall_count': 4, 'guard_recall_size': 16, 'guard_recall_cd_sec': 2, 'attr_boost_pct': 1.20, 'slot_pick_count': 6, 'slot_card_count': 20, 'base_card_count': 74, 'weapon_pick_count': 5, 'difficulty': 70, 'buff_mult': 2.0, 'reward_merit': 6000, 'reward_talent': 2, 'achievement_code': '', 'sort_order': 11},
];

/// 维度槽互斥组兜底种子（journey_slot_exclusive_groups）：配置表未就绪时
/// 保证互斥规则仍生效；表已加载但为空代表运营关闭全部互斥。
const List<Map<String, dynamic>> kJourneySlotExclusiveGroupSeed =
    <Map<String, dynamic>>[
  {'code': 'move_speed_amp', 'name': '移速增伤路线', 'slot_codes': 'supersonic,burden', 'sort_order': 10, 'enabled': true},
];
