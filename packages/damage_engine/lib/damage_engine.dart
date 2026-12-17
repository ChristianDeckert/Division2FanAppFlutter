/// Weapon damage model of the DPS Calculator, ported 1:1 from the iOS app's DamageEngine Swift
/// package. Type, member and enum case names, JSON keys and raw values match the Swift code, so
/// saved builds and share links work on both platforms.
///
/// Nested Swift types are flattened: `ModifierDefinition.Kind` is `ModifierDefinitionKind`,
/// `DamageTimeline.Point` is `DamageTimelinePoint`, and so on.
library;

export 'src/damage_engine.dart' hide Evaluation;
export 'src/damage_input.dart';
export 'src/damage_report.dart';
export 'src/damage_timeline.dart' hide simulateTimeline;
export 'src/gear_slot.dart';
export 'src/json_coding.dart'
    show DecodingError, DecodingErrorKind, NonConformingFloatStrategy;
export 'src/modifier.dart';
export 'src/modifier_catalog.dart';
export 'src/weapon_catalog.dart';
export 'src/weapon_class.dart';
