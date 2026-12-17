import 'package:collection/collection.dart';
import 'package:meta/meta.dart';

import 'json_coding.dart';
import 'modifier.dart';

/// The talents, gear sets, exotics and augments of `modifiers.json`.
@immutable
final class ModifierCatalog {
  const ModifierCatalog({
    required this.gameVersion,
    required this.dataDate,
    required this.sources,
    required this.modifiers,
  });

  factory ModifierCatalog.fromJson(Map<String, dynamic> json) {
    final container = JsonObject(json);
    return ModifierCatalog(
      gameVersion: container.decode('gameVersion', decodeString),
      dataDate: container.decode('dataDate', decodeString),
      sources: container.decode(
        'sources',
        (value) => decodeList(
          value,
          (element) => ModifierCatalogSource.fromJson(decodeObject(element)),
        ),
      ),
      modifiers: container.decode(
        'modifiers',
        (value) => decodeList(
          value,
          (element) => ModifierDefinition.fromJson(decodeObject(element)),
        ),
      ),
    );
  }

  /// Decodes the text of `modifiers.json`, which the app loads as a Flutter asset. Replaces
  /// Swift's `bundled()`: the package reads no files.
  factory ModifierCatalog.fromJsonString(String json) =>
      ModifierCatalog.fromJson(decodeJsonText(json));

  final String gameVersion;
  final String dataDate;
  final List<ModifierCatalogSource> sources;
  final List<ModifierDefinition> modifiers;

  ModifierDefinition? definition({required String id}) =>
      modifiers.firstWhereOrNull((modifier) => modifier.id == id);

  ModifierCatalogSource? source({required String id}) =>
      sources.firstWhereOrNull((source) => source.id == id);

  /// Accepts any combination; gear slots are checked by `slotConflicts` and
  /// `removingSlotConflicts`, not here.
  ModifierCatalogResolution resolve(List<ModifierSelection> selections) {
    final active = <ActiveModifier>[];
    final unknown = <ModifierSelection>[];
    for (final selection in selections) {
      final definition = this.definition(id: selection.modifierID);
      final variant = definition?.variant(id: selection.variantID);
      if (definition == null || variant == null) {
        unknown.add(selection);
        continue;
      }
      active.add(
        ActiveModifier(
          definition: definition,
          variant: variant,
          stacks: selection.stacks,
        ),
      );
    }
    return ModifierCatalogResolution(
      active: List.unmodifiable(active),
      unknown: List.unmodifiable(unknown),
    );
  }
}

/// Swift's `ModifierCatalog.Source`.
@immutable
final class ModifierCatalogSource {
  const ModifierCatalogSource({
    required this.id,
    required this.title,
    required this.url,
    required this.date,
    required this.kind,
  });

  factory ModifierCatalogSource.fromJson(Map<String, dynamic> json) {
    final container = JsonObject(json);
    return ModifierCatalogSource(
      id: container.decode('id', decodeString),
      title: container.decode('title', decodeString),
      url: container.decode('url', decodeUrl),
      date: container.decode('date', decodeString),
      kind: container.decode('kind', ModifierCatalogSourceKind.fromJson),
    );
  }

  final String id;
  final String title;
  final Uri url;
  final String date;
  final ModifierCatalogSourceKind kind;

  @override
  bool operator ==(Object other) =>
      other is ModifierCatalogSource &&
      other.id == id &&
      other.title == title &&
      other.url == url &&
      other.date == date &&
      other.kind == kind;

  @override
  int get hashCode => Object.hash(id, title, url, date, kind);
}

/// Swift's `ModifierCatalog.Source.Kind`.
enum ModifierCatalogSourceKind {
  official('official'),
  community('community'),
  data('data'),
  validation('validation');

  const ModifierCatalogSourceKind(this.rawValue);

  static ModifierCatalogSourceKind fromRaw(String rawValue) => enumFromRaw(
    values,
    rawValue,
    (value) => value.rawValue,
    'ModifierCatalog.Source.Kind',
  );

  static ModifierCatalogSourceKind fromJson(Object? json) =>
      decodeEnum(json, fromRaw);

  final String rawValue;
}

/// Swift's `ModifierCatalog.Resolution`: the selections the catalog knows, ready for the
/// engine, and those whose modifier or variant it doesn't, in their original order.
@immutable
final class ModifierCatalogResolution {
  const ModifierCatalogResolution({
    required this.active,
    required this.unknown,
  });

  final List<ActiveModifier> active;
  final List<ModifierSelection> unknown;
}
