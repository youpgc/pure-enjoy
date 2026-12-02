/// 西行·内置兜底配置。
///
/// 用途：journey_* 配置表尚未部署或拉取失败时，
/// 基础框架以此数据渲染与自测；数值口径与配置表种子保持一致。
/// 远端数据可用即覆盖本兜底。
library;

import '../models/journey_talent_models.dart'
    show
        kJourneyTalentChars,
        kJourneyTalentElements,
        kJourneyTalentBranchTypes,
        kJourneyBranchMaxLv,
        journeyBranchCode;

export 'journey_curve_constants.dart';
export 'journey_growth_constants.dart';

part 'journey_seed_core.dart';
part 'journey_seed_monsters.dart';
part 'journey_seed_talent_cards.dart';
part 'journey_seed_battle_params.dart';
part 'journey_seed_drops.dart';
part 'journey_seed_modes.dart';
