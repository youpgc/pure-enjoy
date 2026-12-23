/// 计分与连击：纯公式，参数由关卡配置下发，不写任何奖励发放分值。
library;
import 'dart:math';

/// 单次消除得分：100 × (1 + 0.20 × min(combo, 5))。
/// 用整数等价式避免浮点误差，combo 为本次消除前已连续消掉的对数。
int matchGain(int combo) => 100 + 20 * min(max(combo, 0), 5);

/// 通关时间奖励：floor(剩余毫秒 / 1000) × 10。
int timeBonus(int remainingMs) => max(0, remainingMs) ~/ 1000 * 10;

/// 连击窗口内继续消除才累加连击；窗口外从 1 起（本次已消除一对）。
int nextCombo({
  required int combo,
  required int elapsedMs,
  required int lastMatchAt,
  required int comboWindowMs,
}) {
  if (lastMatchAt >= 0 && elapsedMs - lastMatchAt <= comboWindowMs) {
    return min(combo + 1, 100);
  }
  return 1;
}
