import 'package:flutter/foundation.dart' show ValueNotifier;

/// 玩家负面态 HUD 快照：计时、叠层与汇总计数独立成组，
/// 与经验/血条等常规 HUD 数据分开维护。
class JourneyDebuffHud {
  /// 定身=金光缚身，禁疗=倒马毒桩；引擎按 0.1s 粒度去重写入，0=已解除。
  final ValueNotifier<double> rootRemain = ValueNotifier<double>(0);
  final ValueNotifier<double> healBlockRemain = ValueNotifier<double>(0);

  /// 持续伤害剩余秒数：毒雾记入中毒，灼烧/绞杀/困形记入持续伤，
  /// 角标与角色光效按来源取色。
  final ValueNotifier<double> poisonRemain = ValueNotifier<double>(0);
  final ValueNotifier<double> dotRemain = ValueNotifier<double>(0);

  /// 其余负面态剩余秒数：致盲、减速、破甲、套取增益、封印槽位、金铙困形。
  final ValueNotifier<double> blindRemain = ValueNotifier<double>(0);
  final ValueNotifier<double> chillRemain = ValueNotifier<double>(0);
  final ValueNotifier<double> armorBreakRemain = ValueNotifier<double>(0);
  final ValueNotifier<double> drainRemain = ValueNotifier<double>(0);
  final ValueNotifier<double> sealRemain = ValueNotifier<double>(0);
  final ValueNotifier<double> imprisonedRemain = ValueNotifier<double>(0);
  final ValueNotifier<double> confuseRemain = ValueNotifier<double>(0);

  /// 叠层状态当前层数：毒刺满层真伤爆发，情丝满层触发定身。
  final ValueNotifier<int> stingStacks = ValueNotifier<int>(0);
  final ValueNotifier<int> silkStacks = ValueNotifier<int>(0);

  /// 汇总变更计数：任一字段写入后递增，角标条据此重建。
  final ValueNotifier<int> statusRevision = ValueNotifier<int>(0);

  /// 终局清场：清空全部负面态，角标条随计数变化隐藏。
  void reset() {
    rootRemain.value = 0;
    healBlockRemain.value = 0;
    poisonRemain.value = 0;
    dotRemain.value = 0;
    blindRemain.value = 0;
    chillRemain.value = 0;
    armorBreakRemain.value = 0;
    drainRemain.value = 0;
    sealRemain.value = 0;
    imprisonedRemain.value = 0;
    confuseRemain.value = 0;
    stingStacks.value = 0;
    silkStacks.value = 0;
    statusRevision.value++;
  }
}
