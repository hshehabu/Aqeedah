import 'package:flutter/material.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_palette.dart';
import '../../domain/entities/kitab.dart';
import '../pages/kitab_page.dart';
import 'heard_line.dart';
import 'kitab_cover.dart';
import 'kitab_name.dart';

/// The same as a [KitabCard], lying down: a card of its own like every kitab, but more of them can be seen
/// at once.
class KitabRow extends StatelessWidget {
  const KitabRow({super.key, required this.book, required this.width});

  final KitabLessons book;

  /// Its own, known beforehand: the name is fitted into it.
  final double width;

  static const radius = 22.0, _edge = 10.0, _cover = 45.0, _gap = 14.0, _arrow = 20.0, _beforeArrow = 6.0;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final kitab = book.kitab;
    const size = 17.0, height = 26.0;
    final shrink = KitabName.shrinkIn(
      context,
      kitab,
      width: width - 2 * _edge - _cover - _gap - _beforeArrow - _arrow,
      size: size,
      height: height,
    );
    return Material(
      color: p.card,
      borderRadius: BorderRadius.circular(radius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => KitabPage.open(context, kitab.number),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: _edge, vertical: 9),
          child: Row(
            children: [
              KitabCover(kitab: kitab, width: _cover, radius: 6),
              const SizedBox(width: _gap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    KitabName(kitab, size: size * shrink, height: height * shrink),
                    HeardWords(book),
                  ],
                ),
              ),
              const SizedBox(width: _beforeArrow),
              Icon(AppIcons.forward, size: _arrow, color: p.icon),
            ],
          ),
        ),
      ),
    );
  }
}
