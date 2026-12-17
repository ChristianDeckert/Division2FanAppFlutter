import 'dart:async';

import 'package:damage_engine/damage_engine.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/hud_theme.dart';
import '../../../core/util/text_scale.dart';
import '../../../core/widgets/hud.dart';
import '../calculator_style.dart';
import '../display_names.dart';
import '../state/calculator_store.dart';

/// The four fixed targets in a 2 × 2 grid and the mixed fight below them.
class TargetSelector extends ConsumerWidget {
  const TargetSelector({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    // Like iOS's `.sensoryFeedback(.selection, trigger:)`: any change of the target, from here, the
    // All targets panel or a reset.
    ref.listen(
      calculatorStoreProvider.select((state) => state.selectedTarget),
      (_, _) => unawaited(HapticFeedback.selectionClick()),
    );
    final selected = ref.watch(calculatorStoreProvider.select((state) => state.selectedTarget));

    Widget chip(Target target) => HudChip(
          title: target.chipTitle(l10n),
          subtitle: target.chipSubtitle(l10n),
          icon: target.icon,
          accent: target.accent,
          isSelected: target == selected,
          onPressed: () => ref.read(calculatorStoreProvider.notifier).setSelectedTarget(target),
        );

    Widget pair(Target leading, Target trailing) => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: Spacing.xs,
          children: [Expanded(child: chip(leading)), Expanded(child: chip(trailing))],
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Spacing.xs,
      children: [
        HudSectionHeader(l10n.target),
        if (context.usesAccessibilityTextSize)
          for (final target in Target.values) chip(target)
        else ...[
          pair(Target.armorInCover, Target.armorOutOfCover),
          pair(Target.healthInCover, Target.healthOutOfCover),
          chip(Target.mixed),
        ],
      ],
    );
  }
}
