import 'dart:ui' show Locale;

import 'package:damage_engine/damage_engine.dart';
import 'package:dps_calculator/core/l10n/l10n.dart';
import 'package:dps_calculator/core/util/number_format.dart';
import 'package:dps_calculator/features/calculator/display_names.dart';
import 'package:dps_calculator/features/calculator/state/calculator_state_store.dart';
import 'package:dps_calculator/features/calculator/state/calculator_store.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/store_support.dart';

DamageTimeline _timeline(CalculatorState state, {required int seconds}) => switch (state.timeline(seconds: seconds)) {
  TimelineSuccess(:final timeline) => timeline,
  TimelineFailure(:final error) => fail('No timeline: $error'),
};

void main() {
  final english = lookupAppLocalizations(const Locale('en'));

  group('DPS over time', () {
    test('followsTheSelectedTargetAndMatchesItsSustainedDPS', () async {
      final store = makeStore(await makePreferences());
      for (final target in Target.values) {
        store.notifier.setSelectedTarget(target);
        final timeline = _timeline(store.state, seconds: 30);
        final report = require(store.state.report);
        expect(timeline.target, target);
        expect(timeline.sustainedDPS, report[target].sustainedDPS);
        expect(timeline.points, hasLength(30));
      }
    });

    test('withoutStackingTalentsNothingBuildsUp', () async {
      final timeline = _timeline(makeStore(await makePreferences()).state, seconds: 30);
      expect(timeline.rampingModifiers, isEmpty);
      expect(timeline.summary(english), 'No stacks to build up: full damage from the first shot.');
    });

    test('strikersGambleBuildsUpOverTheFirstMagazines', () async {
      final store = makeStore(await makePreferences());
      store.notifier.setActive(true, modifier('strikers-gamble'));
      final timeline = _timeline(store.state, seconds: 30);
      expect(timeline.rampingModifiers.map((modifier) => modifier.id).toList(), ['strikers-gamble']);
      final second = require(timeline.firstSecondHolding(DamageTimelineDisplay.summaryFraction));
      expect(second, greaterThan(1));
      expect(timeline.summary(english), 'Reaches 95\u00A0% of sustained DPS after $second\u00A0s.');
      final full = require(timeline.stacksFullSeconds);
      expect(timeline.stacksFullText(english), full.secondsText(english.localeName));
    });

    test('rifleWithoutHeadshotsNeverReachesItsRiflemanStacks', () async {
      final store = makeStore(await makePreferences());
      store.notifier.applyPreset(WeaponClass.rifle);
      store.setInput(InputField.headshotRate, 0);
      store.notifier.setActive(true, modifier('rifleman'));
      final timeline = _timeline(store.state, seconds: 15);
      expect(timeline.stacksFullSeconds, isNull);
      expect(timeline.summary(english), 'Stays below 95\u00A0% of sustained DPS for all 15\u00A0s.');
      expect(timeline.stacksFullText(english), 'Not within 15\u00A0s');
    });

    test('absurdRateOfFireIsReportedInsteadOfCharted', () async {
      final store = makeStore(await makePreferences());
      store.setInput(InputField.rpm, 10000000);
      store.setInput(InputField.magazineSize, 1000000);
      expect(
        store.state.timeline(seconds: 30),
        isA<TimelineFailure>().having(
          (failure) => failure.error,
          'error',
          const TimelineError.tooManySteps(limit: DamageTimeline.stepLimit),
        ),
      );
      expect(
        const TimelineError.tooManySteps(limit: 20000).message(english),
        'Too many shots to chart: more than 20,000 shots and reloads.',
      );
    });

    // Selections saved by build 12 carry no ramp data; the catalog supplies it on load.
    test('stackingTalentSavedByBuild12Ramps', () async {
      const saved = '''
      {"version":1,"input":{"weaponClass":"assaultRifle","weaponDamage":5000,"rpm":650,"magazineSize":30,
      "reloadSeconds":2.17,"critChance":30,"critDamage":80,"headshotDamage":110,"damageToArmor":8,
      "damageToHealth":5,"damageToTargetOutOfCover":10,"weaponDamageBonusOnCard":0,"totalWeaponDamage":0,
      "amplifiedDamage":0,"headshotRate":0,"armorShare":60,"outOfCoverShare":70},
      "selections":[{"modifierID":"obliterate","variantID":"normal","stacks":20}],
      "options":{"redlineOverdrive":false,"totalWeaponDamageIsSeparateMultiplier":true},
      "selectedTarget":"mixed"}
      ''';
      final store = makeStore(await makePreferences({CalculatorStateStore.key: documentFromBuild12State(saved)}));
      expect(store.state.restoreNotice, isNull);
      final timeline = _timeline(store.state, seconds: 30);
      expect(timeline.rampingModifiers.map((modifier) => modifier.id).toList(), ['obliterate']);
      // 20 expected crits at 30 % crit chance take 67 shots: the third magazine.
      final full = require(timeline.stacksFullSeconds);
      final report = require(store.state.report);
      final cycle = report.timeToEmptySeconds + report.effectiveReloadSeconds;
      expect(full, greaterThan(2 * cycle));
      expect(full, lessThan(2 * cycle + report.timeToEmptySeconds));
    });
  });
}
