import 'dart:async';
import 'dart:developer' as developer;

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/l10n.dart';
import '../../core/theme/hud_theme.dart';
import '../../core/util/platform_channel.dart';
import '../../core/widgets/hud.dart';
import 'stats_text_recognizer.dart';

/// Whether this device has a camera, checked once per app run.
final hasCameraProvider = FutureProvider<bool>((ref) => deviceHasCamera());

/// Whether the scan offers the camera, like iOS's `DataScannerViewController.isSupported`: not
/// once the device is known to have none. While that is being checked, or when the check failed,
/// the camera is offered; choosing it lists the cameras and shows why it can't scan.
final offersCameraProvider = Provider<bool>(
  (ref) => switch (ref.watch(hasCameraProvider)) {
    AsyncData(:final value) => value,
    AsyncLoading() => true,
    AsyncError() => true,
  },
);

/// Takes one photo of the Weapon Stats page with a full-screen camera. Camera access is asked
/// for here, when the player chooses the camera. Returns the photo's path, `null` when the
/// player cancels. Throws [StatsScanFailure].
Future<String?> takeStatsPhoto(BuildContext context) async {
  final List<CameraDescription> cameras;
  try {
    cameras = await availableCameras();
  } on CameraException catch (error) {
    developer.log('Listing the cameras failed: ${error.code} ${error.description}', name: 'scan', level: 1000);
    throw StatsScanFailure.cameraUnavailable;
  } on PlatformException catch (error) {
    // The CameraX plugin passes its own errors on unwrapped here.
    developer.log('Listing the cameras failed: ${error.code} ${error.message}', name: 'scan', level: 1000);
    throw StatsScanFailure.cameraUnavailable;
  }
  final camera =
      cameras.where((camera) => camera.lensDirection == CameraLensDirection.back).firstOrNull ?? cameras.firstOrNull;
  if (camera == null) {
    developer.log('This device has no camera', name: 'scan', level: 1000);
    throw StatsScanFailure.cameraUnavailable;
  }

  final controller = CameraController(camera, ResolutionPreset.veryHigh, enableAudio: false);
  try {
    await controller.initialize();
  } on CameraException catch (error) {
    developer.log('The camera could not start: ${error.code} ${error.description}', name: 'scan', level: 1000);
    await controller.dispose();
    throw error.code == 'CameraAccessDenied' ? StatsScanFailure.cameraDenied : StatsScanFailure.cameraUnavailable;
  }
  try {
    // A flash only adds glare on a screen.
    await controller.setFlashMode(FlashMode.off);
  } on CameraException catch (error) {
    developer.log('Switching the flash off failed: ${error.code}', name: 'scan', level: 900);
  }
  if (!context.mounted) {
    await controller.dispose();
    return null;
  }
  final outcome = await Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<_CameraOutcome>(
      fullscreenDialog: true,
      builder: (context) => _StatsCameraScreen(controller: controller),
    ),
  );
  return switch (outcome) {
    null => null,
    _PhotoTaken(:final path) => path,
    _CameraFailed(:final failure) => throw failure,
  };
}

sealed class _CameraOutcome {
  const _CameraOutcome();
}

final class _PhotoTaken extends _CameraOutcome {
  const _PhotoTaken(this.path);

  final String path;
}

final class _CameraFailed extends _CameraOutcome {
  const _CameraFailed(this.failure);

  final StatsScanFailure failure;
}

class _StatsCameraScreen extends StatefulWidget {
  const _StatsCameraScreen({required this.controller});

  /// Initialized; the screen disposes it once its route is gone, as the preview is still drawn
  /// while the route animates out.
  final CameraController controller;

  @override
  State<_StatsCameraScreen> createState() => _StatsCameraScreenState();
}

class _StatsCameraScreenState extends State<_StatsCameraScreen> {
  late final AppLifecycleListener _lifecycle;
  bool _isCapturing = false;
  bool _isClosing = false;

