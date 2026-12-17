import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../theme/hud_theme.dart';

/// A rectangle with two cut corners (top-leading, bottom-trailing): the SHD panel silhouette.
class ChamferedBorder extends OutlinedBorder {
  const ChamferedBorder({this.chamfer = Hud.chamfer, super.side});

  final double chamfer;

  Path _path(Rect rect) {
    final cut = [chamfer, rect.width / 4, rect.height / 4].reduce((a, b) => a < b ? a : b);
    return Path()
      ..moveTo(rect.left + cut, rect.top)
      ..lineTo(rect.right, rect.top)
      ..lineTo(rect.right, rect.bottom - cut)
      ..lineTo(rect.right - cut, rect.bottom)
      ..lineTo(rect.left, rect.bottom)
      ..lineTo(rect.left, rect.top + cut)
      ..close();
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _path(rect);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) => _path(rect.deflate(side.width));

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none) return;
    canvas.drawPath(_path(rect.deflate(side.width / 2)), side.toPaint());
  }

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(side.width);

  @override
  ChamferedBorder scale(double t) => ChamferedBorder(chamfer: chamfer * t, side: side.scale(t));

  @override
  ChamferedBorder copyWith({BorderSide? side, double? chamfer}) =>
      ChamferedBorder(chamfer: chamfer ?? this.chamfer, side: side ?? this.side);
}

/// Solid content panel. Every text and number sits on one of these, never on the video.
class HudPanel extends StatelessWidget {
  const HudPanel({required this.child, this.padding = Spacing.m, super.key});

  final Widget child;
  final double padding;

  @override
  Widget build(BuildContext context) {
    final highContrast = MediaQuery.highContrastOf(context);
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(padding),
      decoration: ShapeDecoration(
        color: Hud.panel.withValues(alpha: highContrast ? 1 : Hud.panelOpacity),
        shape: ChamferedBorder(
          side: BorderSide(color: Hud.hairline, width: highContrast ? 2 : 1),
        ),
      ),
      // Ink paints on the nearest Material; without this one it lands under the panel's fill.
      child: Material(type: MaterialType.transparency, child: child),
    );
  }
}

/// Translucent surface for controls only (chips, small buttons): a blurred dark tint, solid with
/// high contrast on.
class HudGlass extends StatelessWidget {
  const HudGlass({required this.child, this.radius = Hud.chipRadius, super.key});

  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: const BorderSide(color: Color(0x1FFFFFFF)),
    );
    if (MediaQuery.highContrastOf(context)) {
      return DecoratedBox(
        decoration: ShapeDecoration(color: Hud.panel, shape: shape),
        child: child,
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: DecoratedBox(
          decoration: ShapeDecoration(color: Colors.black.withValues(alpha: 0.55), shape: shape),
          child: child,
        ),
      ),
    );
  }
}

/// Orange corner brackets, drawn around the hero readout.
class HudBrackets extends StatelessWidget {
  const HudBrackets({this.length = 14, this.lineWidth = 3, super.key});

  final double length;
  final double lineWidth;

  @override
  Widget build(BuildContext context) =>
      ExcludeSemantics(child: CustomPaint(painter: _BracketsPainter(length, lineWidth, Hud.orange)));
}

class _BracketsPainter extends CustomPainter {
  _BracketsPainter(this.length, this.lineWidth, this.color);

  final double length;
  final double lineWidth;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = lineWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.square;
    canvas.drawPath(
      Path()
        ..moveTo(0, length)
        ..lineTo(0, 0)
        ..lineTo(length, 0)
        ..moveTo(size.width - length, size.height)
        ..lineTo(size.width, size.height)
        ..lineTo(size.width, size.height - length),
      paint,
    );
  }

  @override
  bool shouldRepaint(_BracketsPainter old) => old.length != length || old.lineWidth != lineWidth || old.color != color;
}

class HudSectionHeader extends StatelessWidget {
  const HudSectionHeader(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Container(
      padding: const EdgeInsets.all(Spacing.xs),
      decoration: ShapeDecoration(
        color: Hud.panel.withValues(alpha: Hud.panelOpacity),
        shape: const StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 4, height: 18, color: Hud.orange),
          const SizedBox(width: Spacing.xs),
          Flexible(
            child: Text(
              title.toUpperCase(),
              style: HudText.headline.copyWith(letterSpacing: 1, color: Hud.textPrimary),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Section header inside a sheet, where the sheet already provides the solid background.
class SheetSectionHeader extends StatelessWidget {
  const SheetSectionHeader(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(title, style: HudText.headline.copyWith(letterSpacing: 1, color: Hud.textPrimary)),
  );
}

/// Selectable chip: orange fill with a black bold label when selected (white on orange fails
/// contrast), glass with a white label otherwise.
class HudChip extends StatelessWidget {
  const HudChip({
    required this.title,
    required this.isSelected,
    required this.onPressed,
    this.subtitle,
    this.icon,
    this.accent,
    super.key,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Color? accent;
  final bool isSelected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final foreground = isSelected ? Colors.black : Hud.textPrimary;
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: Spacing.s, vertical: Spacing.xs),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 36),
        child: Row(
          mainAxisAlignment: subtitle == null ? MainAxisAlignment.center : MainAxisAlignment.start,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 20, color: isSelected ? Colors.black : (accent ?? Hud.textPrimary)),
              const SizedBox(width: Spacing.xs),
            ],
            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: HudText.label.copyWith(color: foreground)),
                  if (subtitle != null) Text(subtitle!, style: HudText.caption.copyWith(color: foreground)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    return Semantics(
      button: true,
      selected: isSelected,
      // The ink sits in a Material above the chip's fill; under it the opaque fill would hide it.
      child: Stack(
        children: [
          Positioned.fill(
            child: isSelected
                ? DecoratedBox(
                    decoration: BoxDecoration(color: Hud.orange, borderRadius: BorderRadius.circular(Hud.chipRadius)),
                  )
                : const HudGlass(child: SizedBox.expand()),
          ),
          Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(Hud.chipRadius),
              onTap: onPressed,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 52, minWidth: double.infinity),
                child: content,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
