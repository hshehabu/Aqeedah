import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_palette.dart';
import '../../core/utils/format.dart';
import '../../core/utils/text_side.dart';
import '../../core/widgets/app_sheet.dart';
import '../../core/widgets/page_edges.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/sheet_title.dart';
import '../../l10n/gen/app_localizations.dart';
import '../lessons/domain/entities/lesson.dart';
import '../lessons/presentation/providers/lessons_providers.dart';
import '../lessons/presentation/widgets/kitab_name.dart';
import 'bookmarks.dart';

/// The student's words about the place kept in [bookmark].
Future<void> showNoteSheet(BuildContext context, Bookmark bookmark) =>
    showAppSheet<void>(context, _NoteSheet(bookmark));

class _NoteSheet extends ConsumerStatefulWidget {
  const _NoteSheet(this.bookmark);

  final Bookmark bookmark;

  @override
  ConsumerState<_NoteSheet> createState() => _NoteSheetState();
}

class _NoteSheetState extends ConsumerState<_NoteSheet> {
  late Bookmark _bookmark = widget.bookmark;
  late final _words = TextEditingController(text: widget.bookmark.note);

  @override
  void dispose() {
    _words.dispose();
    super.dispose();
  }

  /// Kept with every letter: nothing is lost when the sheet is pushed away or a call comes.
  void _keep(String words) =>
      setState(() => _bookmark = ref.read(bookmarksProvider.notifier).write(_bookmark, words.trim()));

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    final lesson = ref.watch(lessonByIdProvider(_bookmark.lesson));
    final style = TextStyle(fontSize: 16, height: 1.6, color: p.body);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetTitle(t.note, gap: 2),
        if (lesson != null)
          Text(
            bookmarkPlace(context, lesson, _bookmark),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, height: 1.5, color: p.muted),
          ),
        const SizedBox(height: 14),
        TextField(
          controller: _words,
          onChanged: _keep,
          autofocus: widget.bookmark.note.isEmpty,
          minLines: isLow(context) ? 2 : 5,
          maxLines: isLow(context) ? 3 : 9,
          keyboardType: TextInputType.multiline,
          textCapitalization: TextCapitalization.sentences,
          textDirection: _words.text.isEmpty ? null : sideOf(_words.text),
          style: style,
          cursorColor: p.primary,
          decoration: InputDecoration(
            hintText: t.noteHint,
            hintStyle: style.copyWith(color: p.muted),
            filled: true,
            fillColor: p.canvas,
            contentPadding: const EdgeInsets.all(16),
            border: const OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(18)),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 16),
        PillButton(label: MaterialLocalizations.of(context).saveButtonLabel, onTap: () => Navigator.pop(context)),
      ],
    );
  }
}

/// "Lesson 3 · 11:40 · Page 44 · Kashf ash-Shubuhat".
String bookmarkPlace(BuildContext context, Lesson lesson, Bookmark b) {
  final t = AppLocalizations.of(context);
  return [
    t.lessonN(lesson.number),
    formatDuration(b.at),
    t.pageN(lesson.kitab.printedPage(b.page)),
    KitabName.of(context, lesson.kitab),
  ].join(' · ');
}