  @override
  void initState() {
    super.initState();
    // Leaving the app closes the camera, so it isn't held in the background.
    _lifecycle = AppLifecycleListener(
      onHide: () {
        if (!_isCapturing) _close(null);
      },
    );
    widget.controller.addListener(_cameraChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_cameraChanged);
    unawaited(widget.controller.dispose());
    _lifecycle.dispose();
    super.dispose();
  }

  void _cameraChanged() {
    final value = widget.controller.value;
    if (!value.hasError) return;
    developer.log('The camera stopped: ${value.errorDescription}', name: 'scan', level: 1000);
    _close(const _CameraFailed(StatsScanFailure.cameraUnavailable));
  }

  void _close(_CameraOutcome? outcome) {
    if (_isClosing || !mounted) return;
    _isClosing = true;
    Navigator.of(context).pop(outcome);
  }

  Future<void> _capture() async {
    setState(() => _isCapturing = true);
    final XFile photo;
    try {
      photo = await widget.controller.takePicture();
    } on CameraException catch (error) {
      developer.log('Taking the photo failed: ${error.code} ${error.description}', name: 'scan', level: 1000);
      _close(const _CameraFailed(StatsScanFailure.cameraUnavailable));
      return;
    }
    if (!mounted || _isClosing) {
      await StatsTextRecognizer.discardImage(photo.path);
      return;
    }
    _close(_PhotoTaken(photo.path));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return PopScope(
      canPop: !_isCapturing,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            Positioned.fill(child: Center(child: CameraPreview(widget.controller))),
            Align(
              alignment: Alignment.bottomCenter,
              child: SafeArea(
                minimum: const EdgeInsets.fromLTRB(Spacing.m, 0, Spacing.m, Spacing.xs),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: Hud.readableWidth),
                  child: HudPanel(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.pointTheCameraAtTheWeaponStats,
                          style: HudText.label.copyWith(color: Hud.textPrimary),
                        ),
                        const SizedBox(height: Spacing.s),
                        Text(
                          l10n.scanPhotoIsReadOnThisDevice,
                          style: HudText.caption.copyWith(color: Hud.textSecondary),
                        ),
                        const SizedBox(height: Spacing.s),
                        Row(
                          children: [
                            Expanded(
                              child: _PanelButton(
                                title: l10n.cancel,
                                onPressed: _isCapturing ? null : () => _close(null),
                              ),
                            ),
                            const SizedBox(width: Spacing.s),
                            Expanded(
                              child: _PanelButton(
                                title: l10n.scanTakePhoto,
                                icon: Icons.photo_camera,
                                isProminent: true,
                                isBusy: _isCapturing,
                                onPressed: _isCapturing ? null : _capture,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Glass for Cancel, orange with black text for the shutter, like the iOS scanner's buttons.
class _PanelButton extends StatelessWidget {
  const _PanelButton({
    required this.title,
    required this.onPressed,
    this.icon,
    this.isProminent = false,
    this.isBusy = false,
  });

  final String title;
  final IconData? icon;
  final bool isProminent;
  final bool isBusy;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final foreground = isProminent ? Colors.black : Hud.textPrimary;
    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Spacing.s, vertical: Spacing.xs),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (isBusy)
              SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2, color: foreground))
            else if (icon != null)
              Icon(icon, size: 20, color: foreground),
            if (isBusy || icon != null) const SizedBox(width: Spacing.xs),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(title, maxLines: 1, style: HudText.label.copyWith(color: foreground)),
              ),
            ),
          ],
        ),
      ),
    );
    return Semantics(
      button: true,
      enabled: onPressed != null,
      child: Opacity(
        opacity: onPressed == null && !isBusy ? 0.5 : 1,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(Hud.chipRadius),
            onTap: onPressed,
            child: isProminent
                ? DecoratedBox(
                    decoration: BoxDecoration(color: Hud.orange, borderRadius: BorderRadius.circular(Hud.chipRadius)),
                    child: content,
                  )
                : HudGlass(child: content),
          ),
        ),
      ),
    );
  }
}
