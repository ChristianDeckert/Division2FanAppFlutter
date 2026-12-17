import 'dart:async';

import 'package:damage_engine/damage_engine.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/l10n.dart';
import '../../core/theme/hud_theme.dart';
import '../../core/widgets/hud.dart';
import '../../core/widgets/sheet.dart';
import '../calculator/display_names.dart';
import '../calculator/state/calculator_store.dart';
import 'modifier_row.dart';

/// The Modifiers sheet: talents, gear sets, exotics and the model options. Opens at half height
/// and can be dragged to full height, like iOS's medium and large detents.
Future<void> showModifiersSheet(BuildContext context) async {
  final container = ProviderScope.containerOf(context, listen: false);
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    // Covers the tab bar, as the iOS sheet does.
    useRootNavigator: true,
    backgroundColor: Hud.panel,
    clipBehavior: Clip.antiAlias,
    builder: (context) => const _ModifiersSheet(),
  );
  container.read(calculatorStoreProvider.notifier).dismissSlotReplacements();
}

class _ModifiersSheet extends ConsumerStatefulWidget {
  const _ModifiersSheet();

  @override
  ConsumerState<_ModifiersSheet> createState() => _ModifiersSheetState();
}

class _ModifiersSheetState extends ConsumerState<_ModifiersSheet> {
  static const _mediumSize = 0.5;

  final _sheetController = DraggableScrollableController();
  final _searchController = TextEditingController();
  final _searchFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _searchFocus.addListener(_expandWhileSearching);
  }

  @override
  void dispose() {
    _searchFocus
      ..removeListener(_expandWhileSearching)
      ..dispose();
    _searchController.dispose();
    _sheetController.dispose();
    super.dispose();
  }

  /// At half height the keyboard would cover the results, so searching opens the sheet fully.
  void _expandWhileSearching() {
    if (!_searchFocus.hasFocus || !_sheetController.isAttached) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _sheetController.jumpTo(1);
    } else {
      unawaited(_sheetController.animateTo(1, duration: const Duration(milliseconds: 250), curve: Curves.easeOut));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = ref.watch(calculatorStoreProvider);
    ref.listen(calculatorStoreProvider.select((state) => state.slotReplacements), (_, replacements) {
      final view = View.of(context);
      final textDirection = Directionality.of(context);
      for (final replacement in replacements) {
        unawaited(SemanticsService.sendAnnouncement(view, replacement.message(context.l10n), textDirection));
      }
    });

    final query = _searchController.text.trim();
    final isSearching = query.isNotEmpty;
    final foldedQuery = _folded(query);
    final matching = isSearching
        ? [
            for (final modifier in state.catalog.modifiers)
              if (_folded(modifier.name).contains(foldedQuery) || _folded(modifier.summary).contains(foldedQuery))
                modifier,
          ]
        : state.catalog.modifiers;
    final active = [
      for (final modifier in matching)
        if (state.isActive(modifier)) modifier,
    ];
    final groups = [
      for (final kind in ModifierDefinitionKind.values)
        (
          kind: kind,
          modifiers: [
            for (final modifier in matching)
              if (modifier.kind == kind && !state.isActive(modifier) && modifier.applies(to: state.input.weaponClass))
                modifier,
          ],
        ),
    ];
    final hasBanner = state.slotReplacements.isNotEmpty;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: DraggableScrollableSheet(
        controller: _sheetController,
        expand: false,
        initialChildSize: _mediumSize,
        minChildSize: _mediumSize / 2,
        snap: true,
        snapSizes: const [_mediumSize],
        builder: (context, scrollController) => Column(
          children: [
            Expanded(
              child: CustomScrollView(
                controller: scrollController,
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  PinnedHeaderSliver(
                    child: _SheetHeader(
                      searchController: _searchController,
                      searchFocus: _searchFocus,
                      onSearchChanged: () => setState(() {}),
                      canClear: state.selections.isNotEmpty,
                    ),
                  ),
                  // Hidden while searching: on small screens the tall settings would push the
                  // results behind the keyboard and search field.
                  if (!isSearching)
                    _section(
                      title: l10n.model,
                      background: _rowBackground,
                      rows: const [_OverdriveRow(), _SeparateTotalWeaponDamageRow()],
                    ),
                  if (active.isNotEmpty)
                    _section(
                      title: l10n.active,
                      background: _activeRowBackground,
                      rows: [
                        for (final modifier in active) ModifierRow(key: ValueKey(modifier.id), modifier: modifier),
                      ],
                    ),
                  for (final group in groups)
                    if (group.modifiers.isNotEmpty)
                      _section(
                        title: group.kind.title(l10n),
                        background: _rowBackground,
                        rows: [
                          for (final modifier in group.modifiers)
                            ModifierRow(key: ValueKey(modifier.id), modifier: modifier),
                        ],
                      ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        _textInset,
                        Spacing.m,
                        _textInset,
                        Spacing.m + (hasBanner ? 0 : MediaQuery.paddingOf(context).bottom),
                      ),
                      child: _Footer(catalog: state.catalog),
                    ),
                  ),
                ],
              ),
            ),
            if (hasBanner)
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(Spacing.m, Spacing.xs, Spacing.m, Spacing.xs),
                  child: _SlotReplacementBanner(
                    replacements: state.slotReplacements,
                    onDismiss: ref.read(calculatorStoreProvider.notifier).dismissSlotReplacements,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  static final _rowBackground = Colors.white.withValues(alpha: 0.06);
  static final _activeRowBackground = Hud.orange.withValues(alpha: 0.14);
  static const _rowRadius = 20.0;

  /// Headers and the footer line up with the text inside the rows.
  static const _textInset = Spacing.m * 2;

  /// A titled, rounded group of rows, like a section of an inset grouped iOS list. Rows are built
  /// lazily, so only the visible ones work out their DPS change.
  static Widget _section({required String title, required Color background, required List<Widget> rows}) =>
      SliverMainAxisGroup(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(_textInset, Spacing.l, _textInset, Spacing.xs),
              child: SheetSectionHeader(title),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: Spacing.m),
            sliver: DecoratedSliver(
              decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(_rowRadius)),
              sliver: SliverList.separated(
                itemCount: rows.length,
                // Keeps the ink of the first and last row inside the rounded corners.
                itemBuilder: (context, index) => index > 0 && index < rows.length - 1
                    ? rows[index]
                    : ClipRRect(
                        borderRadius: BorderRadius.vertical(
                          top: index == 0 ? const Radius.circular(_rowRadius) : Radius.zero,
                          bottom: index == rows.length - 1 ? const Radius.circular(_rowRadius) : Radius.zero,
                        ),
                        child: rows[index],
                      ),
                separatorBuilder: (context, index) => Divider(
                  height: 1,
                  thickness: 0.5,
                  indent: Spacing.m,
                  endIndent: Spacing.m,
                  color: Colors.white.withValues(alpha: 0.12),
                ),
              ),
            ),
          ),
        ],
      );

  /// Case- and accent-insensitive like Foundation's `localizedStandardContains`.
  static String _folded(String text) {
    final lowered = text.toLowerCase();
    final buffer = StringBuffer();
    for (final rune in lowered.runes) {
      final character = String.fromCharCode(rune);
      buffer.write(_accentFolding[character] ?? character);
    }
    return buffer.toString();
  }

  static const _accentFolding = {
    'à': 'a', 'á': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', 'å': 'a', //
    'ç': 'c', 'è': 'e', 'é': 'e', 'ê': 'e', 'ë': 'e', //
    'ì': 'i', 'í': 'i', 'î': 'i', 'ï': 'i', 'ñ': 'n', //
    'ò': 'o', 'ó': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o', 'ø': 'o', //
    'ù': 'u', 'ú': 'u', 'û': 'u', 'ü': 'u', 'ý': 'y', 'ÿ': 'y', 'ß': 'ss',
  };
}

