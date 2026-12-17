import 'package:damage_engine/damage_engine.dart';
import 'package:dps_calculator/features/scan/stats_text_parser.dart';
import 'package:dps_calculator/features/scan/stats_text_recognizer.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/store_support.dart';

/// The method channel of google_mlkit_text_recognition; ML Kit itself only runs on a device.
const _channel = MethodChannel('google_mlkit_text_recognizer');

Map<String, Object?> _rect(Rect rect) => {
  'left': rect.left,
  'top': rect.top,
  'right': rect.right,
  'bottom': rect.bottom,
};

/// A text block as the plugin's Android side sends it.
Map<String, Object?> _block(List<(String, Rect)> lines) => {
  'text': lines.map((line) => line.$1).join('\n'),
  'rect': _rect(lines.map((line) => line.$2).reduce((union, box) => union.expandToInclude(box))),
  'recognizedLanguages': const <Object?>[],
  'points': const <Object?>[],
  'lines': [
    for (final (text, box) in lines)
      {
        'text': text,
        'rect': _rect(box),
        'recognizedLanguages': const <Object?>[],
        'points': const <Object?>[],
        'confidence': 0.9,
        'angle': 0.0,
        'elements': const <Object?>[],
      },
  ],
};

/// Answers text recognition with `blocks`, or fails it with `error`; records every call.
List<MethodCall> _mockRecognizer({List<Map<String, Object?>> blocks = const [], PlatformException? error}) {
  final calls = <MethodCall>[];
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_channel, (call) async {
    calls.add(call);
    switch (call.method) {
      case 'vision#startTextRecognizer':
        if (error != null) throw error;
        return {'text': blocks.map((block) => block['text']).join('\n'), 'blocks': blocks};
      case 'vision#closeTextRecognizer':
        return null;
    }
    throw MissingPluginException(call.method);
  });
  addTearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_channel, null),
  );
  return calls;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Stats text recognition', () {
    // The page iOS renders in `readsARenderedStatsPageWithBoxesFromTheTopLeft`, as ML Kit groups it:
    // the label column and the value column each one block of lines.
    test('readsMLKitLinesWithTheirOwnBoxesFromTheTopLeft', () async {
      final calls = _mockRecognizer(
        blocks: [
          _block([
            ('Critical Hit Chance', const Rect.fromLTRB(60, 74, 436, 116)),
            ('Headshot Damage', const Rect.fromLTRB(60, 174, 404, 216)),
            ('RPM', const Rect.fromLTRB(60, 274, 152, 316)),
          ]),
          _block([
            ('30.0%', const Rect.fromLTRB(900, 74, 1012, 116)),
            ('110.0%', const Rect.fromLTRB(900, 174, 1034, 216)),
            ('650', const Rect.fromLTRB(900, 274, 972, 316)),
          ]),
        ],
      );

      final lines = await StatsTextRecognizer.lines('/scan/stats.png');

      expect((calls.first.arguments as Map<Object?, Object?>)['imageData'], containsPair('path', '/scan/stats.png'));
      expect(lines.map((line) => line.text).toList(), [
        'Critical Hit Chance',
        'Headshot Damage',
        'RPM',
        '30.0%',
        '110.0%',
        '650',
      ]);
      final firstValue = require(lines.where((line) => line.text.contains('30')).firstOrNull?.box);
      expect(
        firstValue.left > 800 && firstValue.top < 140,
        isTrue,
        reason: 'boxes are in pixels with the origin at the top left',
      );
      final scan = StatsTextParser.parse(lines);
      expect(scan.detections.where((detection) => detection.isConfident).map((detection) => detection.field).toList(), [
        InputField.rpm,
        InputField.critChance,
        InputField.headshotDamage,
      ]);
      expect(scan.detections.map((detection) => detection.values).toList(), [
        [650],
        [30],
        [110],
      ]);
      expect(calls.last.method, 'vision#closeTextRecognizer');
    });

    test('rejectsDataThatIsNoImage', () async {
      // What the plugin's InputImageConverter sends for a file it can't decode.
      final calls = _mockRecognizer(
        error: PlatformException(code: 'InputImageConverterError', message: 'Invalid Input Image'),
      );
      await expectLater(StatsTextRecognizer.lines('/scan/not-an-image.txt'), throwsA(StatsScanFailure.unreadableImage));
      expect(calls.last.method, 'vision#closeTextRecognizer');
    });

    test('aFailingRecognizerIsARecognitionFailure', () async {
      final calls = _mockRecognizer(
        error: PlatformException(code: 'TextRecognizerError', message: 'Model missing'),
      );
      await expectLater(StatsTextRecognizer.lines('/scan/stats.png'), throwsA(StatsScanFailure.recognitionFailed));
      expect(calls.last.method, 'vision#closeTextRecognizer');
    });
  });
}
