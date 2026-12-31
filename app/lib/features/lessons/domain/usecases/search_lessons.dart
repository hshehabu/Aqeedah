import '../entities/lesson.dart';
import 'lesson_for_page.dart';

/// What was found in a kitab: for a number the [lesson] and the [page] that have it, and the lessons that begin
/// with it; for words the topics, each with its lessons.
class FoundLessons {
  const FoundLessons({this.lesson, this.page, this.like = const [], this.topics = const []});

  final Lesson? lesson;

  /// Of the PDF, with the lesson it is read in.
  final ({int page, Lesson lesson})? page;
  final List<Lesson> like;
  final List<({String name, List<Lesson> lessons})> topics;
}

/// Finds a lesson of a kitab by its number, a page of it, or what it speaks of. Letters that look alike count as
/// one, so any keyboard will do.
class SearchLessons {
  const SearchLessons();

  FoundLessons call(String words, List<Lesson> lessons) {
    final text = _folded(words);
    if (lessons.isEmpty || text.isEmpty) return const FoundLessons();
    if (RegExp(r'\d+').firstMatch(text)?.group(0) case final digits?) {
      final n = int.tryParse(digits) ?? 0;
      final page = n - lessons.first.kitab.pageOffset;
      final readIn = const LessonForPage()(lessons, page);
      return FoundLessons(
        lesson: lessons.where((l) => l.number == n).firstOrNull,
        page: readIn == null ? null : (page: page, lesson: readIn),
        like: [
          for (final l in lessons)
            if (l.number != n && '${l.number}'.startsWith('$n')) l,
        ],
      );
    }
    final all = text.split(RegExp(r'\s+'));
    final found = <String, List<Lesson>>{};
    for (final lesson in lessons) {
      for (final name in [...lesson.topics, ...lesson.about]) {
        if (all.every(_folded(name).contains)) (found[name] ??= []).add(lesson);
      }
    }
    return FoundLessons(topics: [for (final f in found.entries) (name: f.key, lessons: f.value)]);
  }

  /// One spelling for all: no vowel signs, one alif, Western digits.
  static String _folded(String text) {
    final out = StringBuffer();
    for (final c in text.runes) {
      final kept = switch (c) {
        >= 0x64B && <= 0x65F || 0x670 || 0x640 || 0x621 => null, // vowel signs, the long line, a hamza alone
        0x622 || 0x623 || 0x625 || 0x671 => 0x627,
        0x629 => 0x647,
        0x649 || 0x626 => 0x64A,
        0x624 => 0x648,
        >= 0x660 && <= 0x669 => c - 0x660 + 0x30,
        >= 0x6F0 && <= 0x6F9 => c - 0x6F0 + 0x30,
        0xA0 || 0x3A || 0x2C || 0x60C => 0x20,
        _ => c,
      };
      if (kept != null) out.writeCharCode(kept);
    }
    return out.toString().trim();
  }
}
