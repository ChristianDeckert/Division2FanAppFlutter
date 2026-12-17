import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/shell/app_shell.dart';
import '../../features/calculator/calculator_screen.dart';
import '../../features/intel/intel_screen.dart';
import '../../features/map/map_screen.dart';

abstract final class Routes {
  static const calculator = '/calculator';
  static const map = '/map';
  static const intel = '/intel';
}

/// One branch per tab, so every tab keeps its scroll position and state when switching.
final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: Routes.calculator,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: Routes.calculator, builder: (context, state) => const CalculatorScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: Routes.map, builder: (context, state) => const MapScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: Routes.intel, builder: (context, state) => const IntelScreen()),
          ]),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
