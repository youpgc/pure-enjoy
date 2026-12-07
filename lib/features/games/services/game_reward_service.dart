import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../../core/utils/event_bus.dart';
import '../../../services/api_client.dart';
import '../../../services/error_reporter.dart';
import '../../../services/supabase_service.dart';
import '../../profile/services/point_service_utils.dart';
import '../models/game_achievement_model.dart';
import '../models/game_level_model.dart';
import '../models/game_model.dart';
import '../models/game_reward_rule_model.dart';
import 'game_badge_service.dart';
import 'game_cumulative_service.dart';
import 'game_mode_resolver.dart';
import 'game_reward_picker.dart';
import 'game_service.dart';

// 结算模型类（GameRewardResult / GameSettlementItem / GameSettlementResult）
// 已拆至 game_settlement_models.dart；import 供本文件使用，export 保持调用方
// 原有 import 路径（from game_reward_service.dart）不变。
import 'game_settlement_models.dart';
export 'game_settlement_models.dart';

// 【文件拆分 2026-09-22】单文件超 500 行红线，按 part + extension 分片（逻辑零变更）：
// game_reward_settlement.dart（统一结算编排 settleGame 全流程）。
part 'game_reward_settlement.dart';

/// 按后台配置动态推导 match3 关卡的「全局关序」（配置驱动，不硬编码 50/100）。
///
/// 全局关序 = 排在本模式之前的所有模式实际关数之和 + 本模式内关序(levelNo)，
/// 与后台 `game_levels` 实际数据一致，供成就「累计通关至第 N 关」与 score_range
/// 规则的 'level' 维度比对（须与 `min_level_no` / 规则阈值同一口径）。
int _match3GlobalLevelIndex(GameConfigSnapshot config, GameLevelModel level) {
  final modes = config.modesOf(level.gameId);
  int offset = 0;
  for (final m in modes) {
    if (m.id == level.modeId) {
      return offset + (level.levelNo > 0 ? level.levelNo : 0);
    }
    offset += config.levels.where((l) => l.modeId == m.id).length;
  }
  // 找不到对应模式（数据异常）：回退原始 levelNo，保证不崩溃
  return level.levelNo;
}
/// 游戏积分奖励服务
///
/// 职责：在防刷 A 方案下发放游戏奖励（每日首次通关 / 成就达成 / 成绩区间首次达成）。
///
/// **统一入口 [settleGame]**：游戏结束（通关）时调用一次，内部按顺序评估三类奖励，
/// 返回 [GameSettlementResult] 供结算页展示。
///
/// **发放顺序（原子占坑 + 发分）**：
///   1. 校验单日上限（rule_type='daily_limit'，初始 10 分）
///   2. 调 `grant_game_reward` RPC（security definer 事务）：同一奖励靠
///      (user_id, claim_key) 唯一索引原子占坑，并原子插入 point_records + 回写 users；
///      要么全成要么全回滚，granted=true 幂等返回（绝不重复发分）。
///      彻底替代旧「insert + updatePointsStats + delete 回滚」三步——旧流程的 delete
///      回滚被 RLS 拦截，会导致占坑烧掉、奖励永久无法再领。
///   3. 发分成功后 fire(EventType.pointsUpdated) 刷新积分展示
///
/// 说明：成绩由客户端判定，本方案只能提高作弊门槛、不能杜绝；
/// 量化风险靠「单日上限 + 单日仅一次首通 + 关卡计入标记」三重约束压低损失上限。
class GameRewardService {
  GameRewardService._();

  /// 单例
  static final GameRewardService instance = GameRewardService._();

  /// 通关奖励 claim_key（【方案 B 2026-09-22】编排与发放共用单一来源，避免两处
  /// 公式漂移）：可重复关卡每次通关一个新坑（随机后缀，受单日上限约束），
  /// 不可重复关卡终身一坑。
  ///
  /// [settleToken]（2026-09-23 幂等修复）：同一局结算的固定标识。可重复关卡若
  /// 每次现取随机值，结算页 L1「重试发放」重跑就会再发一遍通关奖励（重复得分）；
  /// 传入同一 token 后两次算出同一 claim_key，服务端按同键幂等返回，不再重复发分。
  String levelClearClaimKey(GameLevelModel level, {String? settleToken}) =>
      level.rewardRepeatable
          ? 'level_clear:${level.id}:${settleToken ?? const Uuid().v4()}'
          : 'level_clear_once:${level.id}';

