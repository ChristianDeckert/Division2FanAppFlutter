import 'package:collection/collection.dart';
import 'package:damage_engine/damage_engine.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/hud_theme.dart';
import '../../../core/util/numeric_parsing.dart';
import '../display_names.dart';
import '../state/calculator_store.dart';

/// One input: label, numeric field, unit, the problem or (while focused) the hint, and a slider
/// for percentages. The text stays as typed while it parses to the stored value.
class StatInputRow extends ConsumerStatefulWidget {
  const StatInputRow({
    required this.field,
    required this.focusNode,
    required this.textInputAction,
    required this.onEditingComplete,
    super.key,
  });

  final InputField field;
  final FocusNode focusNode;

  /// The keyboard's action key: next field, or done for the last one.
  final TextInputAction textInputAction;
  final VoidCallback onEditingComplete;

  @override
  ConsumerState<StatInputRow> createState() => _StatInputRowState();
}

class _StatInputRowState extends ConsumerState<StatInputRow> {
  final _controller = TextEditingController();
  String? _locale;
  bool _isUnparseable = false;

  InputField get _field => widget.field;

  double get _storedValue => ref.read(calculatorStoreProvider).input[_field];

  @override
  void initState() {
    super.initState();
    widget.focusNode.addListener(_focusChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = context.l10n.localeName;
    if (locale != _locale) {
      _locale = locale;
      _syncText(_storedValue);
    }
  }

  @override
  void didUpdateWidget(StatInputRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      oldWidget.focusNode.removeListener(_focusChanged);
      widget.focusNode.addListener(_focusChanged);
    }
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_focusChanged);
    _controller.dispose();
    super.dispose();
  }

  double? _parse(String text) => NumericParsing.parse(text, context.l10n.localeName);

  void _focusChanged() {
    setState(() {
      if (!widget.focusNode.hasFocus && _parse(_controller.text) == null) _syncText(_storedValue);
    });
  }

  void _commit(String text) {
    final value = _parse(text);
    if (value == null) {
      setState(() => _isUnparseable = text.isNotEmpty);
      return;
    }
    if (_isUnparseable) setState(() => _isUnparseable = false);
    _store(value);
  }

  void _store(double value) {
    if (_storedValue != value) ref.read(calculatorStoreProvider.notifier).setInputField(_field, value);
  }

  /// Call inside `setState` or before a build.
  void _syncText(double value) {
    final text = NumericParsing.editingText(value, context.l10n.localeName);
    _controller.value = TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
    _isUnparseable = false;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    ref.listen(calculatorStoreProvider.select((state) => state.input[_field]), (_, value) {
      if (_parse(_controller.text) != value) setState(() => _syncText(value));
    });
    final storedProblem = ref.watch(
      calculatorStoreProvider.select((state) => state.issues.firstWhereOrNull((issue) => issue.field == _field)?.problem),
    );
    final value = ref.watch(calculatorStoreProvider.select((state) => state.input[_field]));
    final problem = _isUnparseable ? InputIssueProblem.notANumber : storedProblem;
    final isFocused = widget.focusNode.hasFocus;
    final hint = _field.hint(l10n);
    final sliderRange = _field.sliderRange;

    final borderSide = BorderSide(
      color: problem != null ? Hud.warning : (isFocused ? Hud.orange : Colors.white.withValues(alpha: 0.25)),
      width: isFocused || problem != null ? 2 : 1,
    );
    final border = OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: borderSide);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Spacing.xxs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Spacing.xs,
        children: [
          MergeSemantics(
            child: Row(
              spacing: Spacing.s,
              children: [
                Expanded(child: Text(_field.title(l10n), style: HudText.label.copyWith(color: Hud.textPrimary))),
                SizedBox(
                  width: 120 + 2 * Spacing.s,
                  child: TextField(
                    controller: _controller,
                    focusNode: widget.focusNode,
                    onChanged: _commit,
                    onEditingComplete: widget.onEditingComplete,
                    keyboardType: TextInputType.numberWithOptions(decimal: _field.allowsDecimals),
                    textInputAction: widget.textInputAction,
                    // What iOS's decimal and number pads can type.
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(_field.allowsDecimals ? RegExp('[0-9.,]') : RegExp('[0-9]')),
                    ],
                    textAlign: TextAlign.end,
                    style: HudText.value.copyWith(color: Hud.textPrimary),
                    decoration: InputDecoration(
                      isDense: true,
                      filled: true,
                      fillColor: Colors.black.withValues(alpha: 0.6),
                      hintText: '0',
                      hintStyle: HudText.value.copyWith(color: Hud.textSecondary),
                      contentPadding: const EdgeInsets.symmetric(vertical: Spacing.xs, horizontal: Spacing.s),
                      border: border,
                      enabledBorder: border,
                      focusedBorder: border,
                    ),
                  ),
                ),
                ExcludeSemantics(
                  child: SizedBox(
                    width: 36,
                    child: Text(_field.unit, style: HudText.label.copyWith(color: Hud.textSecondary)),
                  ),
                ),
              ],
            ),
          ),
          if (problem != null)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: Spacing.xs,
              children: [
                Icon(Icons.warning_rounded, color: Hud.warning, size: 16),
                Expanded(
                  child: Text(problem.message(l10n), style: HudText.caption.copyWith(color: Hud.warning)),
                ),
              ],
            )
          else if (isFocused && hint != null)
            Text(hint, style: HudText.caption.copyWith(color: Hud.textSecondary)),
          if (sliderRange != null)
            ExcludeSemantics(
              child: Slider(
                value: value.clamp(sliderRange.lowerBound, sliderRange.upperBound),
                min: sliderRange.lowerBound,
                max: sliderRange.upperBound,
                onChanged: (newValue) => _store(newValue.roundToDouble()),
              ),
            ),
        ],
      ),
    );
  }
}
