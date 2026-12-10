/// 西行·角色数据模型（对应 journey_characters 表行）。
///
/// 自 journey_models.dart 拆出：光环参数与境界名号由 journey_character_aura_params
/// /journey_realm_titles 子表按角色注入，解析器独立成文件控制单文件规模；
/// 保留对内置种子 jsonb 形态的兼容。
library;

import 'dart:convert';

import 'journey_figure_types.dart';

/// 角色
class JourneyCharacterModel {
  final String code;
  final String name;
  final int baseHp;

  /// 角色基础攻击（journey_characters.base_attack，后台可配）：
  /// 叠加在武器品阶伤害之上参与 hitDamageBase，0=不加成。
  final double baseAttack;

  /// 角色初始护甲（journey_characters.armor，后台可配）：
  /// 出战注入 player.armor 初值，与光环/天赋/局内护甲槽累加。
  final double armor;
  final String auraName;
  final String auraDesc;

  /// 角色光环参数（journey_characters.aura_params jsonb，后台可配）：
  /// 键值随角色语义不同（tang regen / shaseng+jinjiao armor / bajie
  /// pickup+exp_amp / laojun crit_damage 等），引擎按角色消费；
  /// 键缺失时回落内置兜底值，空对象=全部走兜底。
  final Map<String, double> auraParams;

  /// 角色境界名称：由 journey_realm_titles 子表按 tier 聚合注入
  /// （一行一档，缺档不错位）；未注入时兼容内置种子的 realm_titles 列表。
  /// 9 档修行路径逐角色独立（档位 0~8），第 9 档为原著正果名号；
  /// 档位缺项回落引擎内置按角色表，再回落通用 9 档。
  final List<String> realmTitles;

  /// 境界名号按档位的精确映射（journey_realm_titles 子表注入源）；
  /// 非空时 realmTitleAt 优先按档位取号，避免稀疏档位错位。
  final Map<int, String> realmTitleByTier;
  final String weaponCode;
  final int unlockLevelNo;
  final int unlockMeritCost;

  /// 开放/禁用开关（journey_characters.enabled，后台管理）；
  /// 禁用角色不出现在角色组/天赋页/出战舞台。缺省 true=开放。
  final bool enabled;

  /// 出身类型（journey_characters.origin_type）：原本来历，单值固定。
  final String originType;

  /// 形态类型（journey_characters.manifest_type）：当前呈现身份；
  /// 阶段变化角色由 manifestTypeAt 按境界档位取子表值。
  final String manifestType;

  /// 原著称谓（journey_characters.figure_title），后台可改。
  final String figureTitle;

  /// 形态阶段映射（journey_manifest_stages 按 character_code 注入）：
  /// 档位→形态，缺档回落主表 manifestType。
  final Map<int, String> manifestTypeByTier;

  const JourneyCharacterModel({
    required this.code,
    required this.name,
    required this.baseHp,
    this.baseAttack = 0,
    this.armor = 0,
    required this.auraName,
    required this.auraDesc,
    this.auraParams = const <String, double>{},
    this.realmTitles = const <String>[],
    this.realmTitleByTier = const <int, String>{},
    required this.weaponCode,
    this.unlockLevelNo = 0,
    this.unlockMeritCost = 0,
    this.enabled = true,
    this.originType = 'yao',
    this.manifestType = 'yao',
    this.figureTitle = '',
    this.manifestTypeByTier = const <int, String>{},
  });

  factory JourneyCharacterModel.fromJson(Map<String, dynamic> json) {
    final code = json['code'] as String? ?? '';
    final fallback = kJourneyCharacterFigureTypeFallback[code];
    return JourneyCharacterModel(
      code: code,
      name: json['name'] as String? ?? '',
      baseHp: (json['base_hp'] as num?)?.toInt() ?? 100,
      baseAttack: (json['base_attack'] as num?)?.toDouble() ?? 0,
      armor: (json['armor'] as num?)?.toDouble() ?? 0,
      auraName: json['aura_name'] as String? ?? '',
      auraDesc: json['aura_desc'] as String? ?? '',
      auraParams: _auraParamsOf(json['aura_params']),
      realmTitles: _realmTitlesOf(json['realm_titles']),
      realmTitleByTier: _realmByTierOf(json['realm_title_by_tier']),
      weaponCode: json['weapon_code'] as String? ?? '',
      unlockLevelNo: (json['unlock_level_no'] as num?)?.toInt() ?? 0,
      unlockMeritCost: (json['unlock_merit_cost'] as num?)?.toInt() ?? 0,
      enabled: json['enabled'] as bool? ?? true,
      originType: json['origin_type'] as String? ?? fallback?.origin ?? 'yao',
      manifestType: json['manifest_type'] as String? ?? fallback?.manifest ?? 'yao',
      figureTitle: json['figure_title'] as String? ?? fallback?.title ?? '',
      manifestTypeByTier: _tierStringMapOf(json['manifest_type_by_tier']),
    );
  }