  /// 「每日首次通关」claim_key：按北京自然日一坑。
  String dailyFirstClearClaimKey() =>
      'daily_first_clear:${beijingDateKey(DateTime.now())}';

  /// 「成绩区间首次达成」claim_key：同一游戏同一档位终身一坑。
  String scoreRangeClaimKey(String gameCode, String ruleId) =>
      'score_range:$gameCode:$ruleId';

  /// 成就（含段位徽章）claim_key：同一成就终身一坑。
  String achievementClaimKey(String code) => 'achievement:$code';

  /// 领取「每日首次通关」奖励。
  ///
  /// 仅当 [level.countForDailyClear] 为 true（后台指定计入的关卡）才发放；
  /// 跨游戏共享：同一自然日（北京时区）内只有第一次计入关卡的通关会发放。
  Future<GameRewardResult> claimDailyFirstClear({
    required String gameId,
    required String gameName,
    required GameLevelModel level,
  }) async {
    if (!level.countForDailyClear) {
      return GameRewardResult.notGranted(reason: '本局不参与每日首通奖励');
    }
    final rules = (await GameService.instance.fetchConfig()).globalRewardRules;
    final rule = rules.firstWhere(
      (r) => r.ruleType == GameRewardRuleType.dailyFirstClear && r.enabled,
      orElse: () => const GameRewardRuleModel(
        id: '',
        ruleType: GameRewardRuleType.dailyFirstClear,
        points: 3,
      ),
    );
    if (!rule.enabled) {
      return GameRewardResult.notGranted(reason: '该奖励暂未开放');
    }

    return _tryClaim(
      claimKey: dailyFirstClearClaimKey(),
      points: rule.points,
      remark: '游戏每日首通（$gameName）',
      gameId: gameId,
      ruleId: rule.id.isEmpty ? null : rule.id,
    );
  }

  /// 批量查询已领取的成就 claim_key（claim_key 体系落 game_reward_claims 表）。
  ///
  /// 用于累计型成就发放前过滤已领档位，避免每次结算对全部达标档做无效
  /// claim RPC；查询失败返回空集合（失败时退化为逐档幂等 claim，不阻塞发放）。
  Future<Set<String>> _fetchClaimedAchievementKeys(
    List<GameAchievementModel> achievements,
  ) async {
    final userId = AuthService.instance.currentUserId;
    if (userId == null || achievements.isEmpty) return <String>{};
    try {
      final res = await ApiClient.get(
        'game_reward_claims',
        filters: <String, String>{
          'user_id': 'eq.$userId',
          'claim_key':
              'in.(${achievements.map((a) => 'achievement:${a.code}').join(',')})',
        },
        select: 'claim_key',
        note: 'games:cumulative_claimed_check',
      );
      if (!res.isSuccess) return <String>{};
      return ((res.data as List<dynamic>?) ?? <dynamic>[])
          .map((r) => r is Map<String, dynamic> ? r['claim_key']?.toString() : null)
          .whereType<String>()
          .toSet();
    } catch (e, st) {
      debugPrint('[GameRewardService] 已领档位批量查询失败：$e');
      ErrorReporter.report(e, st, module: 'games', level: 'warning');
      return <String>{};
    }
  }

  /// 领取成就达成奖励。
  ///
  /// 同一成就终身只发一次（claim_key 唯一索引 + user_game_achievements 唯一索引双兜底）。
  /// 成就奖励**计入单日游戏奖励上限**（与通关/每日首通/成绩区间奖励共用全局与单游戏上限，
  /// 由 [_tryClaim] 统一校验），避免成就叠加刷分突破单日上限。
  Future<GameRewardResult> claimAchievement({
    required GameAchievementModel achievement,
  }) async {
    if (achievement.rewardPoints <= 0) {
      return GameRewardResult.notGranted(reason: '荣誉成就，达成即解锁');
    }
    final res = await _tryClaim(
      claimKey: achievementClaimKey(achievement.code),
      points: achievement.rewardPoints,
      remark: '成就达成（${achievement.name}）',
      gameId: achievement.gameId,
    );
    if (res.granted) {
      // 记录用户成就（看板展示 + 终身唯一兜底）。失败上报后台（发分已成功，
      // 记录失败会导致「积分已发但看板永不显示」的闭环缺口，2026-09-11）。
      final userId = AuthService.instance.currentUserId;
      if (userId != null) {
        final rec = await ApiClient.post(
          'user_game_achievements',
          <String, dynamic>{
            'id': const Uuid().v4(),
            'user_id': userId,
            'achievement_id': achievement.id,
            'unlocked_at': DateTime.now().toUtc().toIso8601String(),
            'created_at': DateTime.now().toUtc().toIso8601String(),
          },
          returnRepresentation: false,
          note: 'games:user_achievement',
        );
        if (!rec.isSuccess) {
          ErrorReporter.reportMessage(
            '用户成就记录写入失败（积分已发）：${rec.errorMessage}（achievement=${achievement.code}, user=$userId）',
            module: 'games',
          );
        }
      }
    }
    return res;
  }

