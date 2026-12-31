import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/page_edges.dart';
import '../../domain/entities/kitab.dart';
import '../pages/kitab_page.dart';
import 'heard_line.dart';
import 'kitab_cover.dart';
import 'kitab_name.dart';

/// One kitab on the home shelf: its cover, the name and how much of it is heard, in the middle of a card.
class KitabCard extends StatelessWidget {
  const KitabCard({super.key, required this.book, required this.width, required this.nameHeight});

  final KitabLessons book;
  final double width;

  /// The cards beside each other are equally high: so much is kept for the longest of their names ([nameHeightOf]).
  final double nameHeight;

  static const radius = 22.0, _side = 9.0;

  static (double size, double height) _letters(BuildContext context, Kitab kitab, double width) {
    final (size, height) = isLow(context) ? (15.0, 22.0) : (16.0, 24.0);
    final shrink = KitabName.shrinkIn(
      context,
      kitab,
      width: width - 2 * _side,
      size: size,
      height: height,
      steps: KitabName.upToThreeLines,
    );
    return (size * shrink, height * shrink);
  }

  /// The room the longest name takes on a card of [width].
  static double nameHeightOf(BuildContext context, Iterable<KitabLessons> books, double width) {
    var most = 0.0;
    for (final KitabLessons(:kitab) in books) {
      final (size, height) = _letters(context, kitab, width);
      most = math.max(most, KitabName.heightIn(context, kitab, width: width - 2 * _side, size: size, height: height));
    }
    return most;
  }

  @override
  Widget build(BuildContext context) {
    final kitab = book.kitab, cover = (width * .78).roundToDouble();
    final (size, height) = _letters(context, kitab, width);
    return Material(
      color: AppPalette.of(context).card,
      borderRadius: BorderRadius.circular(radius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => KitabPage.open(context, kitab.number),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(_side, 16, _side, 14),
          child: Column(
            children: [
              KitabCover(kitab: kitab, width: cover, radius: 8),
              const SizedBox(height: 10),
              SizedBox(
                height: nameHeight,
                child: Center(
                  child: KitabName(kitab, size: size, height: height, align: TextAlign.center),
                ),
              ),
              HeardWords(book),
            ],
          ),
        ),
      ),
    );
  }
}
