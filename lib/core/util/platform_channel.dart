import 'dart:developer' as developer;

import 'package:flutter/services.dart';

const _channel = MethodChannel('com.christiandeckertapps.dpscalculator/platform');

/// Opens this app's page in the system settings, where a denied permission can be allowed again.
/// Returns false when the page couldn't be opened; the failure is logged.
Future<bool> openAppSettings() async {
  try {
    await _channel.invokeMethod<void>('openAppSettings');
    return true;
  } on PlatformException catch (error) {
    developer.log('Opening the app settings failed: $error', name: 'platform', level: 1000);
    return false;
  }
}

/// Whether the device has any camera, from the system's feature list: unlike listing the cameras,
/// this doesn't start the camera stack. Failures are logged and rethrown.
Future<bool> deviceHasCamera() async {
  try {
    final hasCamera = await _channel.invokeMethod<bool>('hasCamera');
    if (hasCamera == null) throw PlatformException(code: 'no_result', message: 'hasCamera returned nothing');
    return hasCamera;
  } on PlatformException catch (error) {
    developer.log('Checking for a camera failed: $error', name: 'platform', level: 1000);
    rethrow;
  }
}
