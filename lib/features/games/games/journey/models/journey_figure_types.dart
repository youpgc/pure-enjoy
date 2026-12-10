/// 西行·人物类型兜底（远端 journey_monsters / journey_characters 未部署列时按
/// code 取内置值），与配置表种子口径一致。出身=原本来历，形态=当前呈现身份，
/// 称谓=原著称谓。出身仙/佛/道/龙而形态妖者，为下凡为妖；本身在位者形态=出身。
const Map<String, ({String origin, String manifest, String title})>
    kJourneyFigureTypeFallback =
    <String, ({String origin, String manifest, String title})>{
  // ---- 敌方 66 ----
  'yin_jiangjun': (origin: 'yao', manifest: 'yao', title: '寅将军'),
  'yao_pig': (origin: 'yao', manifest: 'yao', title: '野猪精'),
  'lang_yao': (origin: 'yao', manifest: 'yao', title: '狼妖'),
  'hou_yao': (origin: 'yao', manifest: 'yao', title: '猴妖'),
  'xiong_yao': (origin: 'yao', manifest: 'yao', title: '黑熊妖卒'),
  'heixiong_jing': (origin: 'yao', manifest: 'yao', title: '黑风山·黑熊精'),
  'zhu_yao': (origin: 'yao', manifest: 'yao', title: '猪妖'),
  'shan_chao': (origin: 'yao', manifest: 'yao', title: '山魈'),
  'diao_yao': (origin: 'yao', manifest: 'yao', title: '雕妖'),
  'huangfeng_jing': (origin: 'yao', manifest: 'yao', title: '黄风怪'),
  'shui_yao': (origin: 'yao', manifest: 'yao', title: '水妖'),
  'sha_yao': (origin: 'yao', manifest: 'yao', title: '沙妖'),
  'he_guai': (origin: 'yao', manifest: 'yao', title: '河怪'),
  'gutou_bing': (origin: 'yao', manifest: 'yao', title: '骷髅兵'),
  'baigu_yaozu': (origin: 'yao', manifest: 'yao', title: '白骨妖卒'),
  'yemao_jing': (origin: 'yao', manifest: 'yao', title: '野猫精'),
  'baigu_jing': (origin: 'yao', manifest: 'yao', title: '白骨夫人'),
  'huangpao_guai': (origin: 'xian', manifest: 'yao', title: '奎木狼·黄袍怪'),
  'jinjiao_dawang': (origin: 'dao', manifest: 'yao', title: '太上老君看金炉童子·金角大王'),
  'shili_guai': (origin: 'fo', manifest: 'yao', title: '文殊坐骑·狮猁怪'),
  'honghaier': (origin: 'yao', manifest: 'yao', title: '圣婴大王·红孩儿'),
  'tuolong': (origin: 'long', manifest: 'yao', title: '西海龙王外甥·鼍龙'),
  'huli_daxian': (origin: 'yao', manifest: 'yao', title: '车迟国·虎力大仙'),
  'linggan_dawang': (origin: 'fo', manifest: 'yao', title: '观音莲花池金鱼·灵感大王'),
  'dujiao_si': (origin: 'dao', manifest: 'yao', title: '太上老君坐骑·独角兕大王'),
  'xiezi_jing': (origin: 'yao', manifest: 'yao', title: '毒敌山·蝎子精'),
  'liuer_mihou': (origin: 'yao', manifest: 'yao', title: '六耳猕猴'),
  'niu_mowang': (origin: 'yao', manifest: 'yao', title: '平天大圣·牛魔王'),
  'jiutou_chong': (origin: 'yao', manifest: 'yao', title: '碧波潭·九头虫'),
  'shibagong': (origin: 'yao', manifest: 'yao', title: '荆棘岭·劲节十八公'),
  'huangmei_dawang': (origin: 'fo', manifest: 'yao', title: '弥勒司磬黄眉童子·黄眉大王'),
  'honglin_mang': (origin: 'yao', manifest: 'yao', title: '红鳞大蟒'),
  'sai_taishui': (origin: 'fo', manifest: 'yao', title: '观音坐骑金毛犼·赛太岁'),
  'baiyan_mojun': (origin: 'yao', manifest: 'yao', title: '百眼魔君'),
  'dapeng': (origin: 'fo', manifest: 'yao', title: '如来舅父·大鹏金翅雕'),
  'bailu_jing': (origin: 'xian', manifest: 'yao', title: '南极寿星坐骑·白鹿精'),
  'laoshu_jing': (origin: 'xian', manifest: 'yao', title: '托塔天王义女·金鼻白毛老鼠精'),
  'nanshan_dawang': (origin: 'yao', manifest: 'yao', title: '南山大王'),
  'jiuling_yuansheng': (origin: 'dao', manifest: 'yao', title: '太乙救苦天尊坐骑·九灵元圣'),
  'pihan_dawang': (origin: 'yao', manifest: 'yao', title: '犀牛精·辟寒大王'),
  'yutu_jing': (origin: 'xian', manifest: 'yao', title: '嫦娥玉兔·玉兔精'),
  'yinjiao_dawang': (origin: 'dao', manifest: 'yao', title: '太上老君看银炉童子·银角大王'),
  'hu_xianfeng': (origin: 'yao', manifest: 'yao', title: '虎先锋'),
  'luli_daxian': (origin: 'yao', manifest: 'yao', title: '车迟国·鹿力大仙'),
  'yangli_daxian': (origin: 'yao', manifest: 'yao', title: '车迟国·羊力大仙'),
  'youlai_qu': (origin: 'yao', manifest: 'yao', title: '狮驼岭·有来有去'),
  'yumian_gongzhu': (origin: 'yao', manifest: 'yao', title: '玉面公主'),
  'benboer_ba': (origin: 'yao', manifest: 'yao', title: '万圣龙王部下·奔波儿灞'),
  'zhizhu_jing': (origin: 'yao', manifest: 'yao', title: '盘丝洞·蜘蛛精'),
  'qingshi_jing': (origin: 'fo', manifest: 'yao', title: '文殊坐骑·青狮精'),
  'baixiang_jing': (origin: 'fo', manifest: 'yao', title: '普贤坐骑·白象精'),
  'huangshi_jing': (origin: 'yao', manifest: 'yao', title: '黄狮精'),
  'bishu_dawang': (origin: 'yao', manifest: 'yao', title: '犀牛精·辟暑大王'),
  'bichen_dawang': (origin: 'yao', manifest: 'yao', title: '犀牛精·辟尘大王'),
  'xiao_zuanfeng': (origin: 'yao', manifest: 'yao', title: '狮驼岭·小钻风'),
  'guanyin': (origin: 'fo', manifest: 'fo', title: '南海观世音菩萨'),
  'nezha': (origin: 'xian', manifest: 'xian', title: '三坛海会大神·哪吒'),
  'erlang_shen': (origin: 'xian', manifest: 'xian', title: '显圣真君·二郎神'),
  'tieshan_gongzhu': (origin: 'yao', manifest: 'yao', title: '罗刹女·铁扇公主'),
  'zhenyuanzi': (origin: 'dao', manifest: 'dao', title: '地仙之祖·镇元子'),
  'pansi_dawang': (origin: 'yao', manifest: 'yao', title: '盘丝大王'),
  'qing_shi_jing': (origin: 'fo', manifest: 'yao', title: '文殊坐骑·青狮精（幻影）'),
  'bai_xiang_jing': (origin: 'fo', manifest: 'yao', title: '普贤坐骑·白象精（幻影）'),
  'diyu_guwang': (origin: 'gui', manifest: 'gui', title: '幽冥地府·鬼王'),
  'taishang_laojun': (origin: 'dao', manifest: 'dao', title: '道祖·太上老君'),
  'rulai': (origin: 'fo', manifest: 'fo', title: '西天佛祖·如来'),
};

