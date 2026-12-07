part of 'journey_seed.dart';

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
  {'seq': 1, 'weapon_code': 'kunxian_rope', 'achievement_code': 'journey_kills_5000', 'merit_cost': 1200},
  {'seq': 2, 'weapon_code': 'fanshang_thorns', 'achievement_code': 'journey_first_clear_7', 'merit_cost': 1200},
  {'seq': 3, 'weapon_code': 'baoji_thunder', 'achievement_code': 'journey_kills_1000', 'merit_cost': 1800},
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
