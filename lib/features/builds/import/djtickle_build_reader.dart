import 'package:collection/collection.dart';
import 'package:damage_engine/damage_engine.dart';

import '../model/build.dart';
import 'build_import.dart';
import 'djtickle_import.dart';
import 'djtickle_link.dart';

/// Maps one djtickle build object onto a `Build`. Each field is read once; what is left over at
/// the end is unknown and noted. Use one reader per build object.
final class DjtickleBuildReader {
  DjtickleBuildReader({
    required Map<String, JsonValue> fields,
    required this.catalog,
    required this.weapons,
    required this.locale,
  }) : _fields = {...fields};

  static const _weaponClasses = {
    'ar': WeaponClass.assaultRifle,
    'smg': WeaponClass.submachineGun,
    'lmg': WeaponClass.lightMachineGun,
    'rifle': WeaponClass.rifle,
    'mmr': WeaponClass.marksmanRifle,
    'shotgun': WeaponClass.shotgun,
    'pistol': WeaponClass.pistol,
  };

  static const _stats = [
    (field: DjtickleField.weaponDamage, input: InputField.weaponDamage),
    (field: DjtickleField.rpm, input: InputField.rpm),
    (field: DjtickleField.magazineSize, input: InputField.magazineSize),
    (field: DjtickleField.reloadTime, input: InputField.reloadSeconds),
    (field: DjtickleField.critChance, input: InputField.critChance),
    (field: DjtickleField.critDamage, input: InputField.critDamage),
    (field: DjtickleField.headshotDamage, input: InputField.headshotDamage),
    (field: DjtickleField.damageToArmor, input: InputField.damageToArmor),
    (field: DjtickleField.damageToHealth, input: InputField.damageToHealth),
  ];

  /// djtickle's extra fields that join the same additive pool as the stat page value they are
  /// added to, so the sum computes the same as djtickle's separate fields.
  static const _extras = [
    (field: DjtickleField.extraCritChance, input: InputField.critChance),
    (field: DjtickleField.extraCritDamage, input: InputField.critDamage),
    (field: DjtickleField.extraHeadshotDamage, input: InputField.headshotDamage),
    (field: DjtickleField.extraDamageToArmor, input: InputField.damageToArmor),
    (field: DjtickleField.extraTotalWeaponDamage, input: InputField.totalWeaponDamage),
    (field: DjtickleField.extraOutOfCover, input: InputField.damageToTargetOutOfCover),
  ];

  /// Fields without an input or modifier here.
  static const _unsupported = [
    DjtickleField.outOfCoverOption,
    DjtickleField.extraRateOfFire,
    DjtickleField.extraMagazineSize,
    DjtickleField.extraReloadSpeed,
    DjtickleField.otherDamage,
  ];

  final ModifierCatalog catalog;
  final WeaponCatalog weapons;

  /// Formats numbers listed as not imported.
  final String locale;

  final Map<String, JsonValue> _fields;
  final List<ImportNote> _notes = [];

  List<ImportNote> get notes => List.unmodifiable(_notes);

  Build build({required DjtickleScenario scenario}) {
    final name = Build.normalizedName(_text(DjtickleField.buildName));
    final weaponClass = _readWeaponClass();
    final gun = _readGun(weaponClass);
    var input = _readStats(weaponClass, gun);
    input = _readScenario(input, scenario);
    final options = ModelOptions(overdrive: _readOverdrive());
    final selections = _readModifiers(gun);
    _noteRemainingFields();

    final imported = Build(name: name, input: input, selections: selections, options: options);
    final (:build, :cleanup) = imported.cleaned(catalog: catalog, weapons: weapons);
    _notes.addAll(cleanup.notes);
    return build;
  }

  // Reading fields

  bool _isPresent(DjtickleField field) => !(_fields[field.rawValue]?.isBlank ?? true);

  /// Removes `field` and returns its value; a blank value counts as absent.
  JsonValue? _take(DjtickleField field) {
    final value = _fields.remove(field.rawValue);
    return value == null || value.isBlank ? null : value;
  }

  void _noteNotImported(DjtickleField field, String value) {
    _notes.add(NotImportedNote(DjtickleImportField(field), value: value));
  }

  double? _number(DjtickleField field) {
    final value = _take(field);
    if (value == null) return null;
    final number = value.number;
    if (number == null) _noteNotImported(field, value.displayText(locale));
    return number;
  }

