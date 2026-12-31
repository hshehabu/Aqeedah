import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../domain/entities/kitab.dart';

/// The cover of a kitab, always in the shape of a book.
class KitabCover extends StatelessWidget {
  const KitabCover({super.key, required this.kitab, this.width, this.radius = corner, this.line = true});

  static const aspectRatio = 480 / 672, corner = 12.0;

  final Kitab kitab;
  final double? width;

  /// Small: some covers have words in their corners.
  final double radius;

  /// A thin line around it: a white cover does not melt into its card.
  final bool line;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return SizedBox(
      width: width,
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: DecoratedBox(
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(radius), boxShadow: [if (line) p.coverLine]),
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
                      color: p.tint,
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
}
