import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../theme/hud_theme.dart';

/// The tappable title of a collapsible panel ("Why this number", "DPS over time", "All targets").
class DisclosureHeader extends StatelessWidget {
  const DisclosureHeader({
    required this.title,
    required this.isExpanded,
    required this.onChanged,
    super.key,
  });

  final String title;
  final bool isExpanded;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 250);
    return Semantics(
      button: true,
      value: isExpanded ? context.l10n.expanded : context.l10n.collapsed,
      child: InkWell(
        onTap: () => onChanged(!isExpanded),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title.toUpperCase(),
                  style: HudText.headline.copyWith(color: Hud.textPrimary),
                ),
              ),
              AnimatedRotation(
                turns: isExpanded ? 0.5 : 0,
                duration: duration,
                child: Icon(Icons.keyboard_arrow_down, color: Hud.orange),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
