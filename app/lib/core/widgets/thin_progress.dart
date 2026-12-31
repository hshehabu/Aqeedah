import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

/// A thin rounded progress line. It fills from the side where reading begins.
class ThinProgress extends StatelessWidget {
  const ThinProgress(this.value, {super.key, this.height = 5, this.least = 0, this.color, this.track});

  final double value, height;

  /// So much of it is filled at any rate: what is only just begun is still to be seen.
  final double least;
  final Color? color, track;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return ConstrainedBox(
      constraints: BoxConstraints.tightFor(width: double.infinity, height: height),
      child: CustomPaint(
        painter: _Line(
          value.clamp(0.0, 1.0),
          least,
          color ?? p.primary,
          track ?? p.track,
          Directionality.of(context) == TextDirection.rtl,
        ),
      ),
    );
  }
}

class _Line extends CustomPainter {
  const _Line(this.value, this.least, this.color, this.track, this.fromRight);

  final double value, least;
  final Color color, track;
  final bool fromRight;

  @override
  void paint(Canvas canvas, Size size) {
    final corner = Radius.circular(size.height / 2);
    final whole = RRect.fromRectAndRadius(Offset.zero & size, corner);
    canvas.drawRRect(whole, Paint()..color = track);
    final filled = (size.width * value).clamp(least, size.width);
    if (filled <= 0) return;
    final part = Rect.fromLTWH(fromRight ? size.width - filled : 0, 0, filled, size.height);
    canvas
      ..clipRRect(whole)
      ..drawRRect(RRect.fromRectAndRadius(part, corner), Paint()..color = color);
  }

  @override
  bool shouldRepaint(_Line old) =>
      old.value != value ||
      old.least != least ||
      old.color != color ||
      old.track != track ||
      old.fromRight != fromRight;
}
