import 'dart:async';

import 'package:damage_engine/damage_engine.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/hud_theme.dart';
import '../../../core/util/list_format.dart';
import '../../../core/util/number_format.dart';
import '../../../core/widgets/hud.dart';
import '../../../core/widgets/sheet.dart';
import '../../media/audio_service.dart';
import '../display_names.dart';
import '../state/calculator_store.dart';

/// The "Gun" row of the Weapon group. Picking a gun fills class, rate of fire, magazine and
/// reload; editing those afterwards keeps the gun but says which values differ from it.
class GunPickerRow extends ConsumerWidget {
  const GunPickerRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final weapon = ref.watch(calculatorStoreProvider.select((state) => state.selectedWeapon));
    final edited = ref.watch(calculatorStoreProvider.select((state) => state.editedWeaponFields));
    final valueStyle = HudText.body.copyWith(color: Hud.orange);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Spacing.xs,
      children: [
        MergeSemantics(
          child: Semantics(
            button: true,
            child: InkWell(
              onTap: () => unawaited(showGunPicker(context)),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Row(
                  spacing: Spacing.xs,
                  children: [
                    Flexible(child: Text(l10n.gun, style: HudText.label.copyWith(color: Hud.textPrimary))),
                    Expanded(
                      child: Wrap(
                        alignment: WrapAlignment.end,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: Spacing.xs,
                        runSpacing: Spacing.xxs,
                        children: [
                          Text(weapon?.name ?? l10n.choose, textAlign: TextAlign.end, style: valueStyle),
                          if (weapon != null) RarityBadge(rarity: weapon.rarity),
                        ],
                      ),
                    ),
                    ExcludeSemantics(child: Icon(Icons.chevron_right, color: Hud.orange, size: 20)),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (edited.isNotEmpty)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: Spacing.xs,
            children: [
              Icon(Icons.edit, color: Hud.textSecondary, size: 14),
              Expanded(
                child: Text(
                  l10n.changedSincePickingTheGunValue([for (final field in edited) field.title(l10n)].andList(l10n)),
                  style: HudText.caption.copyWith(color: Hud.textSecondary),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

Future<void> showGunPicker(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      // Covers the tab bar, as the iOS sheet does.
      useRootNavigator: true,
      backgroundColor: Hud.panel,
      clipBehavior: Clip.antiAlias,
      builder: (context) => const GunPickerSheet(),
    );

/// Every gun by class, searchable by name. Picking one applies it and closes the sheet.
class GunPickerSheet extends ConsumerStatefulWidget {
  const GunPickerSheet({super.key});

  @override
  ConsumerState<GunPickerSheet> createState() => _GunPickerSheetState();
}

class _GunPickerSheetState extends ConsumerState<GunPickerSheet> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String get _query => _search.text.trim();

  /// Case-insensitive like iOS's `localizedStandardContains`. Its diacritic folding is left out:
  /// every gun name in the catalog is plain ASCII.
  List<Weapon> _guns(WeaponCatalog catalog, WeaponClass weaponClass) {
    final guns = catalog.weaponsOf(weaponClass);
    final query = _query.toLowerCase();
    if (query.isEmpty) return guns;
    return [for (final gun in guns) if (gun.name.toLowerCase().contains(query)) gun];
  }

  void _pick(Weapon gun) {
    ref.read(calculatorStoreProvider.notifier).applyWeapon(gun);
    unawaited(ref.read(audioServiceProvider).play(SoundEffect.lootDrop));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final catalog = ref.watch(calculatorStoreProvider.select((state) => state.weapons));
    final selected = ref.watch(calculatorStoreProvider.select((state) => state.selectedWeapon));
    final hasWeapon = ref.watch(calculatorStoreProvider.select((state) => state.input.weaponName != null));
    final sections = [
      for (final weaponClass in WeaponClass.values)
        if (_guns(catalog, weaponClass) case final guns when guns.isNotEmpty) (weaponClass: weaponClass, guns: guns),
    ];
    final entries = <Widget>[
      for (final section in sections) ...[
        Padding(
          padding: const EdgeInsets.fromLTRB(Spacing.xs, Spacing.m, Spacing.xs, Spacing.xs),
          child: SheetSectionHeader(section.weaponClass.title(l10n)),
        ),
        for (final (index, gun) in section.guns.indexed)
          _GunRow(
            gun: gun,
            isSelected: gun == selected,
            isFirst: index == 0,
            isLast: index == section.guns.length - 1,
            onTap: () => _pick(gun),
          ),
      ],
      Padding(
        padding: const EdgeInsets.fromLTRB(Spacing.xs, Spacing.l, Spacing.xs, Spacing.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: Spacing.s,
          children: [
            Text(l10n.pickingAGunFillsItsRateOf, style: _footnote.copyWith(color: Hud.textSecondary)),
            Text(
              l10n.dataValueValue(catalog.source.title, catalog.dataDate),
              style: _footnote.copyWith(color: Hud.textSecondary),
            ),
          ],
        ),
      ),
    ];

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        children: [
          SheetBar(
            title: l10n.gun,
            cancel: SheetBarAction(
              label: l10n.clear,
              onPressed: hasWeapon ? ref.read(calculatorStoreProvider.notifier).clearWeapon : null,
            ),
            confirm: SheetBarAction(label: l10n.done, isProminent: true, onPressed: () => Navigator.of(context).pop()),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(Spacing.m, Spacing.xs, Spacing.m, Spacing.xs),
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              textInputAction: TextInputAction.search,
              style: TextStyle(fontSize: 17, color: Hud.textPrimary),
              decoration: InputDecoration(
                isDense: true,
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.1),
                hintText: l10n.gunName,
                hintStyle: TextStyle(color: Hud.textSecondary),
                prefixIcon: Icon(Icons.search, color: Hud.textSecondary),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: MaterialLocalizations.of(context).clearButtonTooltip,
                        onPressed: () => setState(_search.clear),
                        icon: Icon(Icons.cancel, color: Hud.textSecondary),
                      ),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              ),
            ),
          ),
          Expanded(
            child: sections.isEmpty
                ? _NoResults(query: _query)
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: Spacing.m),
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    itemCount: entries.length,
                    itemBuilder: (context, index) => entries[index],
                  ),
          ),
        ],
      ),
    );
  }
}

const _footnote = TextStyle(fontSize: 13, fontWeight: FontWeight.w600, fontFeatures: [FontFeature.tabularFigures()]);

class _GunRow extends StatelessWidget {
  const _GunRow({
    required this.gun,
    required this.isSelected,
    required this.isFirst,
    required this.isLast,
    required this.onTap,
  });

  final Weapon gun;
  final bool isSelected;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final radius = BorderRadius.vertical(
      top: isFirst ? const Radius.circular(10) : Radius.zero,
      bottom: isLast ? const Radius.circular(10) : Radius.zero,
    );
    return Material(
      color: Colors.white.withValues(alpha: 0.06),
      borderRadius: radius,
      child: MergeSemantics(
        child: Semantics(
          button: true,
          selected: isSelected,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: Spacing.m, vertical: Spacing.xs),
              decoration: isLast
                  ? null
                  : BoxDecoration(border: Border(bottom: BorderSide(color: Colors.white.withValues(alpha: 0.08)))),
              child: Row(
                spacing: Spacing.s,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: Spacing.xxs,
                      children: [
                        Wrap(
                          spacing: Spacing.xs,
                          runSpacing: Spacing.xxs,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(gun.name, style: HudText.body.copyWith(color: Hud.textPrimary)),
                            RarityBadge(rarity: gun.rarity),
                          ],
                        ),
                        Text(
                          l10n.valueRpmValueRoundsReloadValue(
                            gun.rpm.toInt(),
                            gun.magazineSize.toInt(),
                            gun.reloadSeconds.reloadText(l10n.localeName),
                          ),
                          style: _footnote.copyWith(color: Hud.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  if (isSelected)
                    ExcludeSemantics(child: Icon(Icons.check, color: Hud.orange, weight: 700)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NoResults extends StatelessWidget {
  const _NoResults({required this.query});

  final String query;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Spacing.l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: Spacing.s,
          children: [
            ExcludeSemantics(child: Icon(Icons.search, size: 48, color: Hud.textSecondary)),
            Text(
              l10n.noResultsForValue(query),
              textAlign: TextAlign.center,
              style: HudText.headline.copyWith(color: Hud.textPrimary),
            ),
            Text(
              l10n.checkTheSpellingOrTryANewSearch,
              textAlign: TextAlign.center,
              style: HudText.label.copyWith(color: Hud.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

/// Small outlined tag for named and exotic guns; regular guns get none.
class RarityBadge extends StatelessWidget {
  const RarityBadge({required this.rarity, super.key});

  final WeaponRarity rarity;

  @override
  Widget build(BuildContext context) {
    final title = rarity.badgeTitle(context.l10n);
    if (title == null) return const SizedBox.shrink();
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: rarity == WeaponRarity.exotic ? Hud.orange : Hud.textSecondary, width: 1.5),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Text(
          title.toUpperCase(),
          maxLines: 1,
          softWrap: false,
          style: HudText.caption.copyWith(color: Hud.textPrimary),
        ),
      ),
    );
  }
}
