import 'dart:developer' as developer;
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import 'stats_scan.dart';

enum StatsScanFailure implements Exception {
  unreadableImage,
  recognitionFailed,
  noText,
  noValues,
  cameraDenied,
  cameraUnavailable,
}

/// Reads the text of a Weapon Stats screenshot or photo with ML Kit, on the device.
abstract final class StatsTextRecognizer {
  /// Every line of text in the image at `path`, positioned in the upright image's pixels. ML Kit
  /// applies the EXIF orientation of camera photos before it reads them.
  static Future<List<RecognizedLine>> lines(String path) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final text = await recognizer.processImage(InputImage.fromFilePath(path));
      return [
        for (final block in text.blocks)
          for (final line in block.lines) RecognizedLine(line.text, box: line.boundingBox),
      ];
    } on PlatformException catch (error) {
      developer.log('Text recognition failed: ${error.code} ${error.message}', name: 'scan', level: 1000);
      // The plugin reports an image it can't decode with this code.
      throw error.code == 'InputImageConverterError'
          ? StatsScanFailure.unreadableImage
          : StatsScanFailure.recognitionFailed;
    } on Exception catch (error) {
      developer.log('Text recognition failed: $error', name: 'scan', level: 1000);
      throw StatsScanFailure.recognitionFailed;
    } finally {
      await _close(recognizer);
    }
  }

  /// Deletes a picked or captured image once it has been read; the scan keeps nothing.
  static Future<void> discardImage(String path) async {
    final file = File(path);
    try {
      await file.delete();
    } on FileSystemException catch (error) {
      developer.log('Deleting the scanned image failed: ${error.message}', name: 'scan', level: 1000);
      return;
    }
    // image_picker copies every picked image into a folder of its own in the app's cache, named
    // by a UUID, and leaves the folder behind.
    final folder = file.parent;
    if (!_pickerFolderName.hasMatch(folder.path.split(Platform.pathSeparator).last)) return;
    try {
      // Not recursive: fails instead of deleting anything else that is in the folder.
      await folder.delete();
    } on FileSystemException catch (error) {
      developer.log('Deleting the folder of the picked image failed: ${error.message}', name: 'scan', level: 900);
    }
  }

  static final _pickerFolderName = RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$');

  static Future<void> _close(TextRecognizer recognizer) async {
    try {
      await recognizer.close();
    } on PlatformException catch (error) {
      developer.log('Closing the text recognizer failed: ${error.code}', name: 'scan', level: 900);
    }
  }
}
