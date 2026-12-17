import 'dart:async';

import 'package:damage_engine/damage_engine.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/launch_reveal.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/hud_theme.dart';
import '../../core/util/haptics.dart';
import '../../core/widgets/hud_app_bar.dart';
import '../builds/build_bar.dart';
import '../modifiers/modifiers_sheet.dart';
import '../scan/scan_stats_button.dart';
import '../timeline/dps_timeline_view.dart';
import 'calculator_columns.dart';
import 'display_names.dart';
import 'state/calculator_store.dart';
import 'widgets/gun_picker.dart';
import 'widgets/hero_readout.dart';
import 'widgets/input_group_section.dart';
import 'widgets/keyboard_accessory.dart';
import 'widgets/restore_notice_banner.dart';
import 'widgets/result_panels.dart';
import 'widgets/target_selector.dart';
import 'widgets/weapon_class_picker.dart';

class CalculatorScreen extends ConsumerStatefulWidget {
  const CalculatorScreen({super.key});

  @override
  ConsumerState<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends ConsumerState<CalculatorScreen> with WidgetsBindingObserver {
  late final Map<InputField, FocusNode> _focusNodes = {
    for (final field in InputGroup.displayOrder)
      field: FocusNode(debugLabel: field.rawValue)..addListener(_updateFocusedField),
  };
  final _focusedField = ValueNotifier<InputField?>(null);

  // The input groups move between the single column and the inputs column; their keys carry the
  // typed text and the reveal state along.
  final _inputGroupKeys = {for (final group in InputGroup.values) group: GlobalKey(debugLabel: group.name)};

  /// The window's bottom inset, not this screen's: the shell's scaffold takes the keyboard out of
  /// the insets it passes down.
  double _keyboardInset = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    for (final node in _focusNodes.values) {
      node.dispose();
    }
    _focusedField.dispose();
    super.dispose();
  }

  FocusNode _focusNode(InputField field) =>
      _focusNodes[field] ?? (throw StateError('No focus node for ${field.rawValue}'));

  void _updateFocusedField() {
    _focusedField.value = InputGroup.displayOrder.where((field) => _focusNode(field).hasFocus).firstOrNull;
  }

  /// The field `offset` places from the focused one in screen order, if there is one.
  InputField? _neighbour(int offset) {
    final current = _focusedField.value;
    if (current == null) return null;
    final index = InputGroup.displayOrder.indexOf(current) + offset;
    if (index < 0 || index >= InputGroup.displayOrder.length) return null;
    return InputGroup.displayOrder[index];
  }

  VoidCallback? _focusing(InputField? field) => field == null ? null : () => _focusNode(field).requestFocus();

  void _endEditing() => FocusManager.instance.primaryFocus?.unfocus();

  /// Android's Back gesture hides the keyboard but leaves the field focused. Editing ends with the
  /// keyboard, so the accessory bar and the live DPS pill leave with it, as on iOS.
  @override
  void didChangeMetrics() {
    final keyboardInset = View.of(context).viewInsets.bottom;
    final keyboardClosed = _keyboardInset > 0 && keyboardInset == 0;
    _keyboardInset = keyboardInset;
    if (!keyboardClosed) return;
    if (_focusedField.value case final field?) _focusNode(field).unfocus();
  }

  void _editingCompleted(InputField field) {
    final index = InputGroup.displayOrder.indexOf(field);
    if (index + 1 < InputGroup.displayOrder.length) {
      _focusNode(InputGroup.displayOrder[index + 1]).requestFocus();
    } else {
      _endEditing();
    }
  }