/// 出战角色类型兜底（独立于敌方表：honghaier / nezha 与敌方同名但口径不同）。
const Map<String, ({String origin, String manifest, String title})>
    kJourneyCharacterFigureTypeFallback =
    <String, ({String origin, String manifest, String title})>{
  'tang': (origin: 'fo', manifest: 'ren', title: '圣僧·唐三藏'),
  'wukong': (origin: 'yao', manifest: 'yao', title: '齐天大圣·悟空'),
  'bajie': (origin: 'xian', manifest: 'yao', title: '天蓬元帅·悟能'),
  'shaseng': (origin: 'xian', manifest: 'yao', title: '卷帘大将·悟净'),
  'jinjiao': (origin: 'dao', manifest: 'yao', title: '太上老君看金炉童子·金角大王'),
  'honghaier': (origin: 'yao', manifest: 'yao', title: '圣婴大王·红孩儿'),
  'nezha': (origin: 'xian', manifest: 'xian', title: '三坛海会大神·哪吒'),
  'laojun': (origin: 'dao', manifest: 'dao', title: '道祖·太上老君'),
  'tieshan': (origin: 'yao', manifest: 'yao', title: '罗刹女·铁扇公主'),
};

/// 悟空形态阶段兜底（journey_manifest_stages 未部署时）：仅终档为佛，
/// 其余档位全妖（齐天大圣档位仍为妖）。
const Map<int, String> kJourneyWukongManifestFallback = <int, String>{
  0: 'yao',
  1: 'yao',
  2: 'yao',
  3: 'yao',
  4: 'yao',
  5: 'yao',
  6: 'yao',
  7: 'yao',
  8: 'fo',
};

/// 七类人物类型的中文展示文案。
const Map<String, String> kJourneyFigureTypeLabels = <String, String>{
  'yao': '妖',
  'xian': '仙',
  'fo': '佛',
  'dao': '道',
  'ren': '人',
  'long': '龙',
  'gui': '鬼',
};

/// 类型中文标签：未知编码回落「妖」，保证 UI 不出现裸英文键。
String journeyFigureTypeLabel(String code) =>
    kJourneyFigureTypeLabels[code] ?? '妖';