  /// 领取「成绩区间首次达成」奖励。
  ///
  /// [rule] 为后台配置的 score_range 规则；同一游戏同一档位只发一次。
  Future<GameRewardResult> claimScoreRange({
    required GameRewardRuleModel rule,
    required String gameCode,
  }) async {
    if (!rule.enabled || rule.points <= 0) {
      return GameRewardResult.notGranted(reason: '该奖励暂未开放');
    }
    return _tryClaim(
      claimKey: scoreRangeClaimKey(gameCode, rule.id),
      points: rule.points,
      remark: rule.name ?? '成绩达标奖励',
      gameId: rule.gameId,
      ruleId: rule.id,
    );
  }

  /// 领取「每关通关奖励」。
  ///
  /// [level.rewardPoints] <= 0 视为无奖励；
  /// [level.rewardRepeatable]=true 时每次通关均可领（claim_key 带随机后缀，受单日上限约束）；
  /// =false 时终身只领一次（固定 claim_key）。
  Future<GameRewardResult> claimLevelReward({
    required GameLevelModel level,
    required String gameName,
    String? settleToken,
  }) async {
    if (level.rewardPoints <= 0) {
      return GameRewardResult.notGranted(reason: '本关无通关奖励');
    }
    final claimKey = levelClearClaimKey(level, settleToken: settleToken);
    // 关卡名种子格式自带「游戏·模式」前缀（如「2048·经典模式 L001」），
    // 直接引用即自含归因，不再拼 gameName（否则「2048·2048·…」重复展示）。
    final levelLabel = level.name.isNotEmpty
        ? level.name
        : '$gameName·第${level.levelNo}关';
    return _tryClaim(
      claimKey: claimKey,
      points: level.rewardPoints,
      remark: '通关奖励（$levelLabel）',
      gameId: level.gameId,
    );
  }

  /// 段位徽章积分发放（v2 徽章化升级：mode_tier 成就带积分）。
  ///
  /// claim_key 沿用 `achievement:{code}`，幂等；计入单日上限（先到先拦）。
  Future<GameRewardResult> claimAchievementPoints(
    GameAchievementModel achievement,
  ) {
    return _tryClaim(
      claimKey: achievementClaimKey(achievement.code),
      points: achievement.rewardPoints,
      remark: '成就达成（${achievement.name}）',
      gameId: achievement.gameId,
    );
  }

  /// 查询今日（北京自然日）已领取的游戏奖励积分。
  ///
  /// [gameId] 非空时仅统计该游戏的领取记录（用于单游戏单日上限校验）；
  /// 为 null（默认）时统计全部游戏（用于全局单日上限校验）。
  ///
  /// 返回 null = 查询失败（网络/服务端异常）。2026-09-20 修复：
  /// 此前失败返回 0，会被链内缓存一整天 → 上限预检失效；改由调用方
  /// （[_claimedPointsCached]）对 null 不缓存、下次重查。另补
  /// granted=eq.true 过滤，与 grant_game_reward 服务端统计口径完全对齐。
  Future<int?> fetchTodayClaimedPoints({String? gameId}) async {
    final userId = AuthService.instance.currentUserId;
    if (userId == null) return 0;

    final filters = <String, String>{
      'user_id': 'eq.$userId',
      'granted': 'eq.true',
      'claimed_at': 'gte.${beijingToday().toUtc().toIso8601String()}',
    };
    if (gameId != null) {
      filters['game_id'] = 'eq.$gameId';
    }
    final result = await ApiClient.get(
      'game_reward_claims',
      filters: filters,
      // 按需 select：仅求和消费 points（排除 claim_key/remark 等长文本列）
      select: 'points',
      limit: null,
      note: 'games:today_claimed',
    );
    if (!result.isSuccess) {
      debugPrint(
          '[GameRewardService] 今日已领积分查询失败：${result.errorMessage}');
      ErrorReporter.reportMessage(
        '今日已领积分查询失败：${result.errorMessage}（user=$userId, game=$gameId）',
        module: 'games',
        level: 'warning',
      );
      return null;
    }

    final rows = (result.data as List<dynamic>?) ?? <dynamic>[];
    var total = 0;
    for (final row in rows) {
      if (row is Map<String, dynamic>) {
        total += (row['points'] as num?)?.toInt() ?? 0;
      }
    }
    return total;
  }

