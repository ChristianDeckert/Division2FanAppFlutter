import 'package:material_ui/material_ui.dart';

/// A number whose changed digits roll to the new value, like SwiftUI's `.numericText(value:)`
/// transition: upwards when the value grows, downwards when it shrinks. Reads as one text.
class RollingNumberText extends StatefulWidget {
  const RollingNumberText(this.text, {required this.value, required this.style, super.key});

  final String text;
  final double value;
  final TextStyle style;

  @override
  State<RollingNumberText> createState() => _RollingNumberTextState();
}

class _RollingNumberTextState extends State<RollingNumberText> {
  bool _rollsUp = true;

  @override
  void didUpdateWidget(RollingNumberText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) _rollsUp = widget.value > oldWidget.value;
  }

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 350);
    final characters = widget.text.characters.toList();
    return Semantics(
      label: widget.text,
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (index, character) in characters.indexed)
              _RollingCharacter(
                // Counted from the end, so the ones digit stays the ones digit when the number grows.
                key: ValueKey(characters.length - index),
                character: character,
                rollsUp: _rollsUp,
                duration: duration,
                style: widget.style,
              ),
          ],
        ),
      ),
    );
  }
}

class _RollingCharacter extends StatelessWidget {
  const _RollingCharacter({
    required this.character,
    required this.rollsUp,
    required this.duration,
    required this.style,
    super.key,
  });

  final String character;
  final bool rollsUp;
  final Duration duration;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final incomingKey = ValueKey(character);
    final travel = rollsUp ? 0.6 : -0.6;
    return AnimatedSwitcher(
      duration: duration,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        // The outgoing character runs the animation backwards, so it needs the opposite start to
        // leave on the far side.
        final start = child.key == incomingKey ? travel : -travel;
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween(begin: Offset(0, start), end: Offset.zero).animate(animation),
            child: child,
          ),
        );
      },
      child: Text(character, key: incomingKey, style: style, maxLines: 1),
    );
  }
}
