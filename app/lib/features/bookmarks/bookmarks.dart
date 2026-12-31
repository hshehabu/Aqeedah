import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/preferences_provider.dart';

/// A place to come back to: a minute of a lesson and the page that was open, maybe with a [note].
@immutable
class Bookmark {
  const Bookmark({required this.lesson, required this.at, required this.page, this.note = ''});

  /// The lesson's id (kitab and number, see [Lesson.id]).
  final int lesson;
  final Duration at;

  /// The page of the kitab in view (1-based PDF page).
  final int page;

  /// The student's own words about it; empty: none.
  final String note;

  Bookmark withNote(String note) => Bookmark(lesson: lesson, at: at, page: page, note: note);

  Map<String, Object> toJson() => {'l': lesson, 's': at.inSeconds, 'p': page, if (note.isNotEmpty) 'n': note};

  static Bookmark? fromJson(String text) {
    try {
      final j = jsonDecode(text) as Map<String, dynamic>;
      return Bookmark(
        lesson: j['l'] as int,
        at: Duration(seconds: j['s'] as int),
        page: j['p'] as int,
        note: j['n'] as String? ?? '',
      );
    } on Object {
      return null;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is Bookmark && other.lesson == lesson && other.at == at && other.page == page && other.note == note;

  @override
  int get hashCode => Object.hash(lesson, at, page, note);
}

/// The bookmarks, newest first, kept on the phone.
final bookmarksProvider = NotifierProvider<Bookmarks, List<Bookmark>>(Bookmarks.new);

class Bookmarks extends Notifier<List<Bookmark>> {
  static const _key = 'bookmarks.v1';

  @override
  List<Bookmark> build() => [
    for (final text in ref.watch(preferencesProvider).getStringList(_key) ?? const <String>[]) ?Bookmark.fromJson(text),
  ];

  /// The same moment of the same lesson is kept once, at the top, with the note it had. Returns what was kept.
  Bookmark add(Bookmark b) {
    bool same(Bookmark old) => old.lesson == b.lesson && (old.at - b.at).inSeconds.abs() <= 5;
    final kept = b.withNote(state.where(same).map((old) => old.note).join('\n').trim());
    _set([
      kept,
      for (final old in state)
        if (!same(old)) old,
    ]);
    return kept;
  }

  /// Puts [note] in the place of the one [b] had, and returns it with that.
  Bookmark write(Bookmark b, String note) {
    final written = b.withNote(note);
    _set([for (final old in state) old == b ? written : old]);
    return written;
  }

  void remove(Bookmark b) => _set([
    for (final old in state)
      if (old != b) old,
  ]);

  /// Puts a deleted bookmark back where it was.
  void restore(Bookmark b, int at) => _set([...state]..insert(at.clamp(0, state.length), b));

  void _set(List<Bookmark> list) {
    state = list;
    ref.read(preferencesProvider).setStringList(_key, [for (final b in list) jsonEncode(b.toJson())]).ignore();
  }
}
