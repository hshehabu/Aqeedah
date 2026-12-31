import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../progress/presentation/progress_providers.dart';
import '../../domain/entities/kitab.dart';

/// How much of a kitab is heard: "21 lessons", then "4/21 listened", and with a check once all of it is.
class HeardWords extends ConsumerWidget {
  const HeardWords(this.book, {super.key});

  final KitabLessons book;

  static const _size = 14.0, _height = 22.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    final done = ref.watch(progressProvider.select((s) => s.doneOf(book.ids))), total = book.lessons.length;
    return SizedBox(
      // The same with and without the check, and whatever letters stand beside the numbers.
      height: MediaQuery.textScalerOf(context).scale(_size) / _size * _height,
      // On one line: smaller rather than cut.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          children: [
            if (done == total) ...[
              Icon(AppIcons.check, size: 16, color: p.primary, applyTextScaling: true),
              const SizedBox(width: 5),
            ],
            Text(
              done == total
                  ? t.heard
                  : done == 0
                  ? t.lessonsInKitab(total)
                  : t.completedCount(done, total),
              style: TextStyle(fontSize: _size, height: 20 / _size, color: p.muted),
            ),
          ],
        ),
      ),
    );
  }
}
