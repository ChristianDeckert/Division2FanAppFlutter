import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/l10n.dart';
import '../../core/theme/hud_theme.dart';
import '../../core/util/platform_channel.dart';
import '../../core/util/haptics.dart';
import '../../core/widgets/sheet.dart';
import '../calculator/state/calculator_store.dart';
import 'scan_display_names.dart';
import 'scan_review.dart';
import 'scan_review_sections.dart';
import 'stats_camera_screen.dart';
import 'stats_scan.dart';
import 'stats_scan_sample.dart';
import 'stats_text_parser.dart';
import 'stats_text_recognizer.dart';

/// `--dart-define=SCAN_STATS_SAMPLE=true` in debug builds: the sheet opens with a sample scan, for
/// screenshots, like the iOS `-scanStatsSample` launch argument.
const _showsSample = kDebugMode && bool.fromEnvironment('SCAN_STATS_SAMPLE');

Future<void> showScanStatsSheet(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  useRootNavigator: true,
  backgroundColor: Hud.panel,
  // A messenger and scaffold of its own, so the sheet's snack bars show on it instead of behind it.
  builder: (context) => const ScaffoldMessenger(
    child: Scaffold(backgroundColor: Colors.transparent, body: ScanStatsSheet()),
  ),
);

sealed class _Status {
  const _Status();
}

final class _Idle extends _Status {
  const _Idle();
}

final class _Reading extends _Status {
  const _Reading();
}

final class _Failed extends _Status {
  const _Failed(this.failure);

  final StatsScanFailure failure;
}

/// Reads the Weapon Stats page from a screenshot or the camera and shows what it found. Nothing
/// changes until Apply is tapped, and then only the checked values.
class ScanStatsSheet extends ConsumerStatefulWidget {
  const ScanStatsSheet({super.key});

  @override
  ConsumerState<ScanStatsSheet> createState() => _ScanStatsSheetState();
}

class _ScanStatsSheetState extends ConsumerState<ScanStatsSheet> {
  _Status _status = const _Idle();
  ScanReview? _review;

  /// The photo picker or the camera is opening or open.
  bool _isOpeningSource = false;

