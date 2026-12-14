part of 'journey_config_builder.dart';

/// 配置参数数值：numeric 列经 PostgREST 可能返回 num 或数字字符串，统一兼容；
/// 非数字返回 null 由调用方丢弃该行，不静默回落兜底值。
double? _paramNum(dynamic raw) => raw is num
    ? raw.toDouble()
    : raw is String
        ? double.tryParse(raw)
        : null;

Map<String, String> _idCodeMap(List<Map<String, dynamic>> rows) =>
    <String, String>{
      for (final row in rows)
        if (row['id'] is String && row['code'] is String)
          row['id'] as String: row['code'] as String,
    };

/// 关卡行：name=难名；西行专属属性在 journey_levels；缺行按模型缺省兜底。
JourneyLevelModel _levelFromRow(
  Map<String, dynamic> row,
  Map<String, Map<String, dynamic>> levelAttrs,
) {
  final attr = levelAttrs[row['id'] as String?] ?? const <String, dynamic>{};
  return JourneyLevelModel.fromJson(<String, dynamic>{
    'id': row['id'],
    'level_no': row['level_no'],
    'title': row['name'],
    'region_code': attr['region_code'],
    'level_kind': attr['level_kind'],
    'boss_code': attr['boss_code'],
    'boss_fights': attr['boss_fights'],
    'first_clear_merit': attr['first_clear_merit'],
    'duration_target_sec': attr['duration_target_sec'],
    'difficulty': row['difficulty'],
    'phantom_stage_code': attr['phantom_stage_code'],
    'phantom_cycle': attr['phantom_cycle'],
  });
}

/// journey_levels 行按 level_id 建索引（一关一行）。
Map<String, Map<String, dynamic>> _levelAttrsOf(_RowsView view) =>
    <String, Map<String, dynamic>>{
      for (final row in view.of(JourneyConfigTable.journeyLevels))
        if (row['level_id'] is String) row['level_id'] as String: row,
    };

/// 角色 aura 参数：按 character_code 聚合为 {code→{param→值}} 注入角色行。
Map<String, Map<String, double>> _characterAuraOf(_RowsView view) {
  final result = <String, Map<String, double>>{};
  for (final row in view.of(JourneyConfigTable.characterAuraParams)) {
    final charCode = row['character_code'] as String?;
    final paramCode = row['code'] as String?;
    if (charCode == null || charCode.isEmpty || paramCode == null) continue;
    final value = _paramNum(row['value_num']);
    if (value == null) continue;
    (result[charCode] ??= <String, double>{})[paramCode] = value;
  }
  return result;
}

/// 角色境界名号：journey_realm_titles 按 character_code 聚合成 tier→名号
/// 映射（一行一档，缺档不错位），注入角色行供模型按档位精确取号。
Map<String, Map<int, String>> _characterRealmTitlesOf(_RowsView view) {
  final grouped = <String, Map<int, String>>{};
  for (final row in view.of(JourneyConfigTable.realmTitles)) {
    final charCode = row['character_code'] as String?;
    final tier = (row['tier'] as num?)?.toInt();
    final title = row['title'] as String?;
    if (charCode == null || charCode.isEmpty || tier == null ||
        title == null || title.isEmpty) {
      continue;
    }
    (grouped[charCode] ??= <int, String>{})[tier] = title;
  }
  return grouped;
}

/// 角色形态阶段：journey_manifest_stages 按 character_code 聚合成
/// tier→形态映射（一行一档，缺档回落角色主表形态）。
Map<String, Map<int, String>> _characterManifestStagesOf(_RowsView view) {
  final grouped = <String, Map<int, String>>{};
  for (final row in view.of(JourneyConfigTable.manifestStages)) {
    final charCode = row['character_code'] as String?;
    final tier = (row['tier'] as num?)?.toInt();
    final type = row['manifest_type'] as String?;
    if (charCode == null || charCode.isEmpty || tier == null ||
        type == null || type.isEmpty) {
      continue;
    }
    (grouped[charCode] ??= <int, String>{})[tier] = type;
  }
  return grouped;
}

