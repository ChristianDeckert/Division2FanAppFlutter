import 'package:material_ui/material_ui.dart';

import '../../core/theme/hud_theme.dart';
import '../../core/widgets/hud.dart';

/// The chip look shared with `HudChip`: orange when selected, glass otherwise.
class ChipBackground extends StatelessWidget {
  const ChipBackground({required this.isSelected, required this.child, super.key});

  final bool isSelected;
  final Widget child;

  @override
  Widget build(BuildContext context) => isSelected
      ? DecoratedBox(
          decoration: BoxDecoration(color: Hud.orange, borderRadius: BorderRadius.circular(Hud.chipRadius)),
          child: child,
        )
      : HudGlass(child: child);
}
