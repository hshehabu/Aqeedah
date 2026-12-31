import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/soft_card.dart';
import '../../domain/entities/lesson.dart';
import 'lesson_tile.dart';

/// Lessons under each other on one card, as a sliver: of a long list only those in sight are built.
class LessonsCard extends StatelessWidget {
  const LessonsCard(this.lessons, {super.key});

  final List<Lesson> lessons;

  static const _between = 2.0;

  static double _rowOf(BuildContext context, Lesson lesson) => LessonTile.heightOf(context, lesson) + _between;

  /// How high the rows of [lessons] are together.
  static double heightOf(BuildContext context, Iterable<Lesson> lessons) =>
      lessons.fold(0, (sum, lesson) => sum + _rowOf(context, lesson));

  @override
  Widget build(BuildContext context) => DecoratedSliver(
    decoration: SoftCard.decoration(AppPalette.of(context)),
    sliver: SliverPadding(
      padding: const EdgeInsets.all(SoftCard.inset),
      sliver: SliverVariedExtentList(
        itemExtentBuilder: (i, _) => i < lessons.length ? _rowOf(context, lessons[i]) : null,
        delegate: _Rows(
          (_, i) => Align(
            alignment: Alignment.topCenter,
            child: LessonTile(lesson: lessons[i]),
          ),
          childCount: lessons.length,
          height: heightOf(context, lessons),
        ),
      ),
    ),
  );
}

/// The rows of a long list, which tell their [height] together: guessed from the first ones, the end of the
/// list would be somewhere else than it is, and the last lessons could not be opened at.
class _Rows extends SliverChildBuilderDelegate {
  const _Rows(super.builder, {required super.childCount, required this.height});

  final double height;

  @override
  double? estimateMaxScrollOffset(int first, int last, double from, double to) => height;
}
