import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/l10n/l10n.dart';
import '../core/router/router.dart';
import '../core/theme/hud_theme.dart';

class DpsCalculatorApp extends ConsumerWidget {
  const DpsCalculatorApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
        onGenerateTitle: (context) => context.l10n.dpsCalculator,
        theme: buildHudTheme(),
        themeMode: ThemeMode.dark,
        darkTheme: buildHudTheme(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: ref.watch(routerProvider),
        debugShowCheckedModeBanner: false,
      );
}

/// Shown instead of the app when the bundled game data can't be read.
class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) => MaterialApp(
        theme: buildHudTheme(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        debugShowCheckedModeBanner: false,
        home: Builder(
          builder: (context) => Scaffold(
            backgroundColor: Colors.black,
            body: SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(Spacing.l),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.warning_rounded, size: 48, color: Hud.warning),
                      const SizedBox(height: Spacing.m),
                      Text(
                        context.l10n.gameDataCouldNotBeLoaded,
                        textAlign: TextAlign.center,
                        style: HudText.title.copyWith(color: Hud.textPrimary),
                      ),
                      const SizedBox(height: Spacing.s),
                      Text(message, textAlign: TextAlign.center, style: HudText.label.copyWith(color: Hud.textSecondary)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}
