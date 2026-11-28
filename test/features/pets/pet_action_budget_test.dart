import 'package:flutter_test/flutter_test.dart';
import 'package:pure_enjoy/constants/pet.dart';
import 'package:pure_enjoy/features/pets/models/pet_models.dart';
import 'package:pure_enjoy/features/pets/utils/pet_home_budget.dart';

PetBriefModel _pet(String id, DateTime? lastInteractAt) => PetBriefModel(
      id: id,
      showNo: 'P-000001',
      name: '测试宠',
      speciesCode: 'cat_n1',
      family: 'cat',
      rarity: 'N',
      stage: 0,
      gender: null,
      level: 1,
      exp: 0,
      hunger: 100,
      mood: 100,
      intimacy: 0,
      status: PetPetStatus.rearing,
      lastInteractAt: lastInteractAt,
    );

void main() {
  group('PetActionBudget 冷却展示', () {
    test('无本地锚点时服务端时间戳超前——冷却按配置上限钳制，不出现 33 秒', () {
      // 服务端锚因写入延迟/时钟偏移比客户端 now 晚 3 秒：+30s 后剩 33 秒
      final serverAhead = DateTime.now().add(const Duration(seconds: 3));
      final budget = PetActionBudget(
        config: const {'interact_cooldown_sec': 30},
        pet: _pet('no-anchor-pet', serverAhead),
      );
      final left = budget.interactCooldown;
      expect(left, isNotNull);
      expect(left! <= const Duration(seconds: 30), isTrue,
          reason: '服务器时间戳偏差不得把展示撑爆配置上限');
      // 服务端锚超前 3 秒：穿透原值约 33 秒，钳制后应正好等于配置上限
      expect(left.inSeconds, 30);
    });

    test('本地锚点刚记录——抚摸冷却从客户端时间轴起算，不超配置', () {
      const petId = 'just-interacted-pet';
      PetActionBudget.noteActionAnchor(petId, 'interact');
      final budget = PetActionBudget(
        config: const {'interact_cooldown_sec': 30},
        // 服务端锚故意超前 10 秒：本地锚点在期内必须优先，不被撑爆
        pet: _pet(petId, DateTime.now().add(const Duration(seconds: 10))),
      );
      final left = budget.interactCooldown;
      expect(left, isNotNull);
      expect(left! <= const Duration(seconds: 30), isTrue);
      expect(left.inSeconds >= 27, isTrue);
    });

    test('未配置冷却（缺键/为 0）返回 null', () {
      final budget = PetActionBudget(
        config: const {},
        pet: _pet('cfg-missing', DateTime.now()),
      );
      expect(budget.interactCooldown, isNull);
    });
  });
}
