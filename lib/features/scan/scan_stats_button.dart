import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/l10n.dart';
import '../../core/theme/hud_theme.dart';
import '../../core/widgets/hud.dart';
import 'scan_stats_sheet.dart';
import 'stats_camera_screen.dart';

/// The "Scan stats" chip of the Weapon group.
class ScanStatsButton extends ConsumerWidget {
  const ScanStatsButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return MergeSemantics(
      child: Semantics(
        identifier: 'scanStats',
        child: HudChip(
          title: l10n.scanStats,
          subtitle: ref.watch(offersCameraProvider) ? l10n.fromAScreenshotOrTheCamera : l10n.fromAScreenshot,
          icon: Icons.document_scanner_outlined,
          accent: Hud.orange,
          isSelected: false,
          onPressed: () => unawaited(showScanStatsSheet(context)),
        ),
      ),
    );
  }
}
