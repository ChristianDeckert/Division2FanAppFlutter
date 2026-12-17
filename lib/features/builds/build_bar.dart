import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/widgets/close_menu_on_back.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/hud_theme.dart';
import '../../core/util/haptics.dart';
import '../../core/util/text_scale.dart';
import '../../core/widgets/hud.dart';
import '../calculator/state/calculator_store.dart';
import 'build_display_names.dart';
import 'build_link.dart';
import 'chip_background.dart';
import 'compare_sheet.dart';
import 'import/build_import_sheet.dart';
import 'model/build.dart';
import 'swift_json.dart';

/// The A–D build chips at the top of the calculator and the actions for each build. Long-press a
/// chip for the actions of that build; the menu button acts on the selected one.
class BuildBar extends ConsumerStatefulWidget {
  const BuildBar({super.key});

  @override
  ConsumerState<BuildBar> createState() => _BuildBarState();
}

class _BuildBarState extends ConsumerState<BuildBar> {
  static final _menuStyle = MenuStyle(
    backgroundColor: WidgetStatePropertyAll(Hud.panel),
    side: WidgetStatePropertyAll(BorderSide(color: Hud.hairline)),
  );

  CalculatorStore get _store => ref.read(calculatorStoreProvider.notifier);

  @override
  Widget build(BuildContext context) {
    ref.listen(
      calculatorStoreProvider.select((state) => state.selectedSlot),
      (_, _) => unawaited(HapticFeedback.selectionClick()),
    );
    final l10n = context.l10n;
    final state = ref.watch(calculatorStoreProvider);
    final chips = Row(
      spacing: Spacing.xs,
      children: [for (final slot in BuildSlot.values) Expanded(child: _chip(slot, state))],
    );
    final buttons = [
      _BarIcon(
        identifier: 'compareBuilds',
        icon: Icons.bar_chart,
        label: l10n.compareBuilds,
        onPressed: () => showCompareSheet(context),
      ),
      MenuAnchor(
        style: _menuStyle,
        menuChildren: [
          ..._actions(state.selectedSlot, state),
          const Divider(height: 1),
          MergeSemantics(
            child: Semantics(
              identifier: 'importBuild',
              child: MenuItemButton(
                leadingIcon: const Icon(Icons.download),
                onPressed: () => showBuildImportSheet(context),
                child: Text(l10n.importBuild),
              ),
            ),
          ),
        ],
        builder: (context, controller, _) => CloseMenuOnBack(
          controller: controller,
          child: _BarIcon(
            identifier: 'buildActions',
            icon: Icons.more_horiz,
            label: l10n.buildActions,
            onPressed: () => controller.isOpen ? controller.close() : controller.open(),
          ),
        ),
      ),
    ];
    return HudPanel(
      padding: Spacing.s,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Spacing.xs,
        children: [
          if (context.usesAccessibilityTextSize) ...[
            chips,
            Row(spacing: Spacing.xs, children: buttons),
          ] else
            Row(spacing: Spacing.xs, children: [Expanded(child: chips), ...buttons]),
          ?_caption(state, l10n),
        ],
      ),
    );
  }

  Widget _chip(BuildSlot slot, CalculatorState state) {
    final hasActions = slot == state.selectedSlot || !state.isEmpty(slot);
    return MenuAnchor(
      style: _menuStyle,
      menuChildren: hasActions ? _actions(slot, state) : const [],
      builder: (context, controller, _) => CloseMenuOnBack(
        controller: controller,
        child: _BuildChip(
          slot: slot,
          name: state.buildIn(slot).name,
          isSelected: slot == state.selectedSlot,
          isEmpty: state.isEmpty(slot),
          onPressed: () => _store.selectBuild(slot),
          onLongPress: hasActions ? controller.open : null,
        ),
      ),
    );
  }

  Widget? _caption(CalculatorState state, AppLocalizations l10n) {
    final name = state.currentBuild.name;
    if (name != null) return Text(name, style: HudText.label.copyWith(color: Hud.textPrimary));
    if (!state.isEmpty(state.selectedSlot)) return null;
    return Text(
      l10n.exampleValuesChangeAnyOfThemTo(state.selectedSlot.rawValue),
      style: HudText.caption.copyWith(color: Hud.textSecondary),
    );
  }

  List<Widget> _actions(BuildSlot slot, CalculatorState state) {
    final l10n = context.l10n;
    final destructive = Theme.of(context).colorScheme.error;
    return [
      MenuItemButton(leadingIcon: const Icon(Icons.edit), onPressed: () => _rename(slot), child: Text(l10n.rename)),
      SubmenuButton(
        leadingIcon: const Icon(Icons.library_add_outlined),
        menuStyle: _menuStyle,
        menuChildren: [
          for (final target in BuildSlot.values)
            if (target != slot)
              MenuItemButton(
                onPressed: () => _duplicate(slot, target),
                child: _TwoLineLabel(
                  title: target.title(l10n),
                  subtitle: state.isEmpty(target) ? l10n.empty : state.buildIn(target).name,
                ),
              ),
        ],
        child: Text(l10n.duplicateTo),
      ),
      _ShareBuildItem(slot: slot, sharedBuild: state.buildIn(slot), onShare: (link) => _share(slot, link)),
      MenuItemButton(
        leadingIcon: const Icon(Icons.restart_alt),
        style: MenuItemButton.styleFrom(foregroundColor: destructive, iconColor: destructive),
        onPressed: () => _confirmReset(slot),
        child: Text(l10n.resetBuild),
      ),
    ];
  }

  Future<void> _rename(BuildSlot slot) async {
    final name = await showDialog<String>(
      context: context,
      builder: (context) => _RenameDialog(slot: slot, name: ref.read(calculatorStoreProvider).buildIn(slot).name),
    );
    if (name == null || !mounted) return;
    _store.rename(slot, to: name);
  }

  Future<void> _duplicate(BuildSlot source, BuildSlot target) async {
    if (ref.read(calculatorStoreProvider).isEmpty(target)) {
      _store.duplicate(source, into: target);
      return;
    }
    final l10n = context.l10n;
    final confirmed = await _confirm(
      title: l10n.replaceThisBuild,
      message: l10n.valueIsReplacedByACopyOf(target.title(l10n), source.title(l10n)),
      action: l10n.replaceValue(target.title(l10n)),
    );
    if (confirmed && mounted) _store.duplicate(source, into: target);
  }

  Future<void> _confirmReset(BuildSlot slot) async {
    final l10n = context.l10n;
    final confirmed = await _confirm(
      title: l10n.resetThisBuild,
      message: l10n.valueGoesBackToTheExampleValues(slot.title(l10n)),
      action: l10n.resetValue(slot.title(l10n)),
    );
    if (!confirmed || !mounted) return;
    _store.resetBuild(slot);
    unawaited(successHaptic());
  }

  /// A confirmation with a destructive `action`, like iOS's `confirmationDialog`.
  Future<bool> _confirm({required String title, required String message, required String action}) async {
    final l10n = context.l10n;
    final destructive = Theme.of(context).colorScheme.error;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.cancel)),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: destructive),
            child: Text(action),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  Future<void> _share(BuildSlot slot, String link) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final title = ref.read(calculatorStoreProvider).buildIn(slot).name ?? slot.title(l10n);
    try {
      // iOS shares the link with the message as a separate text; Android sends one text.
      await SharePlus.instance.share(
        ShareParams(text: '${l10n.shareBuildMessage}\n$link', subject: title, title: title),
      );
    } on PlatformException catch (error) {
      developer.log('Sharing build ${slot.rawValue} failed: $error', name: 'builds', level: 1000);
      messenger.showSnackBar(SnackBar(content: Text(l10n.buildCouldNotBeShared)));
    }
  }
}

