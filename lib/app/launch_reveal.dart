import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Cold-start choreography: the background video plays on its own for a few seconds, then the
/// calculator panels fade and slide in one after another. Runs once per process.
class LaunchReveal extends Notifier<bool> {
  static const showcaseDuration = Duration(seconds: 3);

  Timer? _pending;

  @override
  bool build() {
    ref.onDispose(() => _pending?.cancel());
    return false;
  }

  void start({Duration delay = showcaseDuration}) {
    if (state || _pending != null) return;
    _pending = Timer(delay, reveal);
  }

  void reveal() {
    _pending?.cancel();
    _pending = null;
    state = true;
  }
}

final launchRevealProvider = NotifierProvider<LaunchReveal, bool>(LaunchReveal.new);

/// Hidden until the launch showcase ends; [order] staggers the entrance top to bottom.
class RevealOnLaunch extends ConsumerStatefulWidget {
  const RevealOnLaunch({required this.order, required this.child, super.key});

  final int order;
  final Widget child;

  @override
  ConsumerState<RevealOnLaunch> createState() => _RevealOnLaunchState();
}

class _RevealOnLaunchState extends ConsumerState<RevealOnLaunch> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );
  Timer? _delay;

  @override
  void initState() {
    super.initState();
    if (ref.read(launchRevealProvider)) _controller.value = 1;
  }

  @override
  void dispose() {
    _delay?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _animateIn(bool reduceMotion) {
    if (reduceMotion) {
      _controller.duration = const Duration(milliseconds: 250);
      _controller.forward().ignore();
      return;
    }
    _delay = Timer(Duration(milliseconds: widget.order * 90), () => _controller.forward().ignore());
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    ref.listen(launchRevealProvider, (previous, revealed) {
      if (revealed && previous != true) _animateIn(reduceMotion);
    });
    final revealed = ref.watch(launchRevealProvider);
    return ExcludeSemantics(
      excluding: !revealed,
      child: FadeTransition(
        opacity: _controller,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final progress = Curves.easeOutBack.transform(_controller.value).clamp(0.0, 1.1);
            return Transform.translate(
              offset: Offset(0, reduceMotion ? 0 : 36 * (1 - progress)),
              child: child,
            );
          },
          child: widget.child,
        ),
      ),
    );
  }
}
