import '../models/journey_models.dart';
import '../models/journey_talent_models.dart';
import '../models/journey_unlock_models.dart';
import 'journey_config_scope.dart';
import 'journey_config_snapshot.dart';
import 'journey_seed.dart';

part 'journey_config_builder_parse.dart';
/// 已加载的配置行：key 存在即表就绪，空列表=后台未配置；未加载表按域回落种子。
typedef JourneyConfigRows = Map<String, List<Map<String, dynamic>>>;

class _RowsView {
  const _RowsView(this._rows);

  final JourneyConfigRows _rows;

  bool loaded(JourneyConfigTable table) => _rows.containsKey(table.tableName);

  List<Map<String, dynamic>> of(JourneyConfigTable table) =>
      _rows[table.tableName] ?? const <Map<String, dynamic>>[];

  /// 已加载则按远端行解析，否则用内置种子模型；空表如实返回空列表。
  /// parse 返回 null 表示该行外键映射断裂，直接丢弃。
  List<T> models<T>(
    JourneyConfigTable table,
    List<T> Function() seed,
    T? Function(Map<String, dynamic> row) parse,
  ) =>
      loaded(table) ? of(table).map(parse).whereType<T>().toList() : seed();
}


/// 组装快照：未加载表按域回落种子，已加载表均参与外键映射（与加载顺序无关）。
({JourneyConfigSnapshot snapshot, bool fromSeed}) buildJourneyConfigSnapshot(
  JourneyConfigRows rows,
  String gameId,
) {
  final view = _RowsView(rows);

  // 核心就绪只认 games 与区域表；其余表缺失/空逐域兜底，不整体退回种子。
  if (gameId.isEmpty ||
      !view.loaded(JourneyConfigTable.regions) ||
      view.of(JourneyConfigTable.regions).isEmpty) {
    return (snapshot: buildJourneySeedSnapshot(), fromSeed: true);
  }

  final regions = view
      .of(JourneyConfigTable.regions)
      .map(JourneyRegionModel.fromJson)
      .toList();
  final levelAttrs = _levelAttrsOf(view);
  final levels = view.loaded(JourneyConfigTable.levels)
      ? view
          .of(JourneyConfigTable.levels)
          .where((row) => row['enabled'] != false)
          .map((row) => _levelFromRow(row, levelAttrs))
          .toList()
      : kJourneyLevelSeed.map(JourneyLevelModel.fromJson).toList();
  // 关卡表已部署但一行未开：沿用内置八十一难，保证选关页不空白。
  final resolvedLevels = levels.isEmpty
      ? kJourneyLevelSeed.map(JourneyLevelModel.fromJson).toList()
      : levels;

  final weaponRows = view.loaded(JourneyConfigTable.weapons)
      ? view.of(JourneyConfigTable.weapons)
      : kJourneyWeaponSeed;
  final weaponIdToCode = _idCodeMap(weaponRows);
  final monsterRows = view.of(JourneyConfigTable.monsters);
  final monsterIdToCode = _idCodeMap(monsterRows);
  final relations = _weaponRelations(view, weaponIdToCode);

  // 妖王能力承载：能力行按怪物 code 分组，映射其专属参数；再把能力键列表
  // 注入怪物模型。新表无行时 abilityKeys 为空，模型判定回落单值 abilityKey。
  final abilities = _monsterAbilities(view, monsterIdToCode);
  final abilityParams = _monsterAbilityParams(view, abilities.idToScope);
  final levelBossFights = _levelBossFights(view);
  final monsterModels = monsterRows.map(JourneyMonsterModel.fromJson).map((m) {
    final rows = abilities.byMonster[m.code];
    if (rows == null) return m;
    final keys = rows
        .where((a) => a.enabled)
        .map((a) => a.abilityKey)
        .toSet()
        .toList();
    return m.withAbilityKeys(keys);
  }).toList();

  final branchSeed = buildJourneyTalentBranchSeed()
      .map(JourneyTalentBranchModel.fromJson)
      .toList();
  final branches = view.models(
    JourneyConfigTable.talentBranches,
    () => branchSeed,
    JourneyTalentBranchModel.fromJson,
  );

  final globalsRows = view.of(JourneyConfigTable.globals);
  final globalsRaw =
      view.loaded(JourneyConfigTable.globals) && globalsRows.isNotEmpty
          ? globalsRows.first
          : null;

  // 通用战斗参数：按 group.param 平铺为数值/文本两张表；停用行不写入，
  // 由消费侧回落内置常量。numeric 字段兼容数字与字符串两种返回。
  final battleParamsNum = <String, double>{};
  final battleParamsText = <String, String>{};
  for (final row in view.of(JourneyConfigTable.battleParams)) {
    if (row['enabled'] == false) continue;
    final group = row['group_code'] as String?;
    final code = row['param_code'] as String?;
    if (group == null || group.isEmpty || code == null || code.isEmpty) {
      continue;
    }
    final key = JourneyConfigSnapshot.battleKey(group, code);
    final numValue = row['value_num'];
    if (numValue is num) {
      battleParamsNum[key] = numValue.toDouble();
    } else if (numValue is String) {
      final parsed = double.tryParse(numValue);
      if (parsed != null) battleParamsNum[key] = parsed;
    }
    final text = row['value_text'];
    if (text is String && text.isNotEmpty) battleParamsText[key] = text;
  }

  return (
    snapshot: JourneyConfigSnapshot(
      regions: regions,
      levels: resolvedLevels,
      characters: _charactersOf(view),
      weapons: weaponRows.map(JourneyWeaponModel.fromJson).toList(),
      talentBranches: branches.isEmpty ? branchSeed : branches,
      monsters: monsterModels,
      slotDefs: view.models(
        JourneyConfigTable.weaponSlots,
        () => kJourneySlotDefSeed.map(JourneySlotDefModel.fromJson).toList(),
        JourneySlotDefModel.fromJson,
      ),
      upgradeCards: view.models(
        JourneyConfigTable.upgradeCards,
        () => kJourneyUpgradeCardSeed
            .map(JourneyUpgradeCardModel.fromJson)
            .toList(),
        JourneyUpgradeCardModel.fromJson,
      ),
      weaponLevels: relations.weaponLevels,
      drops: view.models(
        JourneyConfigTable.drops,
        () => kJourneyDropSeed.map(JourneyDropModel.fromJson).toList(),
        JourneyDropModel.fromJson,
      ),
      evoRecipes: relations.evoRecipes,
      relicUnlocks: relations.relicUnlocks,
      unlockEntries: view.models(
        JourneyConfigTable.unlockEntries,
        () => kJourneyUnlockEntrySeed
            .map(JourneyUnlockEntryModel.fromJson)
            .toList(),
        JourneyUnlockEntryModel.fromJson,
      ),
      buildPresets: view
          .of(JourneyConfigTable.buildPresets)
          .map(JourneyBuildPresetModel.fromJson)
          .where((p) => p.enabled && p.code.isNotEmpty)
          .toList(),
      exclusiveSlotGroups: view.models(
        JourneyConfigTable.slotExclusiveGroups,
        () => kJourneySlotExclusiveGroupSeed
            .map(JourneySlotExclusiveGroupModel.fromJson)
            .toList(),
        JourneySlotExclusiveGroupModel.fromJson,
      ),
      pickupConfigs: view.models(
        JourneyConfigTable.pickups,
        () => kJourneyPickupConfigSeed
            .map(JourneyPickupConfigModel.fromJson)
            .toList(),
        JourneyPickupConfigModel.fromJson,
      ),
      dailyMaps: view.models(
        JourneyConfigTable.dailyMaps,
        () => kJourneyDailyMapSeed.map(JourneyDailyMapModel.fromJson).toList(),
        JourneyDailyMapModel.fromJson,
      ),
      phantomStages: view.models(
        JourneyConfigTable.phantomStages,
        () =>
            kJourneyPhantomStageSeed.map(JourneyPhantomStageModel.fromJson).toList(),
        JourneyPhantomStageModel.fromJson,
      ),
      endlessWaves: view
          .of(JourneyConfigTable.endlessWaves)
          .map(JourneyEndlessWaveModel.fromJson)
          .toList(),
      weaponParams: relations.weaponParams,
      monsterParams: _monsterParams(view, monsterIdToCode),
      monsterAbilities: abilities.byMonster,
      monsterAbilityParams: abilityParams,
      levelBossFights: levelBossFights,
      battleParamsNum: battleParamsNum,
      battleParamsText: battleParamsText,
      globalsRaw: globalsRaw,
      gameId: gameId,
      scoreDimIds: <String, String>{
        for (final row in view.of(JourneyConfigTable.scoreDimensions))
          if (row['id'] is String && row['code'] is String)
            row['code'] as String: row['id'] as String,
      },
      fromSeed: false,
    ),
    fromSeed: false,
  );
}

