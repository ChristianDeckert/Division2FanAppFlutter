import 'dart:async';

import 'package:damage_engine/damage_engine.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/close_menu_on_back.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/hud_theme.dart';
import '../../media/audio_service.dart';
import '../display_names.dart';
import '../state/calculator_store.dart';

/// The weapon class menu. Choosing a class, the current one too, fills its rate of fire, magazine
/// and reload and lets go of the picked gun.
class WeaponClassPicker extends ConsumerWidget {
  const WeaponClassPicker({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final current = ref.watch(calculatorStoreProvider.select((state) => state.input.weaponClass));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Spacing.xs,
      children: [
        MenuAnchor(
          menuChildren: [
            for (final weaponClass in WeaponClass.values)
              Semantics(
                selected: weaponClass == current,
                child: MenuItemButton(
                  leadingIcon: weaponClass == current
                      ? const Icon(Icons.check)
                      : const SizedBox.square(dimension: 24),
                  onPressed: () {
                    ref.read(calculatorStoreProvider.notifier).applyPreset(weaponClass);
                    unawaited(ref.read(audioServiceProvider).play(SoundEffect.lootDrop));
                  },
                  child: Text(weaponClass.title(l10n)),
                ),
              ),
          ],
          builder: (context, controller, _) {
            void toggle() => controller.isOpen ? controller.close() : controller.open();
            // excludeSemantics drops the InkWell's tap action too, so the node needs its own for
            // TalkBack and Switch Access.
            return CloseMenuOnBack(
              controller: controller,
              child: Semantics(
                button: true,
                expanded: controller.isOpen,
                label: l10n.weaponClass,
                value: current.title(l10n),
                excludeSemantics: true,
                onTap: toggle,
                child: InkWell(
                  onTap: toggle,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Row(
                      spacing: Spacing.xs,
                      children: [
                        Expanded(child: Text(l10n.weaponClass, style: HudText.label.copyWith(color: Hud.textPrimary))),
                        Flexible(
                          child: Text(
                            current.title(l10n),
                            textAlign: TextAlign.end,
                            style: HudText.body.copyWith(color: Hud.orange),
                          ),
                        ),
                        Icon(Icons.unfold_more, color: Hud.orange, size: 18),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        Text(current.builtInHint(l10n), style: HudText.caption.copyWith(color: Hud.textSecondary)),
      ],
    );
  }
}
