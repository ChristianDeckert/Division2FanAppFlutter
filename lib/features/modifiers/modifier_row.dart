import 'dart:async';
import 'dart:math' as math;

import 'package:damage_engine/damage_engine.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/l10n.dart';
import '../../core/theme/hud_theme.dart';
import '../../core/util/list_format.dart';
import '../../core/util/number_format.dart';
import '../calculator/display_names.dart';
import '../calculator/state/calculator_store.dart';

/// iOS's semibold footnote, used for summaries and notes in the Modifiers sheet.
const modifierFootnote = TextStyle(fontSize: 13, fontWeight: FontWeight.w600);

/// One modifier: switch, live DPS change and, once switched on, its variant, stacks and note.
class ModifierRow extends ConsumerWidget {
  const ModifierRow({required this.modifier, super.key});

  final ModifierDefinition modifier;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final state = ref.watch(calculatorStoreProvider);
    final store = ref.read(calculatorStoreProvider.notifier);
    final selection = state.selectionFor(modifier);
    final variant = selection == null ? null : modifier.variant(id: selection.variantID);
    final isActive = selection != null;
    final isApplicable = state.isApplicable(modifier);
    final gain = isApplicable ? state.dpsGain(of: modifier) : null;
    final replaced = isActive ? const <ModifierDefinition>[] : state.modifiersReplaced(byActivating: modifier);
    final secondaryFootnote = modifierFootnote.copyWith(color: Hud.textSecondary);

    void setActive(bool isActive) {
      unawaited(HapticFeedback.lightImpact());
      store.setActive(isActive, modifier);
    }

    return Material(
      type: MaterialType.transparency,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MergeSemantics(
            child: InkWell(
              onTap: () => setActive(!isActive),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Spacing.m, vertical: Spacing.s),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: Spacing.xs,
                            runSpacing: Spacing.xxs,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(modifier.name, style: HudText.body.copyWith(color: Hud.textPrimary)),
                              _BucketBadge(bucket: modifier.primaryBucket),
                              if (modifier.confidence == ModifierDefinitionConfidence.disputed)
                                Text(l10n.disputed.toUpperCase(), style: HudText.caption.copyWith(color: Hud.warning)),
                            ],
                          ),
                          const SizedBox(height: Spacing.xxs),
                          Text(modifier.summary, style: secondaryFootnote),
                          if (!isApplicable) ...[
                            const SizedBox(height: Spacing.xxs),
                            _IconLabel(
                              icon: Icons.warning_rounded,
                              text: l10n.notActiveForValue(state.input.weaponClass.title(l10n)),
                              color: Hud.warning,
                            ),
                          ] else if (gain != null) ...[
                            const SizedBox(height: Spacing.xxs),
                            Text(
                              l10n.valueDps(gain.percentChangeText(l10n.localeName)),
                              style: HudText.smallValue.copyWith(color: isActive ? Hud.orange : Hud.textPrimary),
                            ),
                          ],
                          if (replaced.isNotEmpty) ...[
                            const SizedBox(height: Spacing.xxs),
                            _IconLabel(
                              icon: Icons.swap_horiz,
                              text: l10n.replacesValue([for (final other in replaced) other.name].andList(l10n)),
                              color: Hud.textSecondary,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: Spacing.s),
                    Switch(value: isActive, onChanged: setActive),
                  ],
                ),
              ),
            ),
          ),
          if (selection != null && variant != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(Spacing.m, 0, Spacing.m, Spacing.s),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (modifier.variants.length > 1)
                    _VariantPicker(
                      modifier: modifier,
                      selectedID: selection.variantID,
                      onChanged: (variantID) => store.setVariant(variantID, modifier),
                    ),
                  if (variant.isStacking) ...[
                    if (modifier.variants.length > 1) const SizedBox(height: Spacing.s),
                    _StacksSlider(
                      modifier: modifier,
                      maxStacks: variant.maxStacks,
                      stacks: selection.stacks,
                      onChanged: (stacks) => store.setStacks(stacks, modifier),
                    ),
                  ],
                  if (modifier.note case final note?) ...[
                    if (modifier.variants.length > 1 || variant.isStacking) const SizedBox(height: Spacing.s),
                    Text(note, style: secondaryFootnote),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _IconLabel extends StatelessWidget {
  const _IconLabel({required this.icon, required this.text, required this.color});

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final style = HudText.caption.copyWith(color: color);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: Icon(icon, size: MediaQuery.textScalerOf(context).scale(style.fontSize!), color: color),
        ),
        const SizedBox(width: Spacing.xxs),
        Expanded(child: Text(text, style: style)),
      ],
    );
  }
}

class _BucketBadge extends StatelessWidget {
  const _BucketBadge({required this.bucket});

  final Bucket bucket;

  @override
  Widget build(BuildContext context) => Semantics(
    label: bucket.title(context.l10n),
    excludeSemantics: true,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        border: Border.all(color: Hud.orange, width: 1.5),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(bucket.badge, style: HudText.caption.copyWith(color: Hud.textPrimary)),
    ),
  );
}

/// "Normal"/"Perfect" for talents, "4-piece"/"+ chest"/"+ backpack" for gear sets.
class _VariantPicker extends StatelessWidget {
  const _VariantPicker({required this.modifier, required this.selectedID, required this.onChanged});

  final ModifierDefinition modifier;
  final String selectedID;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Semantics(
    label: context.l10n.variant,
    child: SegmentedButton<String>(
      segments: [for (final variant in modifier.variants) ButtonSegment(value: variant.id, label: Text(variant.label))],
      selected: {selectedID},
      onSelectionChanged: (selected) => onChanged(selected.single),
      showSelectedIcon: false,
      expandedInsets: EdgeInsets.zero,
      // Grey like the iOS segmented control, which ignores the orange tint: orange stays for
      // the switches and the DPS change.
      style: SegmentedButton.styleFrom(
        foregroundColor: Hud.textPrimary,
        backgroundColor: Colors.white.withValues(alpha: 0.06),
        selectedForegroundColor: Hud.textPrimary,
        selectedBackgroundColor: Colors.white.withValues(alpha: 0.28),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
  );
}

class _StacksSlider extends StatelessWidget {
  const _StacksSlider({required this.modifier, required this.maxStacks, required this.stacks, required this.onChanged});

  final ModifierDefinition modifier;
  final int maxStacks;

  /// The saved count, which can exceed `maxStacks` right after a variant change.
  final int stacks;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final shown = math.min(stacks, maxStacks);
    final stackLabel = modifier.stackLabel;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: stackLabel == null
                  ? const SizedBox.shrink()
                  : Text(stackLabel, style: HudText.caption.copyWith(color: Hud.textSecondary)),
            ),
            Text('$shown / $maxStacks', style: HudText.smallValue.copyWith(color: Hud.textPrimary)),
          ],
        ),
        Semantics(
          label: stackLabel ?? modifier.name,
          child: Slider(
            value: shown.toDouble(),
            max: maxStacks.toDouble(),
            divisions: maxStacks,
            semanticFormatterCallback: (value) => '${value.round()} / $maxStacks',
            onChanged: (value) {
              final rounded = value.round();
              if (rounded != stacks) onChanged(rounded);
            },
          ),
        ),
      ],
    );
  }
}
