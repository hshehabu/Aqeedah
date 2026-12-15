import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../progress/presentation/progress_providers.dart';
import '../../domain/entities/kitab.dart';
import '../pages/kitab_page.dart';
import 'number_tile.dart';

/// One kitab on the home list: title, lesson count and progress.
class KitabTile extends ConsumerWidget {
  const KitabTile({super.key, required this.book});

  final KitabLessons book;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    final kitab = book.kitab;
    final numbers = book.lessons.map((l) => l.id).toSet();
    final done = ref.watch(progressProvider.select((s) => s.completed.where(numbers.contains).length));
    final current = ref.watch(progressProvider.select((s) => numbers.contains(s.lastLesson)));
    final allDone = done == book.lessons.length;

    return InkWell(
      onTap: () => KitabPage.open(context, kitab.number),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 12, 12),
        child: Row(
          children: [
            NumberTile(
              number: kitab.number,
              state: allDone
                  ? NumberTileState.completed
                  : current
                  ? NumberTileState.current
                  : NumberTileState.upcoming,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    kitab.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: UiFonts.classical,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: p.title,
                      height: 1.5,
                    ),
                  ),
                  Text(
                    t.lessonsInKitab(book.lessons.length),
                    style: TextStyle(fontSize: 12, color: p.muted),
                  ),
                  if (done > 0 && !allDone)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: LinearProgressIndicator(
                        value: done / book.lessons.length,
                        minHeight: 3,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                ],
              ),
            ),
            // Mirrors itself in right-to-left languages.
            Icon(Icons.chevron_right_rounded, color: p.muted),
          ],
        ),
      ),
    );
  }
}
