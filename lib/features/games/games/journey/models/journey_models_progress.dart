part of 'journey_models.dart';

/// 用户进度（本地聚合：功德余额/最远关/角色天赋进度/流水/解锁记录）。
class JourneyProgressModel {
  final int meritBalance;
  final int farthestLevelNo;
  final int totalKills;

  /// 全账号共享天赋点池（单 int：任意角色点亮消耗同一池，点完即所有
  /// 角色均无点可点；总量受首通/妖王掉点约束，点池本身不设上限）。
  final int talentPool;

  /// 天赋分支等级（charCode → branchCode → 0..maxLv；角色专属树改版：
  /// 每角色一棵五行树，分支编码约定 '{char}_{element}_' 前缀）。
  final Map<String, Map<String, int>> talentLevels;

  /// 功德流水（新的在前，上限 50）。
  final List<JourneyMeritRecordModel> meritRecords;

  /// 西行记录（新的在前，上限 50）。
  final List<JourneyRunRecordModel> runRecords;

  final Set<String> unlockedCharacters;
  final Set<String> unlockedWeapons;

  /// 统一解锁条目键（目标类型:目标编码）；旧图鉴解锁列保留兼容。
  final Set<String> unlockedEntries;

  /// 已解锁成就 code（本地缓存；远端真源 = user_game_achievements）。
  final Set<String> unlockedAchievements;

  /// 每日游历 gate：最近一次进图的北京日期键（yyyyMMdd）。
  /// 与进度双写远端 journey_progress.last_daily_date，清本地缓存后
  /// 由远端恢复，防止绕过「每日一次」。空=从未游历。
  final String lastDailyDate;

  /// 累计获得功德（仅正向入账求和）：远端 journey_progress.total_merit_earned
  /// 为真源，作为 merit_earned 成就判定口径，不依赖本地流水完整性。
  final int totalMeritEarned;

  /// 推荐组合累计通关局数（方案 code → 次数）：远端
  /// journey_progress.build_run_counts 为真源，作为 build_runs 附加条件口径。
  final Map<String, int> buildRunCounts;

  /// 已发放奖励的推荐组合方案 code：发奖幂等键，与成就点亮态解耦。
  /// 发奖先于成就点亮落盘；点亮失败时重入只补点亮，不重复发功德。
  final Set<String> grantedBuildPresets;

  /// 幻影试炼进度：当前周目（从 1 起）、当前周目已通过的最高层序（0..11）、
  /// 最近一次通过的北京日期键（yyyyMMdd）。跨天 gate 与顺序解锁由这三项
  /// 共同驱动，随进度双写远端 journey_progress，清缓存后可由远端恢复。
  final int phantomCycle;
  final int phantomTierCleared;
  final String phantomLastClearDate;

  const JourneyProgressModel({
    this.meritBalance = 0,
    this.farthestLevelNo = 0,
    this.totalKills = 0,
    this.talentPool = 0,
    this.talentLevels = const <String, Map<String, int>>{},
    this.meritRecords = const <JourneyMeritRecordModel>[],
    this.runRecords = const <JourneyRunRecordModel>[],
    this.unlockedCharacters = const <String>{},
    this.unlockedWeapons = const <String>{},
    this.unlockedEntries = const <String>{},
    this.unlockedAchievements = const <String>{},
    this.lastDailyDate = '',
    this.totalMeritEarned = 0,
    this.buildRunCounts = const <String, int>{},
    this.grantedBuildPresets = const <String>{},
    this.phantomCycle = 1,
    this.phantomTierCleared = 0,
    this.phantomLastClearDate = '',
  });

  bool characterUnlocked(String code) =>
      code == 'tang' || unlockedCharacters.contains(code);

  bool weaponUnlocked(String code) => unlockedWeapons.contains(code);

  /// 统一解锁条目是否已点亮（键=目标类型:目标编码）。
  bool entryUnlocked(String targetKind, String targetCode) =>
      unlockedEntries.contains('$targetKind:$targetCode');

  /// 五行轨迹已点亮层数（v4 分支树：key 即分支编码，未点亮 0）。
  int talentLevelOf(String char, String branchCode) =>
      talentLevels[char]?[branchCode] ?? 0;

  /// 某系总层数（core+growth+sig 三分支和，0..16）。
  int talentElementLv(String char, String element) {
    var total = 0;
    for (final b in kJourneyTalentBranchTypes) {
      total += talentLevelOf(char, journeyBranchCode(char, element, b));
    }
    return total;
  }

  /// 加强点是否已点亮（五系修满 80 层后消耗第 81 点）。
  bool talentEnhanceLit(String char) =>
      (talentLevels[char]?[kJourneyTalentEnhanceKey] ?? 0) > 0;

  /// 角色本树已修总层数（全系层数和）。
  int talentSpentLayers(String char) {
    var total = 0;
    (talentLevels[char] ?? const <String, int>{}).forEach((_, lv) {
      total += lv;
    });
    return total;
  }
}