  bool _flag(DjtickleField field) {
    final value = _take(field);
    if (value == null) return false;
    final flag = value.flag;
    if (flag == null) {
      _noteNotImported(field, value.displayText(locale));
      return false;
    }
    return flag;
  }

  String? _text(DjtickleField field) {
    final value = _take(field);
    if (value == null) return null;
    if (value is! JsonStringValue) {
      _noteNotImported(field, value.displayText(locale));
      return null;
    }
    return value.text.trim();
  }

  // Weapon and stats

  WeaponClass _readWeaponClass() {
    final code = _text(DjtickleField.weaponClass);
    final weaponClass = code == null ? null : _weaponClasses[code.toLowerCase()];
    if (weaponClass != null) return weaponClass;
    if (code != null) _noteNotImported(DjtickleField.weaponClass, code);
    _notes.add(const MissingWeaponClassNote());
    return WeaponClass.assaultRifle;
  }

  /// djtickle keeps separate picks for exotic, named and regular guns. The first one set in
  /// that order is the gun; any other is noted.
  Weapon? _readGun(WeaponClass weaponClass) {
    final picks = [
      for (final field in [DjtickleField.exoticGun, DjtickleField.namedGun, DjtickleField.standardGun])
        if (_text(field) case final name?) (field: field, name: name),
    ];
    if (picks.isEmpty) return null;
    final pick = picks.first;
    for (final unused in picks.skip(1)) {
      _noteNotImported(unused.field, unused.name);
    }
    final key = NameKey(pick.name);
    final gun = weapons.weaponsOf(weaponClass).firstWhereOrNull((weapon) => NameKey(weapon.name) == key);
    if (gun == null) _noteNotImported(pick.field, pick.name);
    return gun;
  }

  DamageInput _readStats(WeaponClass weaponClass, Weapon? gun) {
    final profile = weaponClass.profile;
    var input = DamageInput(
      weaponClass: weaponClass,
      weaponName: gun?.name,
      weaponDamage: 0,
      rpm: gun?.rpm ?? profile.rpm,
      magazineSize: gun?.magazineSize ?? profile.magazineSize,
      reloadSeconds: gun?.reloadSeconds ?? profile.reloadSeconds,
    );
    for (final stat in _stats) {
      final wasPresent = _isPresent(stat.field);
      final value = _number(stat.field);
      if (value != null) {
        input = input.copyWithField(stat.input, value);
      } else if (!wasPresent) {
        _notes.add(MissingStatNote(stat.input, value: input[stat.input]));
      }
    }
    for (final extra in _extras) {
      final value = _number(extra.field);
      if (value != null) input = input.copyWithField(extra.input, input[extra.input] + value);
    }
    final gunHasOutOfCover = _flag(DjtickleField.gunOutOfCover);
    final gunOutOfCover = _number(DjtickleField.gunOutOfCoverValue);
    if (gunHasOutOfCover) {
      if (gunOutOfCover != null) {
        input = input.copyWith(damageToTargetOutOfCover: input.damageToTargetOutOfCover + gunOutOfCover);
      } else {
        _noteNotImported(DjtickleField.gunOutOfCover, 'true');
      }
    }
    return input;
  }

  DamageInput _readScenario(DamageInput input, DjtickleScenario page) {
    var updated = input;
    final ownRate = _take(DjtickleField.headshotRate);
    final rate = DjtickleImport.percent(ownRate, DjtickleField.headshotRate, _notes, locale) ?? page.headshotRate;
    if (rate != null) {
      updated = updated.copyWith(headshotRate: rate);
    } else {
      _notes.add(MissingStatNote(InputField.headshotRate, value: updated.headshotRate));
    }
    final ownAccuracy = _take(DjtickleField.accuracy);
    final accuracy = DjtickleImport.percent(ownAccuracy, DjtickleField.accuracy, _notes, locale) ?? page.accuracy;
    if (accuracy != null) {
      updated = updated.copyWith(accuracy: accuracy);
    } else {
      _notes.add(MissingStatNote(InputField.accuracy, value: updated.accuracy));
    }
    return updated;
  }

  OverdriveEvent _readOverdrive() {
    final name = _text(DjtickleField.overdrive);
    if (name == null) return OverdriveEvent.none;
    final event = OverdriveEvent.values.firstWhereOrNull((event) => event.rawValue == name.toLowerCase());
    if (event != null) return event;
    _noteNotImported(DjtickleField.overdrive, name);
    return OverdriveEvent.none;
  }

