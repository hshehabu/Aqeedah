import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../player/presentation/pages/lesson_page.dart';
import '../../../player/presentation/widgets/player_panel.dart';
import '../../domain/entities/lesson.dart';
import 'kitab_cover.dart';
import 'kitab_name.dart';

/// Another kitab that was begun, smaller than the one played last: the play sign goes on with it, the rest of the card
/// opens its lesson.
class OtherCard extends StatelessWidget {
  const OtherCard(this.lesson, {super.key, required this.width});

  final Lesson lesson;
  final double width;

  static const _edge = 10.0, _cover = 46.0, _gap = 10.0, _play = 40.0, _room = 6.0, _end = 6.0;
  static const _size = 15.0, _height = 21.0, _small = TextStyle(fontSize: 14, height: 20 / 14);

  /// All that is not the words.
  static const _around = _edge + _cover + _gap + _room + _play + _room + _end;

  /// How wide the card has to be for the name to stand on two lines and the number of the lesson on one.
  static double needed(BuildContext context, Lesson lesson) {
    final number = TextPainter(
      text: TextSpan(
        text: AppLocalizations.of(context).lessonN(lesson.number),
        style: DefaultTextStyle.of(context).style.merge(_small),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final below = number.width.ceilToDouble() + 1;
    number.dispose();
    return _around + math.max(below, KitabName.widthIn(context, lesson.kitab, lines: 2, size: _size, height: _height));
  }

  @override
  Widget build(BuildContext context) {
    final Lesson(:id, :kitab, :number) = lesson;
    final t = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    final shrink = KitabName.shrinkIn(
      context,
      kitab,
      width: width - _around,
      size: _size,
      height: _height,
      // Very large letters, or a very small phone: rather a line more than letters nobody can read.
      steps: const [(1.0, 2), (.93, 2), (1.0, 3), (.9, 3)],
    );
    return Material(
      color: p.card,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => LessonPage.open(context, id, asLast: true),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(_edge, _edge, _end, _edge),
          child: Row(
            children: [
              KitabCover(kitab: kitab, width: _cover, radius: 6),
              const SizedBox(width: _gap),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    KitabName(kitab, size: _size * shrink, height: _height * shrink),
                    Text(t.lessonN(number), style: _small.copyWith(color: p.muted)),
                  ],
                ),
              ),
              // A miss beside it still plays: it does not open the lesson.
              Semantics(
                button: true,
                label: t.continueLesson(number),
                child: PlayButton(lesson: lesson, size: _play, room: _room, fill: p.tint, sign: p.primary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
