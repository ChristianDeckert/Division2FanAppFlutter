import 'dart:io';

import 'package:damage_engine/damage_engine.dart';
import 'package:test/test.dart';

/// `dart test` runs with the package root as the working directory; the app's assets are
/// byte-identical to the iOS package's bundled resources.
ModifierCatalog loadModifierCatalog() => ModifierCatalog.fromJsonString(
  File('../../assets/data/modifiers.json').readAsStringSync(),
);

WeaponCatalog loadWeaponCatalog() => WeaponCatalog.fromJsonString(
  File('../../assets/data/weapons.json').readAsStringSync(),
);

/// Swift's `isClose`: `abs(actual - expected) <= tolerance * max(1, abs(expected))`.
Matcher isCloseTo(double expected, {required double tolerance}) =>
    _IsClose(expected, tolerance);

final class _IsClose extends Matcher {
  const _IsClose(this.expected, this.tolerance);

  final double expected;
  final double tolerance;

  double get _bound => tolerance * (expected.abs() > 1 ? expected.abs() : 1);

  @override
  bool matches(Object? item, Map<Object?, Object?> matchState) =>
      item is double && (item - expected).abs() <= _bound;

  @override
  Description describe(Description description) => description.add(
    'a value within $_bound of $expected (relative tolerance $tolerance)',
  );

  @override
  Description describeMismatch(
    Object? item,
    Description mismatchDescription,
    Map<Object?, Object?> matchState,
    bool verbose,
  ) => item is double
      ? mismatchDescription.add('differs by ${(item - expected).abs()}')
      : mismatchDescription.add('is not a double');
}

/// Swift's `try #require(value)`: fails the test when `value` is `null`.
T require<T extends Object>(T? value, [String? reason]) {
  expect(value, isNotNull, reason: reason);
  return value!;
}

/// Swift's `Dictionary(uniqueKeysWithValues:)`, which traps on a repeated key.
Map<K, V> uniqueKeysWithValues<K, V>(Iterable<(K, V)> entries) {
  final map = <K, V>{};
  for (final (key, value) in entries) {
    if (map.containsKey(key)) {
      fail('Duplicate key $key');
    }
    map[key] = value;
  }
  return map;
}
