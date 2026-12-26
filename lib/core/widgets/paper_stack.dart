import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// A paper card, with two more showing behind it when [stacked], as in the app
/// icon.
class PaperStack extends StatelessWidget {
  const PaperStack({super.key, required this.stacked, required this.child});

  /// Space the cards behind take on every side of the front one.
  static const inset = 10.0;

  final bool stacked;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return CustomPaint(
      painter: _PaperStackPainter(
        stacked: stacked,
        paper: scheme.surfaceContainerLow,
        // Darker than the paper in both themes, so the front card stays on top.
        behind: scheme.brightness == Brightness.light
            ? scheme.surfaceContainerHighest
            : Color.lerp(scheme.surface, scheme.surfaceContainerLow, 0.4)!,
        border: scheme.outlineVariant,
      ),
      child: Padding(
        padding: EdgeInsets.all(stacked ? inset : 0),
        child: child,
      ),
    );
  }
}

class _PaperStackPainter extends CustomPainter {
  const _PaperStackPainter({
    required this.stacked,
    required this.paper,
    required this.behind,
    required this.border,
  });

  final bool stacked;
  final Color paper;
  final Color behind;
  final Color border;

  @override
  void paint(Canvas canvas, Size size) {
    final front = (Offset.zero & size).deflate(
      stacked ? PaperStack.inset : 0.5,
    );
    final card = RRect.fromRectAndRadius(
      front,
      Radius.circular(min(20, front.shortestSide * 0.16)),
    );

    void draw(Color color, double angle) {
      canvas
        ..save()
        ..translate(size.width / 2, size.height / 2)
        ..rotate(angle)
        ..translate(-size.width / 2, -size.height / 2)
        ..drawRRect(card, Paint()..color = color)
        ..drawRRect(
          card,
          Paint()
            ..style = PaintingStyle.stroke
            ..color = border,
        )
        ..restore();
    }

    if (stacked) {
      // The steepest tilt whose corners stay inside the inset.
      final tilt = 2 * PaperStack.inset / max(size.width, size.height);
      draw(behind, tilt);
      draw(behind, -tilt * 0.6);
    }
    draw(paper, 0);
  }

  @override
  bool shouldRepaint(_PaperStackPainter old) =>
      old.stacked != stacked ||
      old.paper != paper ||
      old.behind != behind ||
      old.border != border;
}

/// An icon on a small [PaperStack], for screens with nothing else to show.
class PaperIcon extends StatelessWidget {
  const PaperIcon(this.icon, {super.key});

  final IconData icon;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 96,
    child: PaperStack(
      stacked: true,
      child: Icon(icon, size: 32, color: Theme.of(context).colorScheme.primary),
    ),
  );
}
