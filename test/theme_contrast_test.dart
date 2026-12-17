import 'package:dps_calculator/core/theme/hud_theme.dart';
import 'package:flutter_test/flutter_test.dart';

/// WCAG contrast for every text/background pairing the design system uses. Backgrounds are the
/// worst case: a panel over a pure white video frame.
void main() {
  const bodyText = 7.0;
  const largeText = 4.5;
  const nonTextUI = 3.0;
  // The selected chip's label, `Colors.black` in the app.
  const black = RgbColor(0, 0, 0);

  group('Theme contrast', () {
    test('referenceValues', () {
      expect(Hud.whiteRgb.contrastRatio(black), closeTo(21, 0.01));
      expect(Hud.shdOrangeRgb.contrastRatio(black), closeTo(7.1, 0.1));
    });

    test('primaryTextOnPanel', () {
      expect(Hud.whiteRgb.contrastRatio(Hud.panelOverWhite), greaterThanOrEqualTo(bodyText));
    });

    test('secondaryTextOnPanel', () {
      expect(Hud.secondaryTextRgb.contrastRatio(Hud.panelOverWhite), greaterThanOrEqualTo(bodyText));
    });

    test('blackLabelOnSelectedOrangeChip', () {
      expect(black.contrastRatio(Hud.shdOrangeRgb), greaterThanOrEqualTo(bodyText));
    });

    test('orangeHeroNumberOnPanel', () {
      expect(Hud.shdOrangeRgb.contrastRatio(Hud.panelOverWhite), greaterThanOrEqualTo(largeText));
    });

    test('warningTextOnPanel', () {
      expect(Hud.warningRgb.contrastRatio(Hud.panelOverWhite), greaterThanOrEqualTo(bodyText));
    });

    test('accentIconsOnPanel', () {
      expect(Hud.armorAccentRgb.contrastRatio(Hud.panelOverWhite), greaterThanOrEqualTo(nonTextUI));
      expect(Hud.healthAccentRgb.contrastRatio(Hud.panelOverWhite), greaterThanOrEqualTo(nonTextUI));
    });

    test('whiteOnOrangeIsNeverUsedBecauseItFails', () {
      expect(Hud.whiteRgb.contrastRatio(Hud.shdOrangeRgb), lessThan(largeText));
    });
  });
}