  @override
  void initState() {
    super.initState();
    unawaited(_discardLostScreenshots());
    if (_showsSample) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _show(StatsScanSample.lines));
    }
  }

  /// Android may end the app while the photo picker is open. image_picker then keeps the picked
  /// copy in the app's cache and hands it over on the next request, so it is deleted unread.
  Future<void> _discardLostScreenshots() async {
    final LostDataResponse response;
    try {
      response = await ImagePicker().retrieveLostData();
    } on PlatformException catch (error) {
      developer.log('Looking for a screenshot picked before the app ended failed: ${error.code}', name: 'scan', level: 1000);
      return;
    }
    if (response.isEmpty) return;
    if (response.exception case final exception?) {
      developer.log('Picking before the app ended had failed: ${exception.code}', name: 'scan', level: 900);
    }
    for (final path in {for (final file in [...?response.files, ?response.file]) file.path}) {
      developer.log('Deleting a screenshot picked before the app ended', name: 'scan');
      await StatsTextRecognizer.discardImage(path);
    }
  }

  Future<void> _chooseScreenshot() async {
    setState(() => _isOpeningSource = true);
    final XFile? image;
    try {
      image = await ImagePicker().pickImage(source: ImageSource.gallery);
    } on PlatformException catch (error) {
      if (error.code == 'already_active') {
        developer.log('The photo picker is already open; this request is ignored', name: 'scan');
        return;
      }
      developer.log('The screenshot could not be picked: ${error.code} ${error.message}', name: 'scan', level: 1000);
      _fail(StatsScanFailure.unreadableImage);
      return;
    } finally {
      if (mounted) setState(() => _isOpeningSource = false);
    }
    if (image == null) return;
    await _read(image.path);
  }

  Future<void> _scanWithCamera() async {
    setState(() {
      _isOpeningSource = true;
      _status = const _Idle();
    });
    final String? path;
    try {
      path = await takeStatsPhoto(context);
    } on StatsScanFailure catch (failure) {
      _fail(failure);
      return;
    } finally {
      if (mounted) setState(() => _isOpeningSource = false);
    }
    if (path != null) await _read(path);
  }

  Future<void> _openSettings() async {
    final messenger = ScaffoldMessenger.of(context);
    final message = context.l10n.scanSettingsCouldNotBeOpened;
    if (await openAppSettings()) return;
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  /// Reads the image at `path`, then deletes it. image_picker hands over its own copy in the app's
  /// cache, so this never touches the player's screenshot.
  Future<void> _read(String path) async {
    try {
      if (!mounted) return;
      setState(() {
        _review = null;
        _status = const _Reading();
      });
      _show(await StatsTextRecognizer.lines(path));
    } on StatsScanFailure catch (failure) {
      _fail(failure);
    } finally {
      await StatsTextRecognizer.discardImage(path);
    }
  }

  void _show(List<RecognizedLine> lines) {
    if (lines.isEmpty) {
      _fail(StatsScanFailure.noText);
      return;
    }
    final scan = StatsTextParser.parse(lines);
    developer.log('Scan read ${lines.length} lines and found ${scan.detections.length} values', name: 'scan');
    if (scan.detections.isEmpty) {
      _fail(StatsScanFailure.noValues);
      return;
    }
    if (!mounted) return;
    setState(() {
      _status = const _Idle();
      _review = ScanReview(scan);
    });
  }

  void _fail(StatsScanFailure failure) {
    developer.log('Scan failed: ${failure.name}', name: 'scan', level: 1000);
    if (!mounted) return;
    setState(() {
      _review = null;
      _status = _Failed(failure);
    });
  }

  void _apply() {
    final review = _review;
    if (review == null) return;
    ref.read(calculatorStoreProvider.notifier).applyScannedValues(review.valuesToApply);
    unawaited(successHaptic());
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final input = ref.watch(calculatorStoreProvider.select((state) => state.input));
    final review = _review;
    final canApply = review != null && review.valuesToApply.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetBar(
          title: l10n.scanStats,
          cancel: SheetBarAction(
            label: l10n.cancel,
            identifier: 'cancelScan',
            onPressed: () => Navigator.of(context).pop(),
          ),
          confirm: SheetBarAction(
            label: l10n.apply,
            isProminent: true,
            identifier: 'applyScan',
            onPressed: canApply ? _apply : null,
          ),
        ),
        Expanded(
          child: ListView(
            padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + Spacing.m),
            children: [
              _sourceSection(context),
              ..._statusSection(context),
              if (review != null)
                ScanReviewSections(
                  review: review,
                  currentInput: input,
                  onCheck: (field, isChecked) =>
                      setState(() => _review = _review?.withChecked(isChecked, field: field)),
                  onChoose: (field, value) => setState(() => _review = _review?.choosing(value, field: field)),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _sourceSection(BuildContext context) {
    final l10n = context.l10n;
    final isEnabled = _status is! _Reading && !_isOpeningSource;
    return SheetSection(
      header: l10n.weaponStatsPage,
      footer: l10n.openTheWeaponStatsPageInGame2,
      children: [
        _SourceRow(
          identifier: 'scanChoosePhoto',
          title: l10n.chooseAScreenshot,
          icon: Icons.photo_library_outlined,
          onTap: isEnabled ? () => unawaited(_chooseScreenshot()) : null,
        ),
        if (ref.watch(offersCameraProvider))
          _SourceRow(
            identifier: 'scanCamera',
            title: l10n.scanWithTheCamera,
            icon: Icons.photo_camera_outlined,
            onTap: isEnabled ? () => unawaited(_scanWithCamera()) : null,
          ),
      ],
    );
  }

  List<Widget> _statusSection(BuildContext context) {
    final l10n = context.l10n;
    return switch (_status) {
      _Idle() => const [],
      _Reading() => [
        SheetSection(
          children: [
            SheetRow(
              child: MergeSemantics(
                child: Semantics(
                  liveRegion: true,
                  child: Row(
                    children: [
                      SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Hud.orange),
                      ),
                      const SizedBox(width: Spacing.s),
                      Expanded(
                        child: Text(l10n.readingTheText, style: HudText.label.copyWith(color: Hud.textPrimary)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
      _Failed(:final failure) => [
        SheetSection(
          children: [
            SheetRow(
              child: MergeSemantics(
                child: Semantics(
                  liveRegion: true,
                  identifier: 'scanError',
                  child: SheetWarning(failure.message(l10n)),
                ),
              ),
            ),
            if (failure == StatsScanFailure.cameraDenied)
              MergeSemantics(
                child: Semantics(
                  button: true,
                  child: SheetRow(
                    onTap: () => unawaited(_openSettings()),
                    child: Text(l10n.openSettings, style: HudText.body.copyWith(color: Hud.orange)),
                  ),
                ),
              ),
          ],
        ),
      ],
    };
  }
}

class _SourceRow extends StatelessWidget {
  const _SourceRow({required this.identifier, required this.title, required this.icon, required this.onTap});

  final String identifier;
  final String title;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      identifier: identifier,
      button: true,
      enabled: onTap != null,
      child: Opacity(
        opacity: onTap == null ? 0.4 : 1,
        child: SheetRow(
          onTap: onTap,
          child: Row(
            children: [
              Icon(icon, color: Hud.orange),
              const SizedBox(width: Spacing.s),
              Expanded(
                child: Text(title, style: HudText.body.copyWith(color: Hud.textPrimary)),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
