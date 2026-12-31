import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/widgets/page_edges.dart';
import '../../../../core/widgets/thin_progress.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../player/presentation/pages/lesson_page.dart';
import '../../../player/presentation/player_providers.dart';
import '../../../player/presentation/widgets/player_panel.dart';
import '../../../progress/presentation/progress_providers.dart';
import '../../domain/entities/lesson.dart';
import 'kitab_cover.dart';
import 'kitab_name.dart';

/// The kitab played last, laid out as in Bulugh, and the one thing on the home page in the full colour of the app: its
/// lesson and how much of it is left. The play button plays it right here, and opens nothing; the rest of the card
/// opens the lesson, the way it was studied last.
class ContinueCard extends ConsumerWidget {
  const ContinueCard(this.lesson, {super.key, required this.width});

  final Lesson lesson;

  /// Its own, known beforehand: the name is fitted into it.
  final double width;

  static const _arrow = 18.0, _room = 8.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Lesson(:id, :kitab, :number) = lesson;
    final loaded = ref.watch(playerProvider.select((s) => s.lesson == lesson));
    final failed = loaded && ref.watch(playerProvider.select((s) => s.failed));
    final playing = loaded && ref.watch(playbackStateProvider.select((s) => s.value?.playing ?? false));
    final begun = ref.watch(progressProvider.select((s) => s.positionOf(id) > Duration.zero));
    final t = AppLocalizations.of(context);
    final p = AppPalette.of(context);

    // On a narrow phone all a little smaller, so that the lesson and its time still stand on one line.
    final narrow = width < 335;
    final cover = isLow(context) ? 54.0 : (narrow ? 58.0 : 66.0), play = narrow ? 48.0 : 54.0;
    final edge = narrow ? 12.0 : 14.0, end = narrow ? 12.0 : 16.0;
    const size = 17.5, height = 27.0;
    final shrink = KitabName.shrinkIn(
      context,
      kitab,
      width: width - 2 * edge - cover - 4 - _arrow - _room - play - end,
      size: size,
      height: height,
      steps: const [...KitabName.oneOrTwoLines, (.9, 3)],
    );

    return Material(
      color: p.hero,
      borderRadius: BorderRadius.circular(AppPalette.cardRadius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => LessonPage.open(context, id, asLast: true),
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(edge, 14, end - _room, 14),
          child: Row(
            children: [
              KitabCover(kitab: kitab, width: cover, radius: 8, line: false),
              SizedBox(width: edge),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Line(
                      Text(
                        playing
                            ? t.nowPlaying
                            : begun
                            ? t.continueLearning
                            : t.nextLesson,
                        style: TextStyle(fontSize: 14, height: 20 / 14, color: p.onHeroMuted),
                      ),
                    ),
                    const SizedBox(height: 2),
                    // The arrow: a tap here leads into the lesson.
                    Row(
                      children: [
                        Flexible(
                          child: KitabName(kitab, size: size * shrink, height: height * shrink, color: p.onHero),
                        ),
                        const SizedBox(width: 4),
                        Icon(AppIcons.forward, size: _arrow, color: p.onHeroMuted),
                      ],
                    ),
                    const SizedBox(height: 2),
                    _TimeLeft(lesson),
                    if (failed)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          t.playbackFailed,
                          style: TextStyle(fontSize: 14, height: 20 / 14, color: p.onHero),
                        ),
                      ),
                  ],
                ),
              ),
              // A miss beside it still plays: it does not open the lesson.
              Semantics(
                button: true,
                label: begun ? t.continueLesson(number) : t.startLesson(number),
                child: PlayButton(lesson: lesson, size: play, room: _room, fill: p.heroButton, sign: p.onHeroButton),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// On one line: large letters on a small phone get smaller rather than cut or broken.
class _Line extends StatelessWidget {
  const _Line(this.text);

  final Widget text;

  @override
  Widget build(BuildContext context) => FittedBox(fit: BoxFit.scaleDown, child: text);
}

/// "Lesson 30 · 29 min left" and a line; before the beginning only how long the lesson is. By itself, for while the
/// lesson plays nothing else on the card changes.
class _TimeLeft extends ConsumerWidget {
  const _TimeLeft(this.lesson);

  final Lesson lesson;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    final Lesson(:id, :number, :duration) = lesson;
    final loaded = ref.watch(playerProvider.select((s) => s.lesson == lesson));
    final int seconds =
        (loaded ? ref.watch(positionProvider.select((s) => s.value?.inSeconds)) : null) ??
        ref.watch(progressProvider.select<int>((s) => s.positionOf(id).inSeconds));
    final left = minutesLeft(Duration(seconds: seconds), duration);
    final style = TextStyle(fontSize: 15, height: 22 / 15, fontWeight: FontWeight.w600, color: p.onHero);
    final time = TextSpan(
      text: seconds > 0 ? t.minutesLeft(left) : t.minutes(left),
      style: TextStyle(fontWeight: FontWeight.w400, color: p.onHeroMuted),
    );
    final both = TextSpan(
      text: t.lessonN(number),
      children: [
        TextSpan(text: ' · ', style: time.style),
        time,
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, box) {
            final painter = TextPainter(
              text: TextSpan(style: DefaultTextStyle.of(context).style.merge(style), children: [both]),
              textDirection: Directionality.of(context),
              textScaler: MediaQuery.textScalerOf(context),
            )..layout();
            final fits = painter.width <= box.maxWidth;
            painter.dispose();
            // Without room for both the time stands below, whole.
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final line in fits ? [both] : [TextSpan(text: t.lessonN(number)), time])
                  _Line(Text.rich(line, style: style)),
              ],
            );
          },
        ),
        if (seconds > 0) ...[
          const SizedBox(height: 8),
          ThinProgress(seconds / duration.inSeconds, height: 4, least: 8, color: p.onHero, track: p.heroTrack),
        ],
      ],
    );
  }
}