  Future<void> _confirmReset() async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.resetAllInputsAndModifiers),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.cancel)),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
            child: Text(l10n.reset),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    ref.read(calculatorStoreProvider.notifier).reset();
    unawaited(successHaptic());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final modifierCount = ref.watch(calculatorStoreProvider.select((state) => state.selections.length));
    final isRevealed = ref.watch(launchRevealProvider);
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: HudAppBar(
        title: l10n.dpsCalculator,
        leading: IconButton(
          key: const ValueKey('resetInputs'),
          onPressed: () => unawaited(_confirmReset()),
          tooltip: l10n.reset,
          icon: const Icon(Icons.replay),
        ),
        actions: [
          IconButton(
            key: const ValueKey('openModifiers'),
            onPressed: () => unawaited(showModifiersSheet(context)),
            tooltip: l10n.modifiers,
            icon: Badge(
              isLabelVisible: modifierCount > 0,
              label: Text('$modifierCount'),
              child: const Icon(Icons.tune),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              Expanded(child: LayoutBuilder(builder: _columns)),
              ValueListenableBuilder(
                valueListenable: _focusedField,
                builder: (context, focused, _) => focused == null
                    ? const SizedBox.shrink()
                    : KeyboardAccessoryBar(
                        onPrevious: _focusing(_neighbour(-1)),
                        onNext: _focusing(_neighbour(1)),
                        onDone: _endEditing,
                      ),
              ),
            ],
          ),
          // Like iOS, a tap anywhere during the launch showcase ends it.
          if (!isRevealed)
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: ref.read(launchRevealProvider.notifier).reveal,
              ),
            ),
        ],
      ),
    );
  }

  /// One column, or results beside inputs, worked out from the [LayoutBuilder]'s constraints on
  /// every layout rather than kept in state. The results column stays the same element in both
  /// layouts, so rotating or unfolding keeps its scroll position; only the inputs move to a column
  /// of their own.
  Widget _columns(BuildContext context, BoxConstraints constraints) {
    final columns = CalculatorColumns.resolve(
      window: MediaQuery.sizeOf(context),
      geometry: PaneGeometry.of(context, constraints),
    );
    final insets = MediaQuery.paddingOf(context);
    final isRightToLeft = Directionality.of(context) == TextDirection.rtl;
    final leadingInset = isRightToLeft ? insets.right : insets.left;
    final trailingInset = isRightToLeft ? insets.left : insets.right;
    final inputs = [
      for (final (index, group) in InputGroup.values.indexed)
        RevealOnLaunch(
          key: _inputGroupKeys[group],
          order: 6 + index,
          child: InputGroupSection(
            group: group,
            focusNodeFor: _focusNode,
            onEditingComplete: _editingCompleted,
            header: group == InputGroup.weapon
                ? const [ScanStatsButton(), GunPickerRow(), WeaponClassPicker()]
                : const [],
          ),
        ),
    ];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: columns?.resultsWidth ?? constraints.maxWidth,
          child: _ScrollingColumn(
            key: const ValueKey('resultsColumn'),
            leadingInset: leadingInset,
            trailingInset: columns == null ? trailingInset : 0,
            maxContentWidth: Hud.readableWidth,
            focusedField: columns == null ? _focusedField : null,
            children: [const _Results(), if (columns == null) ...inputs],
          ),
        ),
        if (columns != null) ...[
          SizedBox(width: columns.gap),
          Expanded(
            child: _ScrollingColumn(
              key: const ValueKey('inputsColumn'),
              leadingInset: 0,
              trailingInset: trailingInset,
              maxContentWidth: double.infinity,
              focusedField: _focusedField,
              children: inputs,
            ),
          ),
        ],
      ],
    );
  }
}

/// A scrolling column of panels with the live DPS pill below it while [focusedField] holds a field.
class _ScrollingColumn extends StatelessWidget {
  const _ScrollingColumn({
    required this.leadingInset,
    required this.trailingInset,
    required this.maxContentWidth,
    required this.focusedField,
    required this.children,
    super.key,
  });

  /// Safe-area insets on the sides where the column touches the window edge.
  final double leadingInset;
  final double trailingInset;
  final double maxContentWidth;

  /// `null` in a column without inputs, which shows no pill.
  final ValueListenable<InputField?>? focusedField;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final focusedField = this.focusedField;
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsetsDirectional.only(start: leadingInset, end: trailingInset),
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxContentWidth),
                child: Padding(
                  padding: const EdgeInsets.all(Spacing.m),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: Spacing.m,
                    children: children,
                  ),
                ),
              ),
            ),
          ),
        ),
        if (focusedField != null)
          ValueListenableBuilder(
            valueListenable: focusedField,
            builder: (context, field, _) => field == null ? const SizedBox.shrink() : const LiveDpsPill(),
          ),
      ],
    );
  }
}

enum _ResultPanel { buildBar, restoreNotice, hero, targets, shots, breakdown, timeline, matrix }

/// Everything above the inputs, in iOS's order. The panels that need a report hide while the
/// inputs are invalid.
class _Results extends ConsumerWidget {
  const _Results();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(calculatorStoreProvider);
    final notice = state.restoreNotice;
    final report = state.report;
    final target = state.selectedTarget;
    // Keyed so a panel that comes or goes (the notice, the report panels) leaves the state of the
    // others alone.
    RevealOnLaunch panel(_ResultPanel id, int order, Widget child) =>
        RevealOnLaunch(key: ValueKey(id), order: order, child: child);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Spacing.m,
      children: [
        panel(_ResultPanel.buildBar, 0, const BuildBar()),
        if (notice != null)
          panel(
            _ResultPanel.restoreNotice,
            0,
            RestoreNoticeBanner(
              notice: notice,
              onDismiss: ref.read(calculatorStoreProvider.notifier).dismissRestoreNotice,
            ),
          ),
        panel(_ResultPanel.hero, 0, const HeroReadout()),
        panel(_ResultPanel.targets, 1, const TargetSelector()),
        if (report != null) ...[
          panel(
            _ResultPanel.shots,
            2,
            ShotBreakdownPanel(
              result: report[target],
              magazineSize: report.effectiveMagazineSize,
              timeToEmptySeconds: report.timeToEmptySeconds,
            ),
          ),
          panel(
            _ResultPanel.breakdown,
            3,
            DamageBreakdownPanel(steps: report.breakdown(target), averageHit: report[target].averageHit),
          ),
          panel(_ResultPanel.timeline, 4, const DpsTimelineView()),
          panel(_ResultPanel.matrix, 5, TargetMatrixPanel(report: report)),
        ],
      ],
    );
  }
}