/// Drag handle, the "Clear all" / "Modifiers" / "Done" bar and the search field. Part of the
/// scroll view, so dragging it also resizes the sheet.
class _SheetHeader extends ConsumerWidget {
  const _SheetHeader({
    required this.searchController,
    required this.searchFocus,
    required this.onSearchChanged,
    required this.canClear,
  });

  final TextEditingController searchController;
  final FocusNode searchFocus;
  final VoidCallback onSearchChanged;
  final bool canClear;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return ColoredBox(
      color: Hud.panel,
      child: Column(
        children: [
          ExcludeSemantics(
            child: Container(
              width: 36,
              height: 5,
              margin: const EdgeInsets.only(top: Spacing.xs, bottom: Spacing.xxs),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2.5),
              ),
            ),
          ),
          SheetBar(
            title: l10n.modifiers,
            cancel: SheetBarAction(
              label: l10n.clearAll,
              onPressed: canClear
                  ? () {
                      unawaited(HapticFeedback.lightImpact());
                      ref.read(calculatorStoreProvider.notifier).clearModifiers();
                    }
                  : null,
            ),
            confirm: SheetBarAction(label: l10n.done, isProminent: true, onPressed: () => Navigator.of(context).pop()),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(Spacing.m, Spacing.xxs, Spacing.m, Spacing.xs),
            child: ListenableBuilder(
              listenable: searchController,
              builder: (context, _) => TextField(
                controller: searchController,
                focusNode: searchFocus,
                onChanged: (_) => onSearchChanged(),
                textInputAction: TextInputAction.search,
                cursorColor: Hud.orange,
                style: TextStyle(fontSize: 17, color: Hud.textPrimary),
                decoration: InputDecoration(
                  hintText: l10n.talentsGearSetsExotics,
                  hintStyle: TextStyle(color: Hud.textSecondary),
                  prefixIcon: Icon(Icons.search, color: Hud.textSecondary),
                  suffixIcon: searchController.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: MaterialLocalizations.of(context).clearButtonTooltip,
                          icon: Icon(Icons.cancel, color: Hud.textSecondary),
                          onPressed: () {
                            searchController.clear();
                            onSearchChanged();
                          },
                        ),
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.1),
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(Hud.chipRadius),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OverdriveRow extends ConsumerWidget {
  const _OverdriveRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final options = ref.watch(calculatorStoreProvider.select((state) => state.options));
    final overdrive = options.overdrive;
    return Material(
      type: MaterialType.transparency,
      child: MergeSemantics(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Spacing.m, Spacing.s, Spacing.m, Spacing.xs),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _TitleAndCaption(title: l10n.overdriveEvent, caption: overdrive.summary(l10n)),
              PopupMenuButton<OverdriveEvent>(
                // Empty leaves the tooltip out: null would add "Show menu", and the row title
                // above already names the button in the merged node.
                tooltip: '',
                initialValue: overdrive,
                color: Hud.panel,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(Hud.chipRadius),
                  side: BorderSide(color: Hud.hairline),
                ),
                onSelected: (event) {
                  if (event == overdrive) return;
                  ref.read(calculatorStoreProvider.notifier).setOptions(options.copyWith(overdrive: event));
                },
                itemBuilder: (context) => [
                  for (final event in OverdriveEvent.values)
                    CheckedPopupMenuItem(
                      value: event,
                      checked: event == overdrive,
                      child: Text(event.title(l10n), style: HudText.body.copyWith(color: Hud.textPrimary)),
                    ),
                ],
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(overdrive.title(l10n), style: HudText.body.copyWith(color: Hud.orange)),
                      ),
                      const SizedBox(width: Spacing.xxs),
                      Icon(Icons.unfold_more, color: Hud.orange, size: 20),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SeparateTotalWeaponDamageRow extends ConsumerWidget {
  const _SeparateTotalWeaponDamageRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final options = ref.watch(calculatorStoreProvider.select((state) => state.options));
    final isOn = options.totalWeaponDamageIsSeparateMultiplier;
    void set(bool value) => ref
        .read(calculatorStoreProvider.notifier)
        .setOptions(options.copyWith(totalWeaponDamageIsSeparateMultiplier: value));
    return Material(
      type: MaterialType.transparency,
      child: MergeSemantics(
        child: InkWell(
          onTap: () => set(!isOn),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Spacing.m, vertical: Spacing.s),
            child: Row(
              children: [
                Expanded(
                  child: _TitleAndCaption(
                    title: l10n.totalWeaponDamageAsItsOwnMultiplier,
                    caption: l10n.mostCommunitySourcesSayYesSomeCalculators,
                  ),
                ),
                const SizedBox(width: Spacing.s),
                Switch(value: isOn, onChanged: set),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TitleAndCaption extends StatelessWidget {
  const _TitleAndCaption({required this.title, required this.caption});

  final String title;
  final String caption;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: HudText.body.copyWith(color: Hud.textPrimary)),
      const SizedBox(height: Spacing.xxs),
      Text(caption, style: modifierFootnote.copyWith(color: Hud.textSecondary)),
    ],
  );
}

/// Says which modifier the last switch turned off and which gear slot they share.
class _SlotReplacementBanner extends StatelessWidget {
  const _SlotReplacementBanner({required this.replacements, required this.onDismiss});

  final List<SlotReplacement> replacements;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return HudPanel(
      padding: Spacing.s,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: Spacing.xs),
            child: ExcludeSemantics(child: Icon(Icons.swap_horiz, color: Hud.orange)),
          ),
          const SizedBox(width: Spacing.s),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: Spacing.xs),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (index, replacement) in replacements.indexed) ...[
                    if (index > 0) const SizedBox(height: Spacing.xxs),
                    Text(replacement.message(l10n), style: HudText.label.copyWith(color: Hud.textPrimary)),
                  ],
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: l10n.dismiss,
            onPressed: onDismiss,
            icon: Icon(Icons.close, color: Hud.orange),
          ),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.catalog});

  final ModifierCatalog catalog;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final style = modifierFootnote.copyWith(color: Hud.textSecondary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.onlyEffectsThatAreNotAlreadyPart, style: style),
        const SizedBox(height: Spacing.xs),
        Text(l10n.dataValueValue(catalog.gameVersion, catalog.dataDate), style: style),
      ],
    );
  }
}
