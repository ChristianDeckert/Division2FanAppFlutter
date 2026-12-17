import 'dart:async';
import 'dart:developer' as developer;

import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/l10n/l10n.dart';
import '../../core/theme/hud_theme.dart';
import '../../core/widgets/hud_app_bar.dart';
import '../intel/external_link.dart';

final _mapUrl = Uri.parse('https://division2map.com');

/// The community map of Washington DC in a web view, hidden until the page has loaded.
class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

sealed class _MapPhase {
  const _MapPhase();
}

final class _Loading extends _MapPhase {
  const _Loading();
}

final class _Loaded extends _MapPhase {
  const _Loaded();
}

sealed class _Failed extends _MapPhase {
  const _Failed();

  String message(AppLocalizations l10n);
}

final class _NetworkFailure extends _Failed {
  const _NetworkFailure(this.type, this.description);

  final WebResourceErrorType? type;

  /// Chromium's text ("net::ERR_…"): for the log, not for people.
  final String description;

  @override
  String message(AppLocalizations l10n) => switch (type) {
        WebResourceErrorType.hostLookup => l10n.mapServerNotFound,
        WebResourceErrorType.connect => l10n.mapServerConnectionFailed,
        WebResourceErrorType.timeout => l10n.mapServerTimedOut,
        WebResourceErrorType.failedSslHandshake => l10n.mapSecureConnectionFailed,
        _ => l10n.mapCouldNotBeLoaded,
      };

  @override
  String toString() => '$description (${type?.name ?? 'no type'})';
}

/// The web view could not be set up, e.g. a `PlatformException` from the plugin.
final class _SetupFailure extends _Failed {
  const _SetupFailure(this.error);

  final Object error;

  @override
  String message(AppLocalizations l10n) => l10n.mapCouldNotBeLoaded;

  @override
  String toString() => '$error';
}

final class _HttpFailure extends _Failed {
  const _HttpFailure(this.status);

  final int status;

  @override
  String message(AppLocalizations l10n) => l10n.mapServerReturnedError(status);

  @override
  String toString() => 'HTTP $status';
}

class _MapScreenState extends State<MapScreen> {
  _MapPhase _phase = const _Loading();
  int _attempt = 0;
  late WebViewController _controller;

  @override
  void initState() {
    super.initState();
    _controller = _load();
  }

  /// Every attempt gets a fresh web view, like the iOS screen; callbacks of an older one are dropped.
  WebViewController _load() {
    final attempt = ++_attempt;
    final controller = WebViewController();
    unawaited(_configure(controller, attempt));
    return controller;
  }

  bool _isCurrent(int attempt) => mounted && attempt == _attempt;

  Future<void> _configure(WebViewController controller, int attempt) async {
    // Android reports HTTP errors without saying whether they hit the page or one of its resources;
    // the page is the one whose URL onPageFinished reports next.
    final httpErrors = <Uri, int>{};
    try {
      await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
      await controller.setBackgroundColor(Colors.black);
      await controller.setNavigationDelegate(NavigationDelegate(
        onHttpError: (error) {
          final request = error.request;
          final response = error.response;
          if (request == null || response == null || response.statusCode < 400) return;
          httpErrors[request.uri.removeFragment()] = response.statusCode;
        },
        onWebResourceError: (error) {
          // Failing resources (ads, trackers) don't take the map down; iOS doesn't see them either.
          if (error.isForMainFrame == false) return;
          // A newer navigation replaced this one: the counterpart of iOS's NSURLErrorCancelled.
          if (error.errorType == WebResourceErrorType.unknown && error.description == 'net::ERR_ABORTED') return;
          _fail(attempt, _NetworkFailure(error.errorType, error.description));
        },
        onPageFinished: (url) {
          final status = httpErrors[Uri.tryParse(url)?.removeFragment()];
          httpErrors.clear();
          if (status != null) {
            _fail(attempt, _HttpFailure(status));
          } else if (_isCurrent(attempt) && _phase is _Loading) {
            setState(() => _phase = const _Loaded());
          }
        },
      ));
      await controller.loadRequest(_mapUrl);
    } on Object catch (error) {
      _fail(attempt, _SetupFailure(error));
    }
  }

  void _fail(int attempt, _Failed failure) {
    if (!_isCurrent(attempt) || _phase is _Failed) return;
    // Once the map is up, a failing link inside the site keeps the map on screen.
    if (_phase is _Loaded) {
      developer.log('Map navigation failed after load: $failure', name: 'map', level: 1000);
      return;
    }
    developer.log('The map failed to load: $failure', name: 'map', level: 1000);
    setState(() => _phase = failure);
  }

  void _retry() => setState(() {
        _phase = const _Loading();
        _controller = _load();
      });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: Hud.panel,
      appBar: HudAppBar(
        title: l10n.mapOfWashingtonDc,
        actions: [
          IconButton(
            icon: Icon(Icons.open_in_browser, color: Hud.orange),
            tooltip: l10n.openInBrowser,
            onPressed: () => openExternalLink(context, _mapUrl),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Opacity(
              opacity: _phase is _Loaded ? 1 : 0,
              child: WebViewWidget(key: ValueKey(_attempt), controller: _controller),
            ),
            switch (_phase) {
              _Loading() => const _LoadingView(),
              final _Failed failure => _FailureView(message: failure.message(l10n), onRetry: _retry),
              _Loaded() => const SizedBox.shrink(),
            },
          ],
        ),
      ),
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: Hud.orange),
            const SizedBox(height: Spacing.xs),
            Text(context.l10n.loadingMap, style: HudText.label.copyWith(color: Hud.textPrimary)),
          ],
        ),
      );
}

class _FailureView extends StatelessWidget {
  const _FailureView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Spacing.l),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: Hud.readableWidth),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.map_outlined, size: 48, color: Hud.textSecondary),
              const SizedBox(height: Spacing.s),
              Text(
                l10n.mapUnavailable,
                textAlign: TextAlign.center,
                style: HudText.title.copyWith(color: Hud.textPrimary),
              ),
              const SizedBox(height: Spacing.xs),
              Text(message, textAlign: TextAlign.center, style: HudText.label.copyWith(color: Hud.textSecondary)),
              const SizedBox(height: Spacing.l),
              FilledButton(onPressed: onRetry, child: Text(l10n.tryAgain)),
              const SizedBox(height: Spacing.xs),
              TextButton(
                onPressed: () => openExternalLink(context, _mapUrl),
                child: Text(l10n.openInBrowser),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
