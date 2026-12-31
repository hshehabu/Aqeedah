import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_icons.dart';
import '../../core/theme/app_palette.dart';
import '../../core/utils/format.dart';
import '../../core/utils/text_side.dart';
import '../../core/widgets/fading_top.dart';
import '../../core/widgets/icon_row.dart';
import '../../core/widgets/page_edges.dart';
import '../../core/widgets/page_header.dart';
import '../../core/widgets/soft_card.dart';
import '../../core/widgets/undo_message.dart';
import '../../l10n/gen/app_localizations.dart';
import '../lessons/domain/entities/lesson.dart';
import '../lessons/presentation/providers/lessons_providers.dart';
import '../player/presentation/pages/lesson_page.dart';
import '../player/presentation/player_providers.dart';
import '../progress/presentation/progress_providers.dart';
import 'bookmarks.dart';
import 'note_sheet.dart';
import '../lessons/presentation/widgets/kitab_name.dart';

/// One tap keeps this minute of [lesson] and the [page] in view; a note can be written to it at once, or later.
void addBookmark(BuildContext context, WidgetRef ref, Lesson lesson, int page) {
  final loaded = ref.read(playerProvider).lesson == lesson;
  final at = loaded
      ? ref.read(audioPlayerRepositoryProvider).position
      : ref.read(progressProvider).positionOf(lesson.id);
  final bookmark = ref.read(bookmarksProvider.notifier).add(Bookmark(lesson: lesson.id, at: at, page: page));
  final t = AppLocalizations.of(context), navigator = Navigator.of(context);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(t.bookmarkSaved),
        persist: false,
        action: SnackBarAction(label: t.writeNote, onPressed: () => showNoteSheet(navigator.context, bookmark)),
      ),
    );
}

/// The bookmarks, newest first. A tap opens the lesson at its minute and page.
class BookmarksPage extends ConsumerWidget {
  const BookmarksPage({super.key});

  static Future<void> open(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const BookmarksPage()));

  static Future<void> _go(BuildContext context, WidgetRef ref, Lesson lesson, Bookmark b) async {
    final player = ref.read(playerProvider.notifier);
    if (ref.read(playerProvider).lesson == lesson) {
      await player.seekTo(b.at);
    } else {
      ref.read(progressProvider.notifier).record(lesson.id, b.at, lesson.duration);
    }
    if (context.mounted) await LessonPage.open(context, lesson.id, kitab: true, page: b.page);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    final list = ref.watch(bookmarksProvider);
    final edge = pageEdge(context, maxWidth: listWidth);
    return Scaffold(
      resizeToAvoidBottomInset: false, // the keyboard belongs to a sheet above it
      body: SafeArea(
        left: false,
        right: false,
        bottom: false,
        child: Column(
          children: [
            PageHeader(maxWidth: listWidth, title: Text(t.bookmarks)),
            Expanded(
              child: list.isEmpty
                  ? Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: edge + 12),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(AppIcons.bookmark, size: 40, color: p.primary),
                            const SizedBox(height: 14),
                            Text(
                              t.noBookmarks,
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: p.title),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              t.bookmarksHelp,
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 14, height: 1.5, color: p.muted),
                            ),
                          ],
                        ),
                      ),
                    )
                  : FadingTop(
                      child: ListView(
                        padding: EdgeInsets.fromLTRB(edge, 4, edge, 24 + MediaQuery.paddingOf(context).bottom),
                        children: [
                          SoftCard(
                            child: Column(
                              children: [for (final (i, b) in list.indexed) _Row(bookmark: b, index: i)],
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Row extends ConsumerWidget {
  const _Row({required this.bookmark, required this.index});

  final Bookmark bookmark;
  final int index;

  static final _small = IconButton.styleFrom(
    minimumSize: const Size(40, 48),
    padding: EdgeInsets.zero,
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    final lesson = ref.watch(lessonByIdProvider(bookmark.lesson));
    if (lesson == null) return const SizedBox.shrink();
    final note = bookmark.note;
    final row = IconRow(
      icon: AppIcons.bookmark,
      title: '${t.lessonN(lesson.number)} · ${formatDuration(bookmark.at)}',
      subtitle: '${t.pageN(lesson.kitab.printedPage(bookmark.page))} · ${KitabName.of(context, lesson.kitab)}',
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // One that is there is opened by a tap on it.
          if (note.isEmpty)
            IconButton(
              tooltip: t.writeNote,
              color: p.muted,
              style: _small,
              icon: const Icon(AppIcons.pen, size: 21),
              onPressed: () => showNoteSheet(context, bookmark),
            ),
          IconButton(
            tooltip: t.deleteBookmark,
            style: _small,
            color: p.muted,
            icon: const Icon(Icons.delete_outline_rounded, size: 22),
            onPressed: () {
              final bookmarks = ref.read(bookmarksProvider.notifier)..remove(bookmark);
              showUndo(context, t.bookmarkDeleted, () => bookmarks.restore(bookmark, index), lost: true);
            },
          ),
        ],
      ),
      onTap: () => BookmarksPage._go(context, ref, lesson, bookmark),
    );
    if (note.isEmpty) return row;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        row,
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
          child: Material(
            color: p.tint,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => showNoteSheet(context, bookmark),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Text(
                  note,
                  textDirection: sideOf(note),
                  maxLines: 6,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 15, height: 1.6, color: p.body),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
