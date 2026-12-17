import 'package:collection/collection.dart';
import 'package:damage_engine/damage_engine.dart';
import 'package:flutter/foundation.dart' show immutable;

import '../build_link.dart';
import '../model/build.dart';
import 'djtickle_import.dart';
import 'djtickle_link.dart';

enum BuildImportError implements Exception {
  /// Neither a share link of this app nor a djtickle calculator link.
  notALink,

  /// The link's data is cut off or damaged.
  unreadableData,

  /// A share link from a newer app version.
  newerVersion,

  /// A djtickle link without builds.
  noBuilds,
}

enum ImportSource { shareLink, djtickle }

/// One build found in a link, ready to import as it is.
@immutable
final class ImportCandidate {
  const ImportCandidate({required this.id, required this.build, required this.notes});

  static const shareLinkID = 'link';

  /// The djtickle build key ("A", "B", …), or `shareLinkID` for a share link.
  final String id;
  final Build build;

  /// What did not come across as it was, in the order it was found.
  final List<ImportNote> notes;
}

@immutable
final class BuildImport {
  const BuildImport({required this.source, required this.candidates});

  final ImportSource source;
  final List<ImportCandidate> candidates;
}

/// What did not come across as it was. `isNotImported` notes are listed under "Not imported",
/// the others under "Changed on import".
@immutable
sealed class ImportNote {
  const ImportNote();

  bool get isNotImported;
}

/// Something in the link this app has no place for or does not know.
final class NotImportedNote extends ImportNote {
  const NotImportedNote(this.field, {required this.value});

  final ImportField field;
  final String value;

  @override
  bool get isNotImported => true;

  @override
  bool operator ==(Object other) => other is NotImportedNote && other.field == field && other.value == value;

  @override
  int get hashCode => Object.hash(NotImportedNote, field, value);
}

/// The exotic gun was imported, but the catalog has no modifier for its talent.
final class ExoticTalentUnavailableNote extends ImportNote {
  const ExoticTalentUnavailableNote({required this.gunName});

  final String gunName;

  @override
  bool get isNotImported => true;

  @override
  bool operator ==(Object other) => other is ExoticTalentUnavailableNote && other.gunName == gunName;

  @override
  int get hashCode => Object.hash(ExoticTalentUnavailableNote, gunName);
}

/// A stat the link does not hold; `value` was used instead.
final class MissingStatNote extends ImportNote {
  const MissingStatNote(this.field, {required this.value});

  final InputField field;
  final double value;

  @override
  bool get isNotImported => false;

  @override
  bool operator ==(Object other) => other is MissingStatNote && other.field == field && other.value == value;

  @override
  int get hashCode => Object.hash(MissingStatNote, field, value);
}

/// No known weapon class in the link; assault rifle was used.
final class MissingWeaponClassNote extends ImportNote {
  const MissingWeaponClassNote();

  @override
  bool get isNotImported => false;

  @override
  bool operator ==(Object other) => other is MissingWeaponClassNote;

  @override
  int get hashCode => (MissingWeaponClassNote).hashCode;
}

/// The link asks for a version of `modifierName` that the catalog does not have.
final class VariantUnavailableNote extends ImportNote {
  const VariantUnavailableNote({required this.modifierName, required this.variant});

  final String modifierName;
  final ImportVariant variant;

  @override
  bool get isNotImported => false;

  @override
  bool operator ==(Object other) =>
      other is VariantUnavailableNote && other.modifierName == modifierName && other.variant == variant;

  @override
  int get hashCode => Object.hash(VariantUnavailableNote, modifierName, variant);
}

/// Switched off because an earlier modifier of the build uses the same gear slot.
final class SwitchedOffNote extends ImportNote {
  const SwitchedOffNote({required this.modifierName, required this.slot});

  final String modifierName;
  final GearSlot slot;

  @override
  bool get isNotImported => false;

  @override
  bool operator ==(Object other) => other is SwitchedOffNote && other.modifierName == modifierName && other.slot == slot;

