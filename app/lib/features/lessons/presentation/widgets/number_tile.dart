import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';

enum NumberTileState { upcoming, current, completed }

/// Round lesson number with its state: to come, current or completed.
class NumberTile extends StatelessWidget {
  const NumberTile({super.key, required this.number, required this.state, this.locked = false});

  final int number;

  final NumberTileState state;

  /// Step by step: opens after the lessons before it.
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final (fill, border, fg, width) = switch (state) {
      // A soft tint, not a solid block: a list of done lessons should stay calm.
      NumberTileState.completed => (p.secondaryNeutral, p.secondaryBorder, p.primary, 1.0),
      NumberTileState.current => (p.controlSurface, p.primaryDark, p.primaryDark, 1.8),
      NumberTileState.upcoming => (p.canvas, p.border, p.muted, 1.0),
    };
    final circle = Container(
      width: 38,
      height: 38,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fill,
        shape: BoxShape.circle,
        border: Border.all(color: border, width: width),
      ),
      child: state == NumberTileState.completed
          ? Icon(Icons.check_rounded, size: 18, color: fg)
          : Text(
              '$number',
              style: TextStyle(
                fontSize: number > 99 ? 13 : 14,
                fontWeight: state == NumberTileState.current ? FontWeight.w700 : FontWeight.w500,
                color: fg,
              ),
            ),
    );
    if (!locked) return circle;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Opacity(opacity: 0.5, child: circle),
        PositionedDirectional(
          end: -4,
          bottom: -4,
          child: Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: p.canvas,
              shape: BoxShape.circle,
              border: Border.all(color: p.border),
            ),
            child: Icon(Icons.lock_rounded, size: 11, color: p.muted),
          ),
        ),
      ],
    );
  }
}