/// 远端未就绪时的内置兜底（SQL 种子的镜像），保离线可玩。
JourneyConfigSnapshot buildJourneySeedSnapshot() {
  return JourneyConfigSnapshot(
    regions: kJourneyRegionSeed.map(JourneyRegionModel.fromJson).toList(),
    levels: kJourneyLevelSeed.map(JourneyLevelModel.fromJson).toList(),
    characters:
        kJourneyCharacterSeed.map(JourneyCharacterModel.fromJson).toList(),
    weapons: kJourneyWeaponSeed.map(JourneyWeaponModel.fromJson).toList(),
    talentBranches: buildJourneyTalentBranchSeed()
        .map(JourneyTalentBranchModel.fromJson)
        .toList(),
    drops: kJourneyDropSeed.map(JourneyDropModel.fromJson).toList(),
    evoRecipes:
        kJourneyEvoRecipeSeed.map(JourneyEvoRecipeModel.fromJson).toList(),
    relicUnlocks:
        kJourneyRelicUnlockSeed.map(JourneyRelicUnlockModel.fromJson).toList(),
    unlockEntries: kJourneyUnlockEntrySeed
        .map(JourneyUnlockEntryModel.fromJson)
        .toList(),
    exclusiveSlotGroups: kJourneySlotExclusiveGroupSeed
        .map(JourneySlotExclusiveGroupModel.fromJson)
        .toList(),
    pickupConfigs: kJourneyPickupConfigSeed
        .map(JourneyPickupConfigModel.fromJson)
        .toList(),
    slotDefs: kJourneySlotDefSeed.map(JourneySlotDefModel.fromJson).toList(),
    upgradeCards:
        kJourneyUpgradeCardSeed.map(JourneyUpgradeCardModel.fromJson).toList(),
    dailyMaps: kJourneyDailyMapSeed.map(JourneyDailyMapModel.fromJson).toList(),
    phantomStages:
        kJourneyPhantomStageSeed.map(JourneyPhantomStageModel.fromJson).toList(),
    fromSeed: true,
  );
}