  @override
  int get hashCode => Object.hash(SwitchedOffNote, modifierName, slot);
}

/// djtickle saves whether its target is out of cover; here the target is picked in the calculator.
final class TargetOutOfCoverNote extends ImportNote {
  const TargetOutOfCoverNote(this.isOutOfCover);

  final bool isOutOfCover;

  @override
  bool get isNotImported => false;

  @override
  bool operator ==(Object other) => other is TargetOutOfCoverNote && other.isOutOfCover == isOutOfCover;

  @override
  int get hashCode => Object.hash(TargetOutOfCoverNote, isOutOfCover);
}

@immutable
sealed class ImportField {
  const ImportField();
}

final class DjtickleImportField extends ImportField {
  const DjtickleImportField(this.field);

  final DjtickleField field;

  @override
  bool operator ==(Object other) => other is DjtickleImportField && other.field == field;

  @override
  int get hashCode => Object.hash(DjtickleImportField, field);
}

final class UnknownKeyImportField extends ImportField {
  const UnknownKeyImportField(this.key);

  final String key;

  @override
  bool operator ==(Object other) => other is UnknownKeyImportField && other.key == key;

  @override
  int get hashCode => Object.hash(UnknownKeyImportField, key);
}

final class ModifierImportField extends ImportField {
  const ModifierImportField();

  @override
  bool operator ==(Object other) => other is ModifierImportField;

  @override
  int get hashCode => (ModifierImportField).hashCode;
}

final class GunImportField extends ImportField {
  const GunImportField();

  @override
  bool operator ==(Object other) => other is GunImportField;

  @override
  int get hashCode => (GunImportField).hashCode;
}

enum ImportVariant { perfect, gearSetChest, gearSetBackpack }

/// Reads a pasted or opened link: a share link of this app or a djtickle calculator link.
/// `locale` formats the djtickle numbers listed as not imported.
@immutable
final class BuildImporter {
  const BuildImporter({required this.catalog, required this.weapons, required this.locale});

  final ModifierCatalog catalog;
  final WeaponCatalog weapons;
  final String locale;

  /// `text` may hold more than the link, e.g. the whole message the link was shared in.
  /// Throws a `BuildImportError`.
  BuildImport parse(String text) {
    final tokens = text.split(_whitespace).where((token) => token.isNotEmpty).toList();
    final shareLink = tokens.firstWhereOrNull((token) => token.toLowerCase().startsWith('${BuildLink.scheme}:'));
    if (shareLink != null) {
      final uri = Uri.tryParse(shareLink);
      if (uri == null) throw BuildImportError.unreadableData;
      final (:build, :cleanup) = BuildLink.build(uri).cleaned(catalog: catalog, weapons: weapons);
      final candidate = ImportCandidate(id: ImportCandidate.shareLinkID, build: build, notes: cleanup.notes);
      return BuildImport(source: ImportSource.shareLink, candidates: [candidate]);
    }
    final djtickleLink = tokens.firstWhereOrNull(DjtickleLink.containsPayload);
    if (djtickleLink != null) {
      final payload = DjtickleLink.payload(djtickleLink);
      final candidates =
          DjtickleImport(catalog: catalog, weapons: weapons, locale: locale).candidates(payload);
      return BuildImport(source: ImportSource.djtickle, candidates: candidates);
    }
    throw BuildImportError.notALink;
  }

  // Swift's `Character.isWhitespace` also covers U+0085, which `\s` doesn't.
  static final _whitespace = RegExp(r'[\s\u0085]');
}

extension BuildCleanupNotes on BuildCleanup {
  List<ImportNote> get notes => [
        for (final selection in unknownSelections) NotImportedNote(const ModifierImportField(), value: selection.modifierID),
        for (final conflict in switchedOff) SwitchedOffNote(modifierName: conflict.definition.name, slot: conflict.slot),
        if (unknownWeaponName case final name?) NotImportedNote(const GunImportField(), value: name),
      ];
}
