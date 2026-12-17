import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/hud_theme.dart';
import '../../../core/widgets/hud.dart';
import '../display_names.dart';
import '../state/calculator_store.dart';

/// What restoring the saved builds changed, above the results until it is dismissed.
class RestoreNoticeBanner extends StatelessWidget {
  const RestoreNoticeBanner({required this.notice, required this.onDismiss, super.key});

  final RestoreNotice notice;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return HudPanel(
      padding: Spacing.s,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Spacing.s,
        children: [
          Icon(Icons.warning_rounded, color: Hud.warning),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: Spacing.xxs,
              children: [
                for (final message in notice.messages(l10n))
                  Text(message, style: HudText.label.copyWith(color: Hud.textPrimary)),
              ],
            ),
          ),
          IconButton(
            onPressed: onDismiss,
            tooltip: l10n.dismiss,
            color: Hud.textPrimary,
            constraints: const BoxConstraints.tightFor(width: 48, height: 48),
            padding: EdgeInsets.zero,
            icon: const Icon(Icons.close, weight: 700),
          ),
        ],
      ),
    );
  }
}