  /// 今日已领积分链内缓存（M5）：一次结算链会触发多次 [fetchTodayClaimedPoints]
  /// （全局 + 单游戏，每次领奖各一遍），逐次 HTTP 查询既慢又浪费。
  /// 按「北京日期键」缓存，[_tryClaim] 发分成功后增量回写——游戏奖励唯一写入方
  /// 就是本服务，缓存不会失真；跨天自动失效。
  String? _claimedCacheDay;
  int? _cachedGlobalClaimed;
  final Map<String, int> _cachedGameClaimed = <String, int>{};

  /// 账号切换时清空「今日已领」链内缓存（2026-09-14 审查修复）：
  /// 缓存值按用户统计，切号不清会导致新账号读到旧账号的已领积分，
  /// 进而误判「已领取」/提前触发每日上限。
  void resetForAccountSwitch() {
    _claimedCacheDay = null;
    _cachedGlobalClaimed = null;
    _cachedGameClaimed.clear();
  }

  /// 取「今日已领」缓存值（无缓存时回源查询一次）。
  ///
  /// 查询失败（null）不缓存、按 0 放行：宁可让后续发分请求去触达
  /// 服务端强校验（2026-09-20 起 RPC 错误已映射回上限 reason 触发止付），
  /// 也不把失败值固化成全天的「已领 0」——那是上限预检失效的根因之一。
  Future<int> _claimedPointsCached({String? gameId}) async {
    final day = beijingDateKey(DateTime.now());
    if (_claimedCacheDay != day) {
      _claimedCacheDay = day;
      _cachedGlobalClaimed = null;
      _cachedGameClaimed.clear();
    }
    if (gameId == null) {
      final v = _cachedGlobalClaimed ?? await fetchTodayClaimedPoints();
      if (v != null) _cachedGlobalClaimed = v;
      return v ?? 0;
    }
    if (!_cachedGameClaimed.containsKey(gameId)) {
      final v = await fetchTodayClaimedPoints(gameId: gameId);
      if (v != null) _cachedGameClaimed[gameId] = v;
      return v ?? 0;
    }
    return _cachedGameClaimed[gameId]!;
  }

  /// 发分成功后把本次积分累加进缓存，保持后续校验实时性。
  void _bumpClaimedCache(int points, String? gameId) {
    _cachedGlobalClaimed = (_cachedGlobalClaimed ?? 0) + points;
    if (gameId != null) {
      _cachedGameClaimed[gameId] = (_cachedGameClaimed[gameId] ?? 0) + points;
    }
  }