  void _noteRemainingFields() {
    for (final field in _unsupported) {
      final value = _take(field);
      if (value != null && !value.isOff) _noteNotImported(field, value.displayText(locale));
    }
    final targetOutOfCover = _take(DjtickleField.targetOutOfCover);
    if (targetOutOfCover != null) {
      final isOutOfCover = targetOutOfCover.flag;
      if (isOutOfCover != null) {
        _notes.add(TargetOutOfCoverNote(isOutOfCover));
      } else {
        _noteNotImported(DjtickleField.targetOutOfCover, targetOutOfCover.displayText(locale));
      }
    }
    for (final key in _fields.keys.toList()..sort()) {
      final value = _fields[key]!;
      if (!value.isBlank) _notes.add(NotImportedNote(UnknownKeyImportField(key), value: value.displayText(locale)));
    }
    _fields.clear();
  }

  // Modifiers

  static const _coyoteRanges = {
    '0-15': 'coyotes-mask-close',
    'close': 'coyotes-mask-close',
    'near': 'coyotes-mask-close',
    '15-25': 'coyotes-mask-mid',
    'mid': 'coyotes-mask-mid',
    'medium': 'coyotes-mask-mid',
    '25+': 'coyotes-mask-far',
    '25': 'coyotes-mask-far',
    'far': 'coyotes-mask-far',
    'long': 'coyotes-mask-far',
  };

  static const _mementoIDs = ['memento-trophies', 'memento-short-term'];

  /// In the order that keeps a modifier when a later one wants the same gear slot: the exotic
  /// gun's talent before a weapon talent, a gear set's chest or backpack before the talent there.
  List<ModifierSelection> _readModifiers(Weapon? gun) {
    final selections = <ModifierSelection>[];
    if (gun != null && gun.rarity == WeaponRarity.exotic) {
      final talent = _modifier(gun.name, ModifierDefinitionKind.exoticWeapon);
      if (talent != null) {
        selections.add(_selection(talent));
      } else {
        _notes.add(ExoticTalentUnavailableNote(gunName: gun.name));
      }
    }
    selections
      ..addAll(_talent(DjtickleField.weaponTalent, DjtickleField.weaponTalentPerfect, ModifierDefinitionKind.weaponTalent))
      ..addAll(_talent(
        DjtickleField.secondWeaponTalent,
        DjtickleField.secondWeaponTalentPerfect,
        ModifierDefinitionKind.weaponTalent,
      ))
      ..addAll(_gearSet())
      ..addAll(_exoticGear())
      ..addAll(_talent(DjtickleField.chestTalent, DjtickleField.chestTalentPerfect, ModifierDefinitionKind.gearTalent))
      ..addAll(
        _talent(DjtickleField.backpackTalent, DjtickleField.backpackTalentPerfect, ModifierDefinitionKind.gearTalent),
      )
      ..addAll(_augment(DjtickleField.echo, 'echo'))
      ..addAll(_augment(DjtickleField.paradox, 'paradox'));
    return List.unmodifiable(selections);
  }

  ModifierDefinition? _modifier(String name, ModifierDefinitionKind kind) {
    final key = NameKey(name);
    return catalog.modifiers.firstWhereOrNull((modifier) => modifier.kind == kind && NameKey(modifier.name) == key);
  }

  static ModifierSelection _selection(ModifierDefinition definition, [ModifierVariant? variant]) {
    final chosen = variant ?? definition.defaultVariant;
    return ModifierSelection(
      modifierID: definition.id,
      variantID: chosen.id,
      stacks: definition.initialStacks(chosen),
    );
  }

  List<ModifierSelection> _talent(DjtickleField field, DjtickleField perfectField, ModifierDefinitionKind kind) {
    var wantsPerfect = _flag(perfectField);
    var name = _text(field);
    if (name == null) return const [];
    const perfectPrefix = 'perfect ';
    if (name.toLowerCase().startsWith(perfectPrefix)) {
      name = name.substring(perfectPrefix.length);
      wantsPerfect = true;
    }
    final definition = _modifier(name, kind);
    if (definition == null) {
      _noteNotImported(field, name);
      return const [];
    }
    if (!wantsPerfect) return [_selection(definition)];
    final perfect = definition.variant(id: 'perfect');
    if (perfect == null) {
      _notes.add(VariantUnavailableNote(modifierName: definition.name, variant: ImportVariant.perfect));
      return [_selection(definition)];
    }
    return [_selection(definition, perfect)];
  }

