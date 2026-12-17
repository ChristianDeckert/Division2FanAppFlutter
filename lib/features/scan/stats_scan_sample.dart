import 'dart:ui' show Rect;

import 'stats_scan.dart';

/// Text as recognition returns it for an English Weapon Stats screenshot, shown by the scan sheet
/// in debug builds run with `--dart-define=SCAN_STATS_SAMPLE=true`: confident values, a partly
/// readable label, a field with two values and one that is missing.
abstract final class StatsScanSample {
  static final List<RecognizedLine> lines = [
    const RecognizedLine('WEAPON DAMAGE', box: Rect.fromLTWH(60, 300, 360, 40)),
    const RecognizedLine('97,950', box: Rect.fromLTWH(60, 350, 420, 100)),
    ..._row('Critical Hit Chance', '30.0%', top: 520),
    ..._row('Critical Hit Damage', '80.0%', top: 580),
    ..._row('Headshat Damage', '110.0%', top: 640),
    ..._row('Damage to Armor', '8.0%', top: 700),
    ..._row('Damage to Health', '5.0%', top: 760),
    ..._row('RPM', '650', top: 820),
    ..._row('Rate of Fire', '700', top: 880),
    ..._row('Magazine Size', '30', top: 940),
    ..._row('Reload Speed', '2.17 s', top: 1000),
    ..._row('Optimal Range', '32 m', top: 1060),
  ];

  static List<RecognizedLine> _row(String label, String value, {required double top}) => [
    RecognizedLine(label, box: Rect.fromLTWH(60, top, 520, 40)),
    RecognizedLine(value, box: Rect.fromLTWH(900, top, 200, 40)),
  ];
}
