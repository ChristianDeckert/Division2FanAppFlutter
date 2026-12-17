import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../app/game_data.dart';
import '../../core/l10n/l10n.dart';
import '../../core/settings/settings.dart';
import '../../core/theme/hud_theme.dart';
import '../../core/widgets/hud.dart';
import '../../core/widgets/hud_app_bar.dart';
import '../media/audio_service.dart';
import 'external_link.dart';

/// "2.0.0 (1)": the version name and code.
final _appVersionProvider = FutureProvider<String>((ref) async {
  try {
    final info = await PackageInfo.fromPlatform();
    return '${info.version} (${info.buildNumber})';
  } on Object catch (error) {
    developer.log('Reading the app version failed: $error', name: 'intel', level: 1000);
    rethrow;
  }
});

final _links = <({String Function(AppLocalizations l10n) title, Uri url})>[
  (
    title: (l10n) => l10n.sourceCodeOnGithub,
    url: Uri.parse('https://github.com/ChristianDeckert/Division2FanApp'),
  ),
  (
    title: (l10n) => l10n.theDivision2AtUbisoft,
    url: Uri.parse('https://www.ubisoft.com/en-us/game/the-division/the-division-2'),
  ),
  (
    title: (l10n) => l10n.marcostyleOnYoutube,
    url: Uri.parse('https://www.youtube.com/channel/UCQ6_ekp-uPkM0lOuNPVQLFA'),
  ),
  (
    title: (l10n) => l10n.marcostyleSDpsSheet,
    url: Uri.parse('https://drive.google.com/file/d/1zR35ayVY5gGslOoAF5hDkrCL4x0KPn3G/view'),
  ),
  (
    title: (l10n) => l10n.bordaFontAtMyfonts,
    url: Uri.parse('https://www.myfonts.com/collections/borda-font-the-northern-block'),
  ),
  (
    title: (l10n) => l10n.theAuthorOnX,
    url: Uri.parse('https://x.com/machead83'),
  ),
];

class IntelScreen extends ConsumerWidget {
  const IntelScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final catalog = ref.watch(gameDataProvider).modifiers;
    final caption = HudText.caption.copyWith(color: Hud.textSecondary);
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: HudAppBar(title: l10n.intel),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: Hud.readableWidth),
              child: Padding(
                padding: const EdgeInsets.all(Spacing.m),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: Spacing.m,
                  children: [
                    const _AboutPanel(),
                    _IntelCard(
                      title: l10n.disclaimer,
                      children: [
                        Text(l10n.thisIsAFanProjectForTom),
                        Text(l10n.theSourceCodeIsOpenSourceOn),
                      ],
                    ),
                    const _SettingsCard(),
                    _IntelCard(
                      title: l10n.howToEnterValues,
                      children: [
                        Text(l10n.openTheWeaponStatsPageInGame),
                        Text(l10n.effectsThatOnlyApplyInCombatTalents),
                      ],
                    ),
                    _IntelCard(
                      title: l10n.formulaAndDataSources,
                      children: [
                        Text(l10n.ubisoftDoesNotPublishTheDamageFormula),
                        Text(l10n.dataValueValue(catalog.gameVersion, catalog.dataDate), style: caption),
                        for (final source in catalog.sources)
                          _LinkRow(title: source.title, subtitle: source.date, url: source.url),
                        Text(l10n.gameDataDiv2hubGameDataLicensedCc, style: caption),
                      ],
                    ),
                    _IntelCard(
                      title: l10n.links,
                      children: [
                        for (final link in _links) _LinkRow(title: link.title(l10n), url: link.url),
                      ],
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

class _AboutPanel extends ConsumerWidget {
  const _AboutPanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final version = switch (ref.watch(_appVersionProvider)) {
      AsyncData(:final value) => value,
      AsyncError() => '?',
      AsyncLoading() => null,
    };
    return HudPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Spacing.s,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 64),
            child: Image.asset('assets/images/image-division-logo.png', excludeFromSemantics: true),
          ),
          Text(l10n.dpsCalculator.toUpperCase(), style: HudText.title.copyWith(color: Hud.textPrimary)),
          if (version != null)
            Text(l10n.versionValue(version), style: HudText.caption.copyWith(color: Hud.textSecondary)),
        ],
      ),
    );
  }
}

class _SettingsCard extends ConsumerWidget {
  const _SettingsCard();

  void _setSoundtrack(WidgetRef ref, bool enabled) {
    unawaited(ref.read(soundtrackEnabledProvider.notifier).set(enabled));
    final audio = ref.read(audioServiceProvider);
    unawaited(enabled ? audio.play(SoundEffect.soundtrack) : audio.stop(SoundEffect.soundtrack));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final label = HudText.label.copyWith(color: Hud.textPrimary);
    return _IntelCard(
      title: l10n.settings,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          visualDensity: VisualDensity.compact,
          title: Text(l10n.soundtrack, style: label),
          value: ref.watch(soundtrackEnabledProvider),
          onChanged: (enabled) => _setSoundtrack(ref, enabled),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          visualDensity: VisualDensity.compact,
          title: Text(l10n.backgroundVideo, style: label),
          value: ref.watch(videoEnabledProvider),
          onChanged: (enabled) => unawaited(ref.read(videoEnabledProvider.notifier).set(enabled)),
        ),
      ],
    );
  }
}

class _IntelCard extends StatelessWidget {
  const _IntelCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Spacing.xs,
        children: [
          HudSectionHeader(title),
          HudPanel(
            child: DefaultTextStyle.merge(
              style: HudText.label.copyWith(color: Hud.textPrimary),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: Spacing.s,
                children: children,
              ),
            ),
          ),
        ],
      );
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.title, required this.url, this.subtitle});

  final String title;
  final String? subtitle;
  final Uri url;

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: Semantics(
          link: true,
          child: InkWell(
            onTap: () => openExternalLink(context, url),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                spacing: Spacing.xs,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      spacing: 2,
                      children: [
                        Text(title, style: HudText.label.copyWith(color: Hud.textPrimary)),
                        if (subtitle case final subtitle?)
                          Text(subtitle, style: HudText.caption.copyWith(color: Hud.textSecondary)),
                      ],
                    ),
                  ),
                  Icon(Icons.arrow_outward, size: 18, color: Hud.orange),
                ],
              ),
            ),
          ),
        ),
      );
}
