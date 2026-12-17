import 'dart:async';
import 'dart:developer' as developer;

import 'package:app_links/app_links.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/launch_reveal.dart';
import '../../core/l10n/l10n.dart';
import 'import/build_import_sheet.dart';

/// Opens the import sheet for every share link the app is opened with, at launch or while it
/// runs. Nothing is imported until the player picks a slot and taps Import.
class BuildLinkListener extends ConsumerStatefulWidget {
  const BuildLinkListener({required this.onImported, required this.child, super.key});

  /// Runs after a build from a link was imported, e.g. to show the calculator.
  final VoidCallback onImported;
  final Widget child;

  @override
  ConsumerState<BuildLinkListener> createState() => _BuildLinkListenerState();
}

class _BuildLinkListenerState extends ConsumerState<BuildLinkListener> {
  StreamSubscription<String>? _links;

  @override
  void initState() {
    super.initState();
    // The stream also delivers the link the app was launched with (and any that arrived before
    // this listens), so `getInitialLink` is not asked as well: it would open that link twice.
    _links = AppLinks().stringLinkStream.listen(_open, onError: _failed);
  }

  @override
  void dispose() {
    unawaited(_links?.cancel());
    super.dispose();
  }

  void _open(String link) {
    if (!mounted) return;
    ref.read(launchRevealProvider.notifier).reveal();
    unawaited(showBuildImportSheet(context, link: link, onImported: widget.onImported));
  }

  void _failed(Object error, StackTrace stackTrace) {
    developer.log('An opened link could not be received', name: 'import', error: error, stackTrace: stackTrace, level: 1000);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.theBuildDataInThisLinkCan)));
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