/// 角色：过滤禁用行（列未部署默认不丢）。光环/境界名号/形态阶段由子表按
/// character_code 注入；空表回落种子，避免「无可用角色」死局。
List<JourneyCharacterModel> _charactersOf(_RowsView view) {
  const table = JourneyConfigTable.characters;
  if (!view.loaded(table)) {
    return kJourneyCharacterSeed.map(JourneyCharacterModel.fromJson).toList();
  }
  final auraByChar = _characterAuraOf(view);
  final realmByChar = _characterRealmTitlesOf(view);
  final manifestByChar = _characterManifestStagesOf(view);
  final rows = view
      .of(table)
      .map((row) {
        final code = row['code'] as String? ?? '';
        final aura = auraByChar[code];
        final realm = realmByChar[code];
        final manifest = manifestByChar[code];
        return JourneyCharacterModel.fromJson(<String, dynamic>{
          ...row,
          if (aura != null) 'aura_params': aura,
          if (realm != null) 'realm_title_by_tier': realm,
          if (manifest != null) 'manifest_type_by_tier': manifest,
        });
      })
      .where((c) => c.enabled)
      .toList();
  return rows.isEmpty
      ? kJourneyCharacterSeed.map(JourneyCharacterModel.fromJson).toList()
      : rows;
}

typedef _WeaponRelations = ({
  Map<String, List<JourneyWeaponLevelModel>> weaponLevels,
  List<JourneyEvoRecipeModel> evoRecipes,
  List<JourneyRelicUnlockModel> relicUnlocks,
  Map<String, Map<String, double>> weaponParams,
});

/// 法宝外键表：id→code 由法宝行映射，断裂行丢弃；未加载时走内置种子。
_WeaponRelations _weaponRelations(
  _RowsView view,
  Map<String, String> idToCode,
) {
  final weaponLevels = <String, List<JourneyWeaponLevelModel>>{};
  for (final row in view.of(JourneyConfigTable.weaponLevels)) {
    final code = idToCode[row['weapon_id'] as String?];
    if (code == null) continue;
    (weaponLevels[code] ??= <JourneyWeaponLevelModel>[])
        .add(JourneyWeaponLevelModel.fromJson(row));
  }

  final evoRecipes = view.models<JourneyEvoRecipeModel>(
    JourneyConfigTable.evoRecipes,
    () => kJourneyEvoRecipeSeed.map(JourneyEvoRecipeModel.fromJson).toList(),
    (row) {
      final code = idToCode[row['weapon_id'] as String?];
      final passive = idToCode[row['required_passive_id'] as String?];
      if (code == null || passive == null) return null;
      return JourneyEvoRecipeModel.fromJson(<String, dynamic>{
        'seq': row['seq'],
        'weapon_code': code,
        'required_passive_code': passive,
        'required_passive_lv': row['required_passive_lv'],
        'result_code': row['result_code'],
        'result_name': row['result_name'],
        'evo_mult': row['evo_mult'],
      });
    },
  );

  final relicUnlocks = view.models<JourneyRelicUnlockModel>(
    JourneyConfigTable.relicUnlocks,
    () =>
        kJourneyRelicUnlockSeed.map(JourneyRelicUnlockModel.fromJson).toList(),
    (row) {
      final code = idToCode[row['weapon_id'] as String?];
      if (code == null) return null;
      return JourneyRelicUnlockModel.fromJson(<String, dynamic>{
        'seq': row['seq'],
        'weapon_code': code,
        'achievement_code': row['achievement_code'],
        'merit_cost': row['merit_cost'],
      });
    },
  );

  final weaponParams = <String, Map<String, double>>{};
  for (final row in view.of(JourneyConfigTable.weaponParams)) {
    final code = idToCode[row['weapon_id'] as String?];
    final paramCode = row['code'] as String?;
    final value = _paramNum(row['value_num']);
    if (code == null || paramCode == null || value == null) continue;
    (weaponParams[code] ??= <String, double>{})[paramCode] = value;
  }

  return (
    weaponLevels: weaponLevels,
    evoRecipes: evoRecipes,
    relicUnlocks: relicUnlocks,
    weaponParams: weaponParams,
  );
}

