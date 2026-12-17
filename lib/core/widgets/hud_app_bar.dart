import 'package:material_ui/material_ui.dart';

import '../theme/hud_theme.dart';

/// The opaque dark bar of every tab, so titles never sit on the video. The title shrinks to fit
/// instead of being cut off.
class HudAppBar extends StatelessWidget implements PreferredSizeWidget {
  const HudAppBar({required this.title, this.leading, this.actions, super.key});

  final String title;
  final Widget? leading;
  final List<Widget>? actions;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) => AppBar(
        leading: leading,
        actions: actions,
        title: Semantics(
          header: true,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              title.toUpperCase(),
              maxLines: 1,
              style: HudText.headline.copyWith(color: Hud.textPrimary, letterSpacing: 1),
            ),
          ),
        ),
      );
}
