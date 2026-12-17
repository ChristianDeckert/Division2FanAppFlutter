import 'package:flutter/services.dart';

/// iOS's `.sensoryFeedback(.success)`: after reset, import and applying a scan.
Future<void> successHaptic() => HapticFeedback.successNotification();
