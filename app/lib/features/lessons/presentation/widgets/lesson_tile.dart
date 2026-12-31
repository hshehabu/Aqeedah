import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/widgets/arabic_text.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../downloads/presentation/widgets/download_button.dart';
import '../../../player/presentation/pages/lesson_page.dart';
import '../../../player/presentation/player_providers.dart';
import '../../../progress/presentation/progress_providers.dart';
import '../../../study/presentation/study_providers.dart';
import '../../domain/entities/lesson.dart';
import 'lesson_sign.dart';

/// One lesson in a card: play (see [LessonSign]), its number, how long it is, its page, and its download (also while
/// locked), and what it is about, where the kitab has that. A tap opens it, without a sound; the one to go on with
/// stands out.
class LessonTile extends ConsumerWidget {
  const LessonTile({super.key, required this.lesson});

  final Lesson lesson;

  /// Known before it is built, so a list of many can be opened far down at once.
  static double heightOf(BuildContext context, Lesson lesson) => _row(context) + lesson.about.length * _line(context);
  static double _row(BuildContext context) => 52 + (MediaQuery.textScalerOf(context).scale(16) - 16) * 1.5;

  /// A line of what the lesson is about.
  static double _line(BuildContext context) => MediaQuery.textScalerOf(context).scale(_about) / _about * _aboutLine;
  static const _about = 14.0, _aboutLine = 23.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    final locked = ref.watch(lockedByProvider(lesson.id)) != null;
    final done = ref.watch(progressProvider.select((s) => s.completed.contains(lesson.id)));
    final heard = ref.watch(progressProvider.select((s) => s.positionOf(lesson.id)));
    // The one in the player (at its end the next, as on the small player), or else the one to study.
    final loaded = ref.watch(playerProvider.select((s) => s.lesson)), upNext = ref.watch(upNextProvider);
    final current = loaded?.kitab == lesson.kitab
        ? (upNext ?? loaded) == lesson
        : ref.watch(nextInKitabProvider(lesson.kitab.number).select((l) => l == lesson));
    final page = t.pageN(lesson.printedStartPage);
    final meta = !done && !locked && heard.inMinutes > 0
        ? '${t.minutesLeft(minutesLeft(heard, lesson.duration))} · $page'
        : '${t.minutes(minutesLeft(Duration.zero, lesson.duration))} · $page';

    return Material(
      color: current ? p.selected : Colors.transparent,
      borderRadius: BorderRadius.circular(AppPalette.rowRadius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => LessonPage.open(context, lesson.id),
        child: SizedBox(
          height: heightOf(context, lesson),
          child: Stack(
            children: [
              Container(
                height: _row(context),
                padding: const EdgeInsetsDirectional.only(start: 2, end: 2),
                child: Row(
                  children: [
                    LessonSign(lesson, here: current),
                    const SizedBox(width: 6),
                    Text(
                      t.lessonN(lesson.number),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: locked ? FontWeight.w400 : FontWeight.w600,
                        color: locked ? p.muted : p.title,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(meta, maxLines: 1, style: TextStyle(fontSize: 14, color: p.muted)),
                        ),
                      ),
                    ),
                    DownloadButton(lesson: lesson, look: DownloadLook.plain),
                  ],
                ),
              ),
              PositionedDirectional(
                start: 56,
                end: 14,
                bottom: 9,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final topic in lesson.about)
                      // A long one is shown whole, only smaller.
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: ArabicText(
                          topic,
                          size: _about,
                          height: _aboutLine,
                          bold: false,
                          color: p.muted,
                          maxLines: 1,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
