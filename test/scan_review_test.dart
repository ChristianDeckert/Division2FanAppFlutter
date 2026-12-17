import 'package:damage_engine/damage_engine.dart';
import 'package:dps_calculator/features/builds/model/build.dart';
import 'package:dps_calculator/features/scan/scan_review.dart';
import 'package:dps_calculator/features/scan/stats_scan.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/store_support.dart';

void main() {
  group('Scan review', () {
    const scan = StatsScan([
      StatsScanDetection(field: InputField.weaponDamage, values: [97950], issue: null),
      StatsScanDetection(field: InputField.critChance, values: [30], issue: StatsScanIssue.partlyReadableLabel),
      StatsScanDetection(field: InputField.rpm, values: [650, 700], issue: StatsScanIssue.severalValues),
    ]);

    test('onlyConfidentValuesStartChecked', () {
      final review = ScanReview(scan);
      expect(review.rows.map((row) => row.isChecked).toList(), [true, false, false]);
      expect(review.rows.map((row) => row.chosenValue).toList(), [97950, 30, null]);
      expect(review.valuesToApply, {InputField.weaponDamage: 97950.0});
      expect(review.undetectedFields, [
        InputField.magazineSize,
        InputField.reloadSeconds,
        InputField.critDamage,
        InputField.headshotDamage,
        InputField.damageToArmor,
        InputField.damageToHealth,
        InputField.damageToTargetOutOfCover,
      ]);
    });

    test('checkingAndUncheckingChangesWhatIsApplied', () {
      final review = ScanReview(scan)
          .withChecked(true, field: InputField.critChance)
          .withChecked(false, field: InputField.weaponDamage);
      expect(review.valuesToApply, {InputField.critChance: 30.0});
    });

    test('aFieldWithSeveralValuesNeedsOnePicked', () {
      var review = ScanReview(scan).withChecked(true, field: InputField.rpm);
      expect(review.valuesToApply[InputField.rpm], isNull);
      review = review.choosing(123, field: InputField.rpm);
      expect(review.valuesToApply[InputField.rpm], isNull, reason: 'only a value that was found can be picked');
      review = review.choosing(700, field: InputField.rpm);
      expect(review.valuesToApply, {InputField.weaponDamage: 97950.0, InputField.rpm: 700.0});
    });

    test('applyingWritesOnlyTheCheckedValuesIntoTheBuild', () async {
      final store = makeStore(await preferencesWithBuildA(null));
      store.notifier.applyScannedValues({});
      expect(store.state.isEmpty(BuildSlot.a), isTrue, reason: 'nothing applied leaves the example build alone');

      store.notifier.applyScannedValues({InputField.critChance: 42, InputField.rpm: 700});
      final expected = DamageInput.example.copyWith(critChance: 42, rpm: 700);
      expect(store.state.input, expected);
      expect(store.state.buildIn(BuildSlot.a).input, expected);
      expect(store.state.isEmpty(BuildSlot.a), isFalse);
    });
  });
}