  /// "Striker's Battlegear (4 pieces)". Only the 4-piece bonuses are modeled.
  static final _gearSetPieces = RegExp(r'^(.+?)\s*\((\d+)\s*pieces?\)$', caseSensitive: false);

  List<ModifierSelection> _gearSet() {
    final wantsChest = _flag(DjtickleField.gearSetChest);
    final wantsBackpack = _flag(DjtickleField.gearSetBackpack);
    final text = _text(DjtickleField.gearSet);
    if (text == null) return const [];
    final match = _gearSetPieces.firstMatch(text);
    final pieces = (match == null ? null : int.tryParse(match[2]!)) ?? 4;
    final definition = pieces >= 4 ? _modifier(match?[1] ?? text, ModifierDefinitionKind.gearSet) : null;
    if (definition == null) {
      _noteNotImported(DjtickleField.gearSet, text);
      return const [];
    }
    final useChest = wantsChest && definition.variants.any((variant) => variant.occupies.contains(GearSlot.chest));
    final useBackpack =
        wantsBackpack && definition.variants.any((variant) => variant.occupies.contains(GearSlot.backpack));
    final variant = definition.variants.firstWhereOrNull(
      (variant) =>
          variant.occupies.contains(GearSlot.chest) == useChest &&
          variant.occupies.contains(GearSlot.backpack) == useBackpack,
    );
    if (wantsChest && (!useChest || variant == null)) {
      _notes.add(VariantUnavailableNote(modifierName: definition.name, variant: ImportVariant.gearSetChest));
    }
    if (wantsBackpack && (!useBackpack || variant == null)) {
      _notes.add(VariantUnavailableNote(modifierName: definition.name, variant: ImportVariant.gearSetBackpack));
    }
    return [_selection(definition, variant)];
  }

  List<ModifierSelection> _exoticGear() {
    final range = _take(DjtickleField.coyoteRange);
    final name = _text(DjtickleField.exoticGear);
    if (name == null) return const [];
    final key = NameKey(name);
    final List<String> ids;
    if (key == NameKey("Coyote's Mask")) {
      final id = range is JsonStringValue ? _coyoteRanges[_rangeKey(range.text)] : null;
      if (id == null) {
        _noteNotImported(DjtickleField.coyoteRange, range?.displayText(locale) ?? '');
        _noteNotImported(DjtickleField.exoticGear, name);
        return const [];
      }
      ids = [id];
    } else if (key == NameKey('Memento')) {
      ids = _mementoIDs;
    } else {
      final definition = _modifier(name, ModifierDefinitionKind.exoticGear);
      if (definition == null) {
        _noteNotImported(DjtickleField.exoticGear, name);
        return const [];
      }
      return [_selection(definition)];
    }
    final definitions = [for (final id in ids) ?catalog.definition(id: id)];
    if (definitions.length != ids.length) {
      _noteNotImported(DjtickleField.exoticGear, name);
      return const [];
    }
    return [for (final definition in definitions) _selection(definition)];
  }

  /// "0–15 m" → "0-15", "25 m+" → "25+".
  static String _rangeKey(String text) {
    final compact = text.toLowerCase().replaceAll('–', '-').replaceAll('—', '-').replaceAll(_whitespace, '');
    return compact.contains(_digit) ? compact.replaceAll('m', '') : compact;
  }

  static final _whitespace = RegExp(r'[\s\u0085]');
  static final _digit = RegExp(r'\p{N}', unicode: true);

  /// On/off, or the proc chance in percent. The catalog models Echo and Paradox in stacks of
  /// one chance step each, so the chance converts to stacks.
  List<ModifierSelection> _augment(DjtickleField field, String id) {
    final value = _take(field);
    if (value == null || value.isOff) return const [];
    final definition = catalog.definition(id: id);
    if (definition == null) {
      _noteNotImported(field, value.displayText(locale));
      return const [];
    }
    if (value.flag == true) return [_selection(definition)];
    final variant = definition.defaultVariant;
    final chance = value.number;
    final step = variant.effects.firstOrNull?.value;
    final ratio = chance != null && step != null && step > 0 ? chance / step : null;
    final stacks = ratio != null && ratio.isFinite ? ratio.round() : null;
    if (stacks == null || stacks < 1 || stacks > variant.maxStacks) {
      _noteNotImported(field, value.displayText(locale));
      return const [];
    }
    return [ModifierSelection(modifierID: definition.id, variantID: variant.id, stacks: stacks)];
  }
}
