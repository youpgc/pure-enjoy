part of 'journey_seed.dart';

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

/// 本源/生息枝基础功德价（第 n 层消耗 = 此值 × n；与 SQL cost_base 一致）。
const int _kJourneyCoreCostBase = 85;

/// 化形枝基础功德价（层数少、单价低）。
const int _kJourneySigCostBase = 55;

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
              'cost_base': branch == 'sig' ? _kJourneySigCostBase : _kJourneyCoreCostBase,
              'effect_desc': _kJourneyBranchDesc[element]![i],
            },
    ];

/// 三选一基础值成长卡兜底（远端 journey_upgrade_cards 优先）。
/// 名称与数值入表，展示文案由引擎按 code + 数值生成；类内均匀随机抽取，
/// enabled=false 不入池。抽卡权重只在四类之间配置。
const List<Map<String, dynamic>> kJourneyUpgradeCardSeed =
    <Map<String, dynamic>>[
  {'code': 'attack', 'name': '伏魔真力', 'value': 50, 'enabled': true, 'sort_order': 1},
  {'code': 'move_speed', 'name': '筋斗云气', 'value': 22, 'enabled': true, 'sort_order': 2},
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

/// 幻影试炼专属 Boss code 集合：不进常规妖王池，供无尽妖潮排除与图鉴标注。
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
  {'code': 'slot:execute', 'target_kind': 'slot', 'target_code': 'execute', 'condition_type': 'achievement', 'condition_value': 'journey_first_clear_20', 'merit_cost': 15000, 'remark': '处决·三打白骨精'},
  {'code': 'slot:bloodlust', 'target_kind': 'slot', 'target_code': 'bloodlust', 'condition_type': 'boss_killed', 'condition_value': 'honghaier', 'merit_cost': 15000, 'remark': '嗜血·伏诛红孩儿'},
  {'code': 'slot:heavy_strike', 'target_kind': 'slot', 'target_code': 'heavy_strike', 'condition_type': 'boss_killed', 'condition_value': 'jiuling_yuansheng', 'merit_cost': 18000, 'remark': '重击·伏诛九灵元圣'},
  {'code': 'slot:burden', 'target_kind': 'slot', 'target_code': 'burden', 'condition_type': 'boss_killed', 'condition_value': 'baixiang_jing', 'merit_cost': 15000, 'remark': '负重·伏诛白象精'},
  {'code': 'slot:desperation', 'target_kind': 'slot', 'target_code': 'desperation', 'condition_type': 'boss_killed', 'condition_value': 'niu_mowang', 'merit_cost': 12000, 'remark': '背水一战·伏诛牛魔王'},
  {'code': 'slot:reflect', 'target_kind': 'slot', 'target_code': 'reflect', 'condition_type': 'achievement', 'condition_value': 'journey_kills_5000', 'merit_cost': 12000, 'remark': '金钟罩·伏魔万夫'},
  {'code': 'slot:crit_damage', 'target_kind': 'slot', 'target_code': 'crit_damage', 'condition_type': 'achievement', 'condition_value': 'journey_merit_2000', 'merit_cost': 12000, 'remark': '暴伤·功德圆满'},
  {'code': 'slot:supersonic', 'target_kind': 'slot', 'target_code': 'supersonic', 'condition_type': 'boss_killed', 'condition_value': 'dapeng', 'merit_cost': 15000, 'remark': '超音速·伏诛大鹏金翅雕'},
  {'code': 'slot:clone', 'target_kind': 'slot', 'target_code': 'clone', 'condition_type': 'boss_killed', 'condition_value': 'liuer_mihou', 'merit_cost': 10000, 'remark': '分身·伏诛六耳猕猴'},
  {'code': 'slot:crit_rate', 'target_kind': 'slot', 'target_code': 'crit_rate', 'condition_type': 'achievement', 'condition_value': 'journey_kills_1000', 'merit_cost': 8000, 'remark': '暴击·降妖百户'},
  {'code': 'slot:qiankun', 'target_kind': 'slot', 'target_code': 'qiankun', 'condition_type': 'boss_killed', 'condition_value': 'dujiao_si', 'merit_cost': 8000, 'remark': '乾坤·伏诛独角兕'},
  {'code': 'slot:poison', 'target_kind': 'slot', 'target_code': 'poison', 'condition_type': 'boss_killed', 'condition_value': 'xiezi_jing', 'merit_cost': 8000, 'remark': '淬毒·伏诛蝎子精'},
  {'code': 'slot:ward', 'target_kind': 'slot', 'target_code': 'ward', 'condition_type': 'level_cleared', 'condition_value': '20', 'merit_cost': 8000, 'remark': '金刚·通关第20难'},
  {'code': 'slot:vitality', 'target_kind': 'slot', 'target_code': 'vitality', 'condition_type': 'total_kills', 'condition_value': '1000', 'merit_cost': 6000, 'remark': '生机·累计击杀1000'},
  {'code': 'slot:shield', 'target_kind': 'slot', 'target_code': 'shield', 'condition_type': 'merit_earned', 'condition_value': '5000', 'merit_cost': 6000, 'remark': '护体·累计功德5000'},
  {'code': 'slot:recovery', 'target_kind': 'slot', 'target_code': 'recovery', 'condition_type': 'achievement', 'condition_value': 'journey_revive_first', 'merit_cost': 6000, 'remark': '回元·还魂初试'},
  {'code': 'slot:slow', 'target_kind': 'slot', 'target_code': 'slow', 'condition_type': 'boss_killed', 'condition_value': 'huangmei_dawang', 'merit_cost': 6000, 'remark': '缚灵·伏诛黄眉大王'},
  {'code': 'slot:cloud', 'target_kind': 'slot', 'target_code': 'cloud', 'condition_type': 'none', 'merit_cost': 4000, 'remark': '腾云·纯功德直购'},
  {'code': 'slot:magnet', 'target_kind': 'slot', 'target_code': 'magnet', 'condition_type': 'none', 'merit_cost': 3000, 'remark': '磁吸·纯功德直购'},
];
