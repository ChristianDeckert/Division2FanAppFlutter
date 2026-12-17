import 'dart:async';
import 'dart:developer' as developer;

import 'package:collection/collection.dart';
import 'package:damage_engine/damage_engine.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/hud_theme.dart';
import '../../../core/util/haptics.dart';
import '../../../core/util/number_format.dart';
import '../../../core/widgets/sheet.dart';
import '../../calculator/display_names.dart';
import '../../calculator/state/calculator_store.dart';
import '../build_display_names.dart';
import '../chip_background.dart';
import '../import_display_names.dart';
import '../model/build.dart';
import 'build_import.dart';

/// Reads a pasted or opened link, shows what it holds and imports one build into a chosen slot.
/// Nothing changes until Import is tapped. [link] is a share link or djtickle link to read right
/// away; `null` asks for one to be pasted. [onImported] runs after a build was imported.
Future<void> showBuildImportSheet(BuildContext context, {String? link, VoidCallback? onImported}) {
  // Like SwiftUI's `sheet(item:)`, a new request (a link opened while the sheet is up) replaces
  // the open sheet instead of stacking a second one on top.
  final open = _openImportSheet;
  if (open != null && open.isActive) open.navigator?.removeRoute(open);
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Hud.panel,
    builder: (context) => _BuildImportSheet(link: link, onImported: onImported),
  );
}

ModalRoute<Object?>? _openImportSheet;

sealed class _ParseResult {
  const _ParseResult();
}

final class _Parsed extends _ParseResult {
  const _Parsed(this.buildImport);

  final BuildImport buildImport;
}

final class _Failed extends _ParseResult {
  const _Failed(this.error);

  final BuildImportError error;
}

class _BuildImportSheet extends ConsumerStatefulWidget {
  const _BuildImportSheet({required this.link, required this.onImported});

  final String? link;
  final VoidCallback? onImported;

  @override
  ConsumerState<_BuildImportSheet> createState() => _BuildImportSheetState();
}

class _BuildImportSheetState extends ConsumerState<_BuildImportSheet> {
  late final TextEditingController _link = TextEditingController(text: widget.link ?? '');
  late final AppLifecycleListener _lifecycle;
  ModalRoute<Object?>? _route;
  String? _parsedText;
  _ParseResult? _parsed;
  String? _candidateID;
  BuildSlot? _targetSlot;
  bool _canPaste = false;

  BuildImport? get _buildImport => switch (_parsed) {
        _Parsed(:final buildImport) => buildImport,
        _ => null,
      };

  ImportCandidate? get _candidate =>
      _buildImport?.candidates.firstWhereOrNull((candidate) => candidate.id == _candidateID);

  @override
  void initState() {
    super.initState();
    _link.addListener(_linkChanged);
    // iOS's PasteButton is only enabled while the clipboard holds text, which may change while
    // the player is in another app.
    _lifecycle = AppLifecycleListener(onResume: _checkClipboard);
    unawaited(_checkClipboard());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _route ??= ModalRoute.of(context);
    _openImportSheet = _route;
    if (_parsedText == null) _parse();
  }

  @override
  void dispose() {
    if (identical(_openImportSheet, _route)) _openImportSheet = null;
    _lifecycle.dispose();
    _link.dispose();
    super.dispose();
  }

  void _linkChanged() {
    if (_link.text == _parsedText) return;
    setState(_parse);
  }

  void _parse() {
    _parsedText = _link.text;
    final text = _link.text.trim();
    if (text.isEmpty) {
      _parsed = null;
      return;
    }
    final state = ref.read(calculatorStoreProvider);
    final importer = BuildImporter(catalog: state.catalog, weapons: state.weapons, locale: context.l10n.localeName);
    try {
      final buildImport = importer.parse(text);
      _parsed = _Parsed(buildImport);
      if (!buildImport.candidates.any((candidate) => candidate.id == _candidateID)) {
        _candidateID = buildImport.candidates.firstOrNull?.id;
      }
      _targetSlot ??= state.firstEmptySlot;
    } on BuildImportError catch (error) {
      developer.log('Link could not be imported: ${error.name}', name: 'import', level: 1000);
      _parsed = _Failed(error);
    }
  }

  Future<void> _checkClipboard() async {
    final bool hasText;
    try {
      hasText = await Clipboard.hasStrings();
    } on PlatformException catch (error) {
      developer.log('The clipboard could not be checked: $error', name: 'import', level: 1000);
      if (mounted) setState(() => _canPaste = false);
      return;
    }
    if (mounted) setState(() => _canPaste = hasText);
  }