  /// 通用领取流程：上限校验 → 调 grant_game_reward RPC（原子占坑 + 发分，幂等）→ 刷新积分。
  ///
  /// [bypassDailyLimit] 为 true 时跳过单日上限校验（成就奖励独立于单日上限）。
  Future<GameRewardResult> _tryClaim({
    required String claimKey,
    required int points,
    required String remark,
    String? gameId,
    String? ruleId,
    bool bypassDailyLimit = false,
  }) async {
    final userId = AuthService.instance.currentUserId;
    if (userId == null) return GameRewardResult.notGranted(reason: '未登录');
    if (points <= 0) return GameRewardResult.notGranted(reason: '积分为 0');

    // 1) 单日上限校验（超限时直接返回、不占坑——坑未烧掉，明日刷新后
    //    重新通关同一奖励仍可领取，实现「超限次日可重获」）
    if (!bypassDailyLimit) {
      final config = await GameService.instance.fetchConfig();

      // 1a) 全局单日上限（跨游戏合计，默认 200 分）
      final limit = config.dailyLimit;
      final claimed = await _claimedPointsCached();
      if (claimed + points > limit) {
        return GameRewardResult.notGranted(
          reason: '今日游戏奖励已达上限（$limit 分）',
        );
      }

      // 1b) 单游戏单日上限（如 sheep/g2048/match3 各 50 分，见参考文档 §7/§13 D8）。
      //     与全局上限取「先到先拦」——两者独立约束，任一超限即止。
      if (gameId != null) {
        final gameLimit = config.dailyLimitPerGame(gameId);
        final gameClaimed = await _claimedPointsCached(gameId: gameId);
        if (gameClaimed + points > gameLimit) {
          return GameRewardResult.notGranted(
            reason: '本游戏今日奖励已达上限（$gameLimit 分）',
          );
        }
      }
    }

    // 2) 原子占坑 + 发分：统一走 grant_game_reward RPC（security definer 事务）。
    //    要么占坑 + 发分 + 置 granted=true 全成，要么全回滚；granted 已存在则幂等
    //    返回 already=true，不再发分、也无需 delete 回滚（彻底解决旧流程「回滚被 RLS
    //    拦截 → 占坑烧掉、奖励永久无法再领」的漏洞）。
    final rpc = await ApiClient.rpc(
      'grant_game_reward',
      params: <String, dynamic>{
        'p_user_id': userId,
        'p_claim_key': claimKey,
        'p_points': points,
        'p_game_id': gameId,
        'p_rule_id': ruleId,
        'p_type': 'game_earn',
        'p_remark': remark,
      },
      note: 'games:grant_reward',
    );

    if (!rpc.isSuccess) {
      debugPrint('[GameRewardService] 发奖 RPC 失败：$claimKey ${rpc.error}');
      // 错误上报（2026-09-11）：发分失败直接影响用户权益，须后台可见
      ErrorReporter.reportMessage(
        '游戏奖励发放失败：${rpc.error}（claim=$claimKey, points=$points, user=$userId, game=$gameId）',
        module: 'games',
      );
      // 服务端强校验拦截（2026-09-20 闭环修复）：预检缓存失真（查询失败/
      // 换设备等）时客户端会放行，拦截落在服务端 grant_game_reward 的
      // 'daily limit reached'——此前一律返回「发放失败，请重试」，上限
      // 拦截对用户完全不可见、也不触发本局止付。现按原因分类，上限
      // 拦截返回含「上限」的 reason，与客户端预检同路（capHit + banner）。
      // 2026-09-23 方案 D：服务端把两种额度拆成两个错误串，先判更具体的
      // 单游戏版（'game daily limit reached'），否则会报成「全部游戏到顶」。
      final errText = (rpc.error ?? '').toString();
      if (errText.contains('game daily limit')) {
        return GameRewardResult.notGranted(reason: '本游戏今日奖励已达上限');
      }
      if (errText.contains('daily limit')) {
        return GameRewardResult.notGranted(reason: '今日游戏奖励已达上限');
      }
      return GameRewardResult.notGranted(reason: '发放失败，请重试');
    }

    // PostgREST 对 returns jsonb 标量直接返回对象；个别版本会包成单元素数组，兼容两种。
    // 修复前 handleApiResponse 对非数组响应抛 cast 异常，导致 RPC 实际成功却被判失败；
    // 现单对象走 rpc.raw，数组首项走 rpc.data。
    Map<String, dynamic>? dataMap;
    final raw = rpc.raw;
    if (raw is Map<String, dynamic>) {
      dataMap = raw;
    } else {
      final data = rpc.data;
      if (data != null && data.isNotEmpty) {
        dataMap = data.first;
      }
    }

    if (dataMap != null && dataMap['already'] == true) {
      // 该奖励此前已发放（唯一索引命中 / 并发第二请求），按已领取处理，不重复计入
      return GameRewardResult.notGranted(reason: '该奖励已领取');
    }

    // 3) 发分成功，刷新积分展示；已领缓存增量回写，保持同链后续校验实时
    _bumpClaimedCache(points, gameId);
    EventBus.instance.fire(EventType.pointsUpdated);
    return GameRewardResult.granted(points: points);
  }
}
