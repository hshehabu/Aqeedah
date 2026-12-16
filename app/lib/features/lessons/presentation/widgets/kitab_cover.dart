import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../domain/entities/kitab.dart';

/// The cover of a kitab, always in the shape of a book.
class KitabCover extends StatelessWidget {
  const KitabCover({super.key, required this.kitab, this.width, this.radius = AppPalette.radius});

  static const aspectRatio = 480 / 672;

  final Kitab kitab;
  final double? width;
  final double radius;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: AspectRatio(
      aspectRatio: aspectRatio,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: AppPalette.of(context).border),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: Image.asset(
            kitab.cover,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.medium,
            gaplessPlayback: true,
            // Fades in only when it was not ready yet (the first launch).
            frameBuilder: (context, child, frame, ready) => ready
                ? child
                : ColoredBox(
                    color: AppPalette.of(context).secondaryNeutral,
                    child: AnimatedOpacity(
                      opacity: frame == null ? 0 : 1,
                      duration: const Duration(milliseconds: 160),
                      child: child,
                    ),
                  ),
            excludeFromSemantics: true, // the title is always written next to it
          ),
        ),
      ),
    ),
  );
}
