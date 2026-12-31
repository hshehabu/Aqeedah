import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/widgets/thin_progress.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../player/presentation/pages/lesson_page.dart';
import '../../../player/presentation/player_providers.dart';
import '../../../player/presentation/widgets/player_panel.dart';
import '../../../progress/presentation/progress_providers.dart';
import '../../domain/entities/lesson.dart';
import 'kitab_cover.dart';

/// The lesson to go on with, at the top of the page of its kitab. As on the home page the play button plays it right
/// here, and the rest of the card opens it the way it was studied last.
class LessonInHandCard extends ConsumerWidget {
  const LessonInHandCard(this.lesson, {super.key, required this.begun});

  final Lesson lesson;

  /// Something of the kitab was heard already.
  final bool begun;

  static const _room = 8.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Lesson(:id, :kitab, :number) = lesson;
    final loaded = ref.watch(playerProvider.select((s) => s.lesson == lesson));
    final failed = loaded && ref.watch(playerProvider.select((s) => s.failed));
    final playing = loaded && ref.watch(playbackStateProvider.select((s) => s.value?.playing ?? false));
    final t = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    final label = begun ? t.continueLesson(number) : t.startLesson(number);
    return Material(
      color: p.tonal,
      borderRadius: BorderRadius.circular(AppPalette.cardRadius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => LessonPage.open(context, id, asLast: true),
        child: LayoutBuilder(
          builder: (context, box) {
            // On a narrow phone all a little smaller, as on the home page.
            final narrow = box.maxWidth < 335, edge = narrow ? 12.0 : 14.0;
            return Padding(
              padding: EdgeInsetsDirectional.fromSTEB(edge, 14, (narrow ? 12 : 16) - _room, 14),
              child: Row(
                children: [
                  KitabCover(kitab: kitab, width: narrow ? 58 : 66, radius: 8),
                  SizedBox(width: edge),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          playing ? t.lessonN(number) : label,
                          style: TextStyle(fontSize: 17, height: 27 / 17, fontWeight: FontWeight.w600, color: p.title),
                        ),
                        const SizedBox(height: 2),
                        _Rest(lesson),
                        if (failed)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              t.playbackFailed,
                              style: TextStyle(fontSize: 14, height: 20 / 14, color: p.destructive),
                            ),
                          ),
                      ],
                    ),
                  ),
                  // A miss beside it still plays: it does not open the lesson.
                  Semantics(
                    button: true,
                    label: label,
                    child: PlayButton(lesson: lesson, size: narrow ? 48 : 54, room: _room),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// "28 min left" and a line; before the beginning how long the lesson is and its page. By itself, for while the lesson
/// plays nothing else on the card changes.
class _Rest extends ConsumerWidget {
  const _Rest(this.lesson);

  final Lesson lesson;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    final Lesson(:id, :duration) = lesson;
    final loaded = ref.watch(playerProvider.select((s) => s.lesson == lesson));
    final int seconds =
        (loaded ? ref.watch(positionProvider.select((s) => s.value?.inSeconds)) : null) ??
        ref.watch(progressProvider.select<int>((s) => s.positionOf(id).inSeconds));
    final left = minutesLeft(Duration(seconds: seconds), duration);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          seconds > 0 ? t.minutesLeft(left) : '${t.minutes(left)} · ${t.pageN(lesson.printedStartPage)}',
          style: TextStyle(fontSize: 14, height: 21 / 14, color: p.muted),
        ),
        if (seconds > 0) ...[
          const SizedBox(height: 8),
          ThinProgress(seconds / duration.inSeconds, height: 4, least: 8),
        ],
      ],
    );
  }
}