  Future<void> _paste() async {
    final String? text;
    try {
      text = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
    } on PlatformException catch (error) {
      developer.log('The clipboard could not be read: $error', name: 'import', level: 1000);
      if (mounted) setState(() => _canPaste = false);
      return;
    }
    if (!mounted) return;
    if (text == null || text.isEmpty) {
      developer.log('The clipboard holds no text to paste', name: 'import', level: 1000);
      setState(() => _canPaste = false);
      return;
    }
    _link.text = text;
  }

  void _import() {
    final candidate = _candidate;
    final targetSlot = _targetSlot;
    if (candidate == null || targetSlot == null) return;
    ref.read(calculatorStoreProvider.notifier).importBuild(candidate.build, into: targetSlot);
    unawaited(successHaptic());
    widget.onImported?.call();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = ref.watch(calculatorStoreProvider);
    final buildImport = _buildImport;
    final candidate = _candidate;
    final mediaQuery = MediaQuery.of(context);
    return Column(
      children: [
        SheetBar(
          title: l10n.importBuild,
          cancel: SheetBarAction(
            label: l10n.cancel,
            identifier: 'cancelImport',
            onPressed: () => Navigator.of(context).pop(),
          ),
          confirm: SheetBarAction(
            label: l10n.import,
            isProminent: true,
            identifier: 'confirmImport',
            onPressed: candidate == null || _targetSlot == null ? null : _import,
          ),
        ),
        Expanded(
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.only(
              bottom: mediaQuery.viewInsets.bottom + mediaQuery.viewPadding.bottom + Spacing.m,
            ),
            children: [
              _linkSection(l10n),
              if (_parsed case _Failed(:final error))
                SheetSection(
                  children: [
                    SheetRow(
                      child: MergeSemantics(
                        child: Semantics(identifier: 'importError', child: SheetWarning(error.message(l10n))),
                      ),
                    ),
                  ],
                ),
              if (buildImport != null && candidate != null) ...[
                if (buildImport.candidates.length > 1) _candidatePicker(buildImport, l10n),
                _ImportSummary(candidate: candidate, source: buildImport.source, state: state),
                ..._noteSections(candidate.notes, l10n),
                _slotSection(state, l10n),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _linkSection(AppLocalizations l10n) => SheetSection(
        header: l10n.link,
        footer: l10n.acceptsDpsCalculatorShareLinksAndDjtickle,
        children: [
          SheetRow(
            child: MergeSemantics(
              child: Semantics(
                identifier: 'importLink',
                label: l10n.link,
                child: TextField(
                  controller: _link,
                  minLines: 1,
                  maxLines: 4,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  enableSuggestions: false,
                  style: TextStyle(fontFamily: 'monospace', fontSize: 13, color: Hud.textPrimary),
                  decoration: InputDecoration(
                    hintText: l10n.pasteALink,
                    hintStyle: TextStyle(fontSize: 13, color: Hud.textSecondary),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
            ),
          ),
          SheetRow(
            child: FilledButton.icon(
              onPressed: _canPaste ? _paste : null,
              icon: const Icon(Icons.content_paste),
              label: Text(MaterialLocalizations.of(context).pasteButtonLabel),
              style: FilledButton.styleFrom(
                backgroundColor: Hud.orange,
                foregroundColor: Colors.black,
                shape: const StadiumBorder(),
              ),
            ),
          ),
        ],
      );

  Widget _candidatePicker(BuildImport buildImport, AppLocalizations l10n) => SheetSection(
        header: l10n.buildsInThisLink,
        children: [
          for (final candidate in buildImport.candidates)
            Semantics(
              button: true,
              selected: candidate.id == _candidateID,
              inMutuallyExclusiveGroup: true,
              child: SheetRow(
                onTap: () => setState(() => _candidateID = candidate.id),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        candidate.title(buildImport.source, l10n),
                        style: HudText.body.copyWith(color: Hud.textPrimary),
                      ),
                    ),
                    if (candidate.id == _candidateID)
                      ExcludeSemantics(child: Icon(Icons.check, color: Hud.orange)),
                  ],
                ),
              ),
            ),
        ],
      );

  List<Widget> _noteSections(List<ImportNote> notes, AppLocalizations l10n) {
    Widget section(String title, Iterable<ImportNote> notes) => SheetSection(
          header: title,
          children: [
            for (final note in notes)
              SheetRow(child: Text(note.message(l10n), style: HudText.label.copyWith(color: Hud.textPrimary))),
          ],
        );
    final notImported = notes.where((note) => note.isNotImported);
    final changed = notes.where((note) => !note.isNotImported);
    return [
      if (notImported.isNotEmpty) section(l10n.notImported, notImported),
      if (changed.isNotEmpty) section(l10n.changedOnImport, changed),
    ];
  }

  Widget _slotSection(CalculatorState state, AppLocalizations l10n) {
    Widget chip(BuildSlot slot) => Expanded(
          child: _SlotChip(
            identifier: 'importSlot-${slot.rawValue}',
            title: slot.title(l10n),
            subtitle: state.isEmpty(slot) ? l10n.empty : state.buildIn(slot).name ?? l10n.unnamed,
            isSelected: _targetSlot == slot,
            onTap: () => setState(() => _targetSlot = slot),
          ),
        );
    final targetSlot = _targetSlot;
    return SheetSection(
      header: l10n.importInto,
      children: [
        SheetRow(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: Spacing.xxs),
            child: Column(
              spacing: Spacing.xs,
              children: [
                Row(spacing: Spacing.xs, children: [chip(BuildSlot.a), chip(BuildSlot.b)]),
                Row(spacing: Spacing.xs, children: [chip(BuildSlot.c), chip(BuildSlot.d)]),
              ],
            ),
          ),
        ),
        if (targetSlot != null && !state.isEmpty(targetSlot))
          SheetRow(child: SheetWarning(l10n.importingReplacesValue(targetSlot.title(l10n)))),
      ],
    );
  }
}

class _SlotChip extends StatelessWidget {
  const _SlotChip({
    required this.identifier,
    required this.title,
    required this.subtitle,
    required this.isSelected,
    required this.onTap,
  });

  final String identifier;
  final String title;
  final String subtitle;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = isSelected ? Colors.black : Hud.textPrimary;
    return MergeSemantics(
      child: Semantics(
        identifier: identifier,
        button: true,
        selected: isSelected,
        inMutuallyExclusiveGroup: true,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(Hud.chipRadius),
            onTap: onTap,
            child: ChipBackground(
              isSelected: isSelected,
              child: Container(
                constraints: const BoxConstraints(minHeight: 52),
                padding: const EdgeInsets.symmetric(horizontal: Spacing.s, vertical: Spacing.xs),
                alignment: AlignmentDirectional.centerStart,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: HudText.label.copyWith(color: foreground)),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: HudText.caption.copyWith(color: foreground),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// What the picked build holds: weapon, the stats that matter, overdrive, modifiers and its
/// sustained DPS against the selected target.
class _ImportSummary extends StatelessWidget {
  const _ImportSummary({required this.candidate, required this.source, required this.state});

  static final _alwaysShown = {
    ...InputGroup.weapon.fields,
    ...InputGroup.crit.fields,
    InputField.accuracy,
    InputField.headshotRate,
  };

  final ImportCandidate candidate;
  final ImportSource source;
  final CalculatorState state;

  /// Fight scenario shares only when they differ from the defaults, which djtickle builds get.
  static bool _isShown(InputField field, DamageInput input) {
    if (_alwaysShown.contains(field)) return true;
    if (InputGroup.bonus.fields.contains(field)) return input[field] != 0;
    return input[field] != DamageInput.example[field];
  }

  static String _modifierText(ActiveModifier modifier) => [
        modifier.definition.name,
        if (modifier.definition.variants.length > 1) modifier.variant.label,
        if (modifier.variant.isStacking) '${modifier.stacks}/${modifier.variant.maxStacks}',
      ].join(' · ');

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final build = candidate.build;
    final input = build.input;
    final gun = input.weaponName;
    final smallValue = HudText.smallValue.copyWith(color: Hud.textPrimary);
    return SheetSection(
      header: candidate.title(source, l10n),
      children: [
        _SummaryRow(title: l10n.weaponClass, value: input.weaponClass.title(l10n)),
        if (gun != null) _SummaryRow(title: l10n.gun, value: gun),
        for (final field in InputGroup.displayOrder)
          if (_isShown(field, input))
            _SummaryRow(title: field.title(l10n), value: field.valueText(input[field], l10n), valueStyle: smallValue),
        if (build.options.overdrive != OverdriveEvent.none)
          _SummaryRow(title: l10n.overdriveEvent, value: build.options.overdrive.title(l10n)),
        for (final modifier in state.catalog.resolve(build.selections).active)
          _SummaryRow(title: l10n.modifier, value: _modifierText(modifier)),
        if (state.evaluate(build) case ReportOutcome(:final report))
          _SummaryRow(
            title: l10n.sustainedDps,
            value: report[state.selectedTarget].sustainedDPS.damageText(l10n.localeName),
            valueStyle: HudText.smallValue.copyWith(color: Hud.orange),
          ),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.title, required this.value, this.valueStyle});

  final String title;
  final String value;
  final TextStyle? valueStyle;

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: SheetRow(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(child: Text(title, style: HudText.label.copyWith(color: Hud.textSecondary))),
              const SizedBox(width: Spacing.xs),
              Flexible(
                child: Text(
                  value,
                  textAlign: TextAlign.end,
                  style: valueStyle ?? HudText.body.copyWith(color: Hud.textPrimary),
                ),
              ),
            ],
          ),
        ),
      );
}
