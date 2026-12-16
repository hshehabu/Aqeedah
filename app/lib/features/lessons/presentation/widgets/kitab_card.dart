import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../progress/presentation/progress_providers.dart';
import '../../domain/entities/kitab.dart';
import '../pages/kitab_page.dart';
import 'kitab_cover.dart';

/// One kitab on the home shelf: its cover, title, lesson count and progress.
class KitabCard extends ConsumerWidget {
  const KitabCard({super.key, required this.book});

  final KitabLessons book;

  static const _inset = 8.0;

  /// Height of a card that is [width] wide.
  static double heightFor(BuildContext context, double width) =>
      (width - 2 * _inset) / KitabCover.aspectRatio + _inset + MediaQuery.textScalerOf(context).scale(58) + 14;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    final kitab = book.kitab;
    final ids = book.lessons.map((l) => l.id).toSet();
    final done = ref.watch(progressProvider.select((s) => s.completed.where(ids.contains).length));
    final total = book.lessons.length;

    return Material(
      color: p.controlSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppPalette.sheetRadius),
        side: BorderSide(color: p.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => KitabPage.open(context, kitab.number),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(_inset, _inset, _inset, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Hero(
                tag: 'cover-${kitab.id}',
                child: KitabCover(kitab: kitab, radius: 8),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Long titles shrink a little instead of being cut.
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          kitab.title,
                          maxLines: 1,
                          style: TextStyle(
                            fontFamily: UiFonts.classical,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: p.title,
                            height: 1.5,
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          Text(t.lessonsInKitab(total), style: TextStyle(fontSize: 12, color: p.muted)),
                          if (done == total) ...[
                            const Spacer(),
                            Icon(Icons.check_circle_rounded, size: 16, color: p.primary),
                          ] else if (done > 0) ...[
                            const SizedBox(width: 10),
                            Expanded(
                              child: LinearProgressIndicator(
                                value: done / total,
                                minHeight: 3,
                                borderRadius: BorderRadius.circular(2),
                                backgroundColor: p.border,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
