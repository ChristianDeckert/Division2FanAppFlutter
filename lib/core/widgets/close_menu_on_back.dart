import 'package:material_ui/material_ui.dart';

/// Flutter's `MenuAnchor` ignores the system Back gesture, so Back with a menu open would leave
/// the screen (or the app) behind the menu. Wrap the anchor's button in its builder, which
/// rebuilds when the menu opens and closes: while the menu is open, Back closes it instead.
class CloseMenuOnBack extends StatelessWidget {
  const CloseMenuOnBack({required this.controller, required this.child, super.key});

  final MenuController controller;
  final Widget child;

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !controller.isOpen,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) controller.close();
        },
        child: child,
      );
}
