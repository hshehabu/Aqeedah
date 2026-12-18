import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../downloads/presentation/widgets/download_button.dart';
import '../../../player/presentation/pages/lesson_page.dart';
import '../../../player/presentation/player_providers.dart';
import '../../../progress/presentation/progress_providers.dart';
import '../../../settings/domain/entities/app_settings.dart';
import '../../../settings/presentation/settings_providers.dart';
import '../../../study/presentation/study_providers.dart';
import '../../domain/entities/lesson.dart';
import 'number_tile.dart';

/// One lesson as a card: number, start page, length and download.
class LessonTile extends ConsumerWidget {
  const LessonTile({super.key, required this.lesson});

  final Lesson lesson;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    final locked = ref.watch(lockedByProvider(lesson.id)) != null;
    // Started or finished out of order earlier: shown again when its turn comes.
    final done = ref.watch(progressProvider.select((s) => s.completed.contains(lesson.id))) && !locked;
    final listened = ref.watch(progressProvider.select((s) => s.positionOf(lesson.id)));
    final current = ref.watch(playerProvider.select((s) => s.lesson == lesson));
    final fraction = (listened.inSeconds / lesson.duration.inSeconds).clamp(0.0, 1.0);
    final pages = ref.watch(settingsProvider.select((s) => s.mode == StudyMode.kitab));
    final minutes = t.minutes(lesson.duration.inMinutes);
    final meta = pages ? '${t.pageN(lesson.printedStartPage)} · $minutes' : minutes;

    return Material(
      color: current ? p.secondaryNeutral : p.controlSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppPalette.sheetRadius),
        side: BorderSide(color: current ? p.secondaryBorder : p.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => LessonPage.open(context, lesson.id),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 6, 10),
          child: Row(
            children: [
              NumberTile(
                number: lesson.number,
                locked: locked,
                state: done
                    ? NumberTileState.completed
                    : current
                    ? NumberTileState.current
                    : NumberTileState.upcoming,
              ),
              const SizedBox(width: 14),
              Expanded(
                // Step by step: a locked lesson reads quieter; downloading still works.
                child: Opacity(
                  opacity: locked ? 0.45 : 1,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.lessonN(lesson.number),
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: p.title),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [Text(meta, maxLines: 1, style: TextStyle(fontSize: 12, color: p.muted))],
                      ),
                      if (fraction >= 0.01 && !done && !locked)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: LinearProgressIndicator(
                            value: fraction,
                            minHeight: 3,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              DownloadButton(lesson: lesson),
            ],
          ),
        ),
      ),
    );
  }
}
