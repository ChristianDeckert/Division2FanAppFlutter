import 'package:damage_engine/damage_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/hud_theme.dart';
import '../../../core/widgets/hud.dart';
import '../display_names.dart';
import 'stat_input_row.dart';

/// A section header and a panel with the group's input rows, after optional [header] rows.
class InputGroupSection extends StatelessWidget {
  const InputGroupSection({
    required this.group,
    required this.focusNodeFor,
    required this.onEditingComplete,
    this.header = const [],
    super.key,
  });

  final InputGroup group;
  final FocusNode Function(InputField field) focusNodeFor;

  /// The keyboard's action key in [field]: on to the next field, or done after the last one.
  final void Function(InputField field) onEditingComplete;
  final List<Widget> header;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Spacing.xs,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: Spacing.xs),
            child: HudSectionHeader(group.title(context.l10n)),
          ),
          HudPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: Spacing.s,
              children: [
                ...header,
                for (final field in group.fields)
                  StatInputRow(
                    field: field,
                    focusNode: focusNodeFor(field),
                    textInputAction:
                        field == InputGroup.displayOrder.last ? TextInputAction.done : TextInputAction.next,
                    onEditingComplete: () => onEditingComplete(field),
                  ),
              ],
            ),
          ),
        ],
      );
}
