import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

/// A thin straight progress line over the whole upper edge of a bar. From left to right in every language, like
/// the place in a lesson everywhere.
class EdgeProgress extends StatelessWidget {
  const EdgeProgress(this.value, {super.key, required this.child});

  final double value;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return CustomPaint(foregroundPainter: _EdgeLine(value.clamp(0.0, 1.0), p.primary, p.track), child: child);
  }
}

class _EdgeLine extends CustomPainter {
  const _EdgeLine(this.value, this.color, this.track);

  static const _thick = 3.0;

  final double value;
  final Color color, track;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, _thick), Paint()..color = track);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width * value, _thick), Paint()..color = color);
  }

  @override
  bool shouldRepaint(_EdgeLine old) => old.value != value || old.color != color || old.track != track;
}
