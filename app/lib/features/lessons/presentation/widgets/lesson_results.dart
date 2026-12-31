import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/soft_card.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../player/presentation/pages/lesson_page.dart';
import '../../domain/entities/kitab.dart';
import '../../domain/entities/lesson.dart';
import '../../domain/usecases/search_lessons.dart';
import '../providers/lessons_providers.dart';
import 'chapters_card.dart';
import 'lessons_card.dart';

/// What [words] find in a kitab, as a sliver and on the same cards as its list. A number: that lesson, the page with
/// the lesson it is read in, then the lessons that begin with it. Words: the chapters, or the lessons that speak of it.
class LessonResults extends ConsumerWidget {
  const LessonResults(this.words, {super.key, required this.book});

  final String words;
  final KitabLessons book;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final found = const SearchLessons()(words, book.lessons);
    final names = {for (final topic in found.topics) topic.name};
    final chapters = [
      for (final chapter in ref.watch(topicsProvider(book.kitab.number)))
        if (names.contains(chapter.name)) chapter,
    ];
    final speaking = {for (final topic in found.topics) ...topic.lessons};
    final cards = [
      if (found.lesson case final lesson?) LessonsCard([lesson]),
      if (found.page case (:final page, :final lesson))
        SliverToBoxAdapter(
          child: _PageFound(page: page, lesson: lesson),
        ),
      if (found.like.isNotEmpty) LessonsCard(found.like),
      if (chapters.isNotEmpty)
        SliverToBoxAdapter(
          child: ChaptersCard(
            key: ValueKey(words),
            chapters: chapters,
            // The only one: its lessons at once.
            open: {if (chapters.length == 1) chapters.single.name},
          ),
        )
      else if (speaking.isNotEmpty)
        LessonsCard([
          for (final lesson in book.lessons)
            if (speaking.contains(lesson)) lesson,
        ]),
    ];
    if (cards.isEmpty) return const SliverToBoxAdapter(child: _Nothing());
    return SliverMainAxisGroup(
      slivers: [
        for (final card in cards) ...[
          if (card != cards.first) const SliverToBoxAdapter(child: SizedBox(height: 10)),
          card,
        ],
      ],
    );
  }
}

/// A page of the kitab: it opens there, with the lesson it is read in.
class _PageFound extends StatelessWidget {
  const _PageFound({required this.page, required this.lesson});

  /// Of the PDF.
  final int page;
  final Lesson lesson;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    return SoftCard(
      child: InkWell(
        onTap: () => LessonPage.open(context, lesson.id, kitab: true, page: page),
        borderRadius: BorderRadius.circular(AppPalette.rowRadius),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(14, 8, 12, 8),
          child: Row(
            children: [
              Icon(AppIcons.book, size: 20, color: p.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.pageN(lesson.kitab.printedPage(page)),
                      style: TextStyle(fontSize: 16, height: 25 / 16, fontWeight: FontWeight.w600, color: p.title),
                    ),
                    Text(
                      t.lessonN(lesson.number),
                      style: TextStyle(fontSize: 14, height: 20 / 14, color: p.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Icon(AppIcons.forward, size: 20, color: p.icon),
            ],
          ),
        ),
      ),
    );
  }
}

class _Nothing extends StatelessWidget {
  const _Nothing();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 28),
      child: Column(
        spacing: 6,
        children: [
          Text(
            t.nothingFound,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, height: 26 / 16, fontWeight: FontWeight.w600, color: p.title),
          ),
          Text(
            t.searchHelp,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, height: 24 / 15, color: p.muted),
          ),
        ],
      ),
    );
  }
}