/// Share build, or why the build can't be shared. Menu items are only built while their menu is
/// shown, so the link is encoded then and not on every rebuild of the bar.
class _ShareBuildItem extends StatelessWidget {
  const _ShareBuildItem({required this.slot, required this.sharedBuild, required this.onShare});

  final BuildSlot slot;
  final Build sharedBuild;
  final ValueChanged<String> onShare;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final String link;
    try {
      link = BuildLink.url(sharedBuild);
    } on SwiftJsonEncodingError catch (error) {
      developer.log('Share link for build ${slot.rawValue} failed: $error', name: 'builds', level: 1000);
      return MenuItemButton(
        leadingIcon: const Icon(Icons.warning_amber),
        onPressed: null,
        child: Text(l10n.thisBuildCanTBeShared),
      );
    }
    return MenuItemButton(
      leadingIcon: const Icon(Icons.share),
      onPressed: () => onShare(link),
      child: Text(l10n.shareBuild),
    );
  }
}

class _BuildChip extends StatelessWidget {
  const _BuildChip({
    required this.slot,
    required this.name,
    required this.isSelected,
    required this.isEmpty,
    required this.onPressed,
    required this.onLongPress,
  });

  final BuildSlot slot;
  final String? name;
  final bool isSelected;
  final bool isEmpty;
  final VoidCallback onPressed;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final labelColor = isSelected ? Colors.black : (isEmpty ? Hud.textSecondary : Hud.textPrimary);
    return MergeSemantics(
      child: Semantics(
        identifier: 'buildChip-${slot.rawValue}',
        button: true,
        selected: isSelected,
        label: slot.title(l10n),
        value: isEmpty ? l10n.empty : name,
        onLongPressHint: onLongPress == null ? null : l10n.buildActions,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(Hud.chipRadius),
            onTap: onPressed,
            onLongPress: onLongPress,
            child: ChipBackground(
              isSelected: isSelected,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Center(
                  child: ExcludeSemantics(
                    child: Text(slot.rawValue, style: HudText.headline.copyWith(color: labelColor)),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BarIcon extends StatelessWidget {
  const _BarIcon({required this.identifier, required this.icon, required this.label, required this.onPressed});

  final String identifier;
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: Semantics(
          identifier: identifier,
          button: true,
          child: Tooltip(
            message: label,
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: BorderRadius.circular(Hud.chipRadius),
                onTap: onPressed,
                child: HudGlass(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                    child: Icon(icon, color: Hud.textPrimary),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

class _TwoLineLabel extends StatelessWidget {
  const _TwoLineLabel({required this.title, required this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final subtitle = this.subtitle;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title),
        if (subtitle != null) Text(subtitle, style: TextStyle(fontSize: 12, color: Hud.textSecondary)),
      ],
    );
  }
}

class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.slot, required this.name});

  final BuildSlot slot;
  final String? name;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final _name = TextEditingController(text: widget.name ?? '');

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final slotTitle = widget.slot.title(l10n);
    return AlertDialog(
      title: Text(l10n.renameBuild),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Spacing.s,
        children: [
          Text(l10n.leaveTheNameEmptyToCallIt(slotTitle)),
          TextField(
            controller: _name,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(labelText: l10n.name, hintText: slotTitle),
            onSubmitted: (name) => Navigator.of(context).pop(name),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.cancel)),
        TextButton(onPressed: () => Navigator.of(context).pop(_name.text), child: Text(l10n.save)),
      ],
    );
  }
}
