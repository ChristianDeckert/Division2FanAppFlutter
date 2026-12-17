import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// An sRGB colour whose components stay readable, so contrast can be computed and tested.
@immutable
class RgbColor {
  const RgbColor(this.red, this.green, this.blue);

  const RgbColor.hex(int hex)
      : red = ((hex >> 16) & 0xFF) / 255,
        green = ((hex >> 8) & 0xFF) / 255,
        blue = (hex & 0xFF) / 255;

  final double red;
  final double green;
  final double blue;

  Color get color => Color.from(alpha: 1, red: red, green: green, blue: blue);

  RgbColor opacity(double alpha, {required RgbColor over}) => RgbColor(
        red * alpha + over.red * (1 - alpha),
        green * alpha + over.green * (1 - alpha),
        blue * alpha + over.blue * (1 - alpha),
      );

  double get relativeLuminance {
    double linear(double channel) => channel <= 0.04045
        ? channel / 12.92
        : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
    return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue);
  }

  double contrastRatio(RgbColor other) {
    final lighter = math.max(relativeLuminance, other.relativeLuminance);
    final darker = math.min(relativeLuminance, other.relativeLuminance);
    return (lighter + 0.05) / (darker + 0.05);
  }

  @override
  bool operator ==(Object other) =>
      other is RgbColor && other.red == red && other.green == green && other.blue == blue;

  @override
  int get hashCode => Object.hash(red, green, blue);
}

/// The SHD palette and measures, shared with the iOS app.
abstract final class Hud {
  static final shdOrangeRgb = RgbColor.hex(0xED7333);
  static final panelBaseRgb = RgbColor.hex(0x0E0F12);
  static final whiteRgb = RgbColor.hex(0xFFFFFF);
  static final armorAccentRgb = RgbColor.hex(0x4FC3F7);
  static final healthAccentRgb = RgbColor.hex(0xFF5A5F);
  static final warningRgb = RgbColor.hex(0xFFC247);

  static const panelOpacity = 0.92;
  static const secondaryTextOpacity = 0.78;
  static const videoDimming = 0.62;
  static const showcaseDimming = 0.15;

  /// The panel over the brightest possible video frame: the worst case for contrast, since text
  /// never sits directly on the video.
  static final panelOverWhite = panelBaseRgb.opacity(panelOpacity, over: whiteRgb);
  static final secondaryTextRgb = whiteRgb.opacity(secondaryTextOpacity, over: panelOverWhite);

  static final orange = shdOrangeRgb.color;
  static final panel = panelBaseRgb.color;
  static final textPrimary = whiteRgb.color;
  static final textSecondary = whiteRgb.color.withValues(alpha: secondaryTextOpacity);
  static final hairline = shdOrangeRgb.color.withValues(alpha: 0.45);
  static final armorAccent = armorAccentRgb.color;
  static final healthAccent = healthAccentRgb.color;
  static final warning = warningRgb.color;

  /// Widest a single column of panels gets, so wide displays add margin instead of stretching.
  static const readableWidth = 560.0;
  static const chamfer = 12.0;
  static const chipRadius = 8.0;
}

abstract final class Spacing {
  static const xxs = 4.0;
  static const xs = 8.0;
  static const s = 12.0;
  static const m = 16.0;
  static const l = 24.0;
  static const xl = 32.0;
}

/// Borda for titles, labels and body; the system font with tabular figures for numbers.
abstract final class HudText {
  static const _borda = 'Borda';
  static const _tabular = [FontFeature.tabularFigures()];

  static const title = TextStyle(fontFamily: _borda, fontWeight: FontWeight.w800, fontSize: 26);
  static const headline = TextStyle(fontFamily: _borda, fontWeight: FontWeight.w800, fontSize: 17);
  static const body = TextStyle(fontFamily: _borda, fontWeight: FontWeight.w700, fontSize: 17);
  static const label = TextStyle(fontFamily: _borda, fontWeight: FontWeight.w700, fontSize: 15);
  static const caption = TextStyle(fontFamily: _borda, fontWeight: FontWeight.w700, fontSize: 13);

  static const value = TextStyle(fontWeight: FontWeight.w700, fontSize: 20, fontFeatures: _tabular);
  static const smallValue = TextStyle(fontWeight: FontWeight.w700, fontSize: 17, fontFeatures: _tabular);
  static const heroNumber = TextStyle(fontWeight: FontWeight.w900, fontSize: 52, fontFeatures: _tabular);
}

ThemeData buildHudTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: Hud.orange,
    brightness: Brightness.dark,
  ).copyWith(
    primary: Hud.orange,
    onPrimary: Colors.black,
    surface: Hud.panel,
    onSurface: Hud.textPrimary,
  );
  final base = ThemeData(colorScheme: scheme, useMaterial3: true, brightness: Brightness.dark);
  return base.copyWith(
    scaffoldBackgroundColor: Colors.transparent,
    textTheme: base.textTheme.apply(bodyColor: Hud.textPrimary, displayColor: Hud.textPrimary),
    appBarTheme: AppBarTheme(
      backgroundColor: Hud.panel,
      foregroundColor: Hud.textPrimary,
      surfaceTintColor: Colors.transparent,
      centerTitle: true,
      titleTextStyle: HudText.headline.copyWith(letterSpacing: 1, color: Hud.textPrimary),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Hud.panel,
      indicatorColor: Hud.orange.withValues(alpha: 0.25),
      labelTextStyle: WidgetStateProperty.all(HudText.caption.copyWith(color: Hud.textPrimary)),
    ),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: Hud.panel, surfaceTintColor: Colors.transparent),
    dialogTheme: DialogThemeData(backgroundColor: Hud.panel, surfaceTintColor: Colors.transparent),
    dividerColor: Hud.hairline,
    sliderTheme: SliderThemeData(activeTrackColor: Hud.orange, thumbColor: Hud.orange),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? Colors.white : null),
      trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? Hud.orange : null),
    ),
  );
}