/// 妖王能力参数：monster_id → code 由怪物行映射，断裂行丢弃。
Map<String, Map<String, double>> _monsterParams(
  _RowsView view,
  Map<String, String> idToCode,
) {
  final result = <String, Map<String, double>>{};
  for (final row in view.of(JourneyConfigTable.monsterParams)) {
    final code = idToCode[row['monster_id'] as String?];
    final paramCode = row['code'] as String?;
    final value = _paramNum(row['value_num']);
    if (code == null || paramCode == null || value == null) continue;
    (result[code] ??= <String, double>{})[paramCode] = value;
  }
  return result;
}

/// 妖王能力上限（slot 0~15，与数据库 CHECK 一致）。
const int _maxMonsterAbilities = 16;

/// 妖王能力行：monster_id→code，按 slot 升序，每妖最多前 _maxMonsterAbilities 行；
/// 返回能力行与 ability_id→(monsterCode|abilityKey) 映射供参数表用。
({
  Map<String, List<JourneyMonsterAbilityModel>> byMonster,
  Map<String, String> idToScope,
}) _monsterAbilities(
  _RowsView view,
  Map<String, String> monsterIdToCode,
) {
  final rows = view.of(JourneyConfigTable.monsterAbilities).toList()
    ..sort((a, b) {
      final slotA = (a['slot'] as num?)?.toInt() ?? 0;
      final slotB = (b['slot'] as num?)?.toInt() ?? 0;
      return slotA.compareTo(slotB);
    });
  final byMonster = <String, List<JourneyMonsterAbilityModel>>{};
  final idToScope = <String, String>{};
  for (final row in rows) {
    final code = monsterIdToCode[row['monster_id'] as String?];
    final model = JourneyMonsterAbilityModel.fromJson(row);
    if (code == null || model.abilityKey.isEmpty || model.id.isEmpty) continue;
    final list = byMonster[code] ??= <JourneyMonsterAbilityModel>[];
    if (list.length >= _maxMonsterAbilities) continue;
    list.add(model);
    idToScope[model.id] =
        JourneyConfigSnapshot.abilityParamKey(code, model.abilityKey);
  }
  return (byMonster: byMonster, idToScope: idToScope);
}

/// 能力专属参数：ability_id→scope 由能力行映射，断裂行丢弃。
Map<String, Map<String, double>> _monsterAbilityParams(
  _RowsView view,
  Map<String, String> abilityIdToScope,
) {
  final result = <String, Map<String, double>>{};
  for (final row in view.of(JourneyConfigTable.monsterAbilityParams)) {
    final scope = abilityIdToScope[row['ability_id'] as String?];
    final paramCode = row['code'] as String?;
    final value = _paramNum(row['value_num']);
    if (scope == null || paramCode == null || value == null) continue;
    (result[scope] ??= <String, double>{})[paramCode] = value;
  }
  return result;
}

/// 同关逐战编排：level_id 直接按关卡主键分组，按 fight_no 升序。
Map<String, List<JourneyLevelBossFightModel>> _levelBossFights(_RowsView view) {
  final rows = view.of(JourneyConfigTable.levelBossFights).toList()
    ..sort((a, b) {
      final noA = (a['fight_no'] as num?)?.toInt() ?? 0;
      final noB = (b['fight_no'] as num?)?.toInt() ?? 0;
      return noA.compareTo(noB);
    });
  final result = <String, List<JourneyLevelBossFightModel>>{};
  for (final row in rows) {
    final model = JourneyLevelBossFightModel.fromJson(row);
    if (model.levelId.isEmpty || model.bossCode.isEmpty) continue;
    (result[model.levelId] ??= <JourneyLevelBossFightModel>[]).add(model);
  }
  return result;
}
