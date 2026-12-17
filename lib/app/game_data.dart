import 'package:damage_engine/damage_engine.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The bundled modifier and weapon catalogs, loaded once before the first frame.
class GameData {
  const GameData({required this.modifiers, required this.weapons});

  final ModifierCatalog modifiers;
  final WeaponCatalog weapons;

  static Future<GameData> load(AssetBundle bundle) async => GameData(
        modifiers: ModifierCatalog.fromJsonString(await bundle.loadString('assets/data/modifiers.json')),
        weapons: WeaponCatalog.fromJsonString(await bundle.loadString('assets/data/weapons.json')),
      );
}

/// Overridden in bootstrap with the loaded catalogs.
final gameDataProvider = Provider<GameData>(
  (ref) => throw StateError('gameDataProvider must be overridden in bootstrap'),
);
