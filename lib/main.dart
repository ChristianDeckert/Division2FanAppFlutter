import 'dart:developer' as developer;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'app/game_data.dart';
import 'core/settings/settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);
  final SharedPreferences preferences;
  final GameData gameData;
  try {
    preferences = await SharedPreferences.getInstance();
    gameData = await GameData.load(rootBundle);
  } on Object catch (error, stackTrace) {
    developer.log('Startup failed', name: 'launch', error: error, stackTrace: stackTrace, level: 1200);
    runApp(StartupErrorApp(message: '$error'));
    return;
  }

  runApp(ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(preferences),
      gameDataProvider.overrideWithValue(gameData),
    ],
    child: const DpsCalculatorApp(),
  ));
}
