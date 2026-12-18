import '../entities/lesson.dart';

/// The lesson before (-1) or after (+1) [current] in the same kitab, or null at either end.
class AdjacentLesson {
  const AdjacentLesson();

  /// Whether the two are taught from the same kitab.
  bool together(Lesson a, Lesson b) => a.kitab == b.kitab;

  Lesson? call(List<Lesson> lessons, Lesson current, int direction) {
    final i = lessons.indexOf(current) + direction;
    if (i < 0 || i >= lessons.length) return null;
    return lessons[i].kitab == current.kitab ? lessons[i] : null;
  }
}