  /// 形态阶段读取：档位优先取子表映射；悟空未注入时回落内置 9 档兜底；
  /// 其余角色始终取主表 manifestType。
  String manifestTypeAt(int tier) {
    final mapped = manifestTypeByTier[tier];
    if (mapped != null && mapped.isNotEmpty) return mapped;
    if (code == 'wukong') {
      return kJourneyWukongManifestFallback[tier] ?? manifestType;
    }
    return manifestType;
  }

  /// 形态阶段映射解析：兼容字符串键（PostgREST/dynamic 透传），
  /// 键非 0~8 整数或值非法的行丢弃。
  static Map<int, String> _tierStringMapOf(Object? raw) {
    if (raw is! Map) return const <int, String>{};
    const valid = <String>{'yao', 'xian', 'fo', 'dao', 'ren', 'long', 'gui'};
    final result = <int, String>{};
    for (final entry in raw.entries) {
      final key = entry.key;
      final tier = key is int
          ? key
          : key is String
              ? int.tryParse(key)
              : null;
      final value = entry.value;
      if (tier != null && tier >= 0 && tier <= 8 &&
          value is String && valid.contains(value)) {
        result[tier] = value;
      }
    }
    return result;
  }

  /// 光环参数解析：jsonb 列远端返回 Map；兜底种子/文本入参兼容
  /// JSON 字符串；解析失败的行整体回落空对象（引擎走内置兜底）。
  static Map<String, double> _auraParamsOf(Object? raw) {
    if (raw == null) return const <String, double>{};
    Map<String, dynamic>? map;
    if (raw is Map) {
      map = raw.cast<String, dynamic>();
    } else if (raw is String && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        map = decoded is Map ? decoded.cast<String, dynamic>() : null;
      } catch (_) {
        return const <String, double>{};
      }
    }
    if (map == null) return const <String, double>{};
    return <String, double>{
      for (final e in map.entries)
        if (e.value is num) e.key: (e.value as num).toDouble(),
    };
  }

  /// 光环参数读取：键缺失回落 [fallback]（与引擎内置兜底一致）。
  double auraNum(String key, double fallback) =>
      auraParams[key] ?? fallback;

  /// 境界名号读取：[tier]（0 起）优先取子表按档位映射，未注入时取
  /// 内置/远端列表同索引；缺档回落 null（消费侧再逐级兜底）。
  String? realmTitleAt(int tier) {
    if (tier < 0 || tier > 8) return null;
    final byTier = realmTitleByTier[tier];
    if (byTier != null && byTier.isNotEmpty) return byTier;
    return tier < realmTitles.length ? realmTitles[tier] : null;
  }

  /// 子表档位映射解析：注入源为 Map<int, String>；兼容字符串键的 Map
  /// （PostgREST/dynamic 透传），键非 0~8 整数或空文案的行丢弃。
  static Map<int, String> _realmByTierOf(Object? raw) {
    if (raw == null) return const <int, String>{};
    if (raw is! Map) return const <int, String>{};
    final result = <int, String>{};
    for (final entry in raw.entries) {
      final key = entry.key;
      final tier = key is int
          ? key
          : key is String
              ? int.tryParse(key)
              : null;
      final value = entry.value;
      if (tier != null && tier >= 0 && tier <= 8 &&
          value is String && value.isNotEmpty) {
        result[tier] = value;
      }
    }
    return result;
  }

  /// 境界名号解析：jsonb 列远端返回 List；兜底种子/文本入参兼容
  /// JSON 字符串；解析失败回落空列表（引擎走内置按角色名号表）。
  static List<String> _realmTitlesOf(Object? raw) {
    if (raw == null) return const <String>[];
    List<dynamic>? list;
    if (raw is List) {
      list = raw;
    } else if (raw is String && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        list = decoded is List ? decoded : null;
      } catch (_) {
        return const <String>[];
      }
    }
    if (list == null) return const <String>[];
    return <String>[
      for (final e in list)
        if (e is String && e.isNotEmpty) e,
    ];
  }
}
