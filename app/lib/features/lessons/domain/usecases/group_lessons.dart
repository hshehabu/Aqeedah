import '../entities/kitab.dart';
import '../entities/lesson.dart';

/// Puts each lesson under its kitab.
class GroupByKitab {
  const GroupByKitab();

  List<KitabLessons> call(List<Kitab> kutub, List<Lesson> lessons) => [
    for (final k in kutub) KitabLessons(k, List.unmodifiable(lessons.where((l) => l.kitab == k))),
  ];
}

/// Puts the lessons of one kitab under its topics, in the order of the kitab. A lesson in which
/// one topic ends and the next begins is under both, so each topic is there from its beginning.
/// Empty for a kitab without topics.
class GroupByTopic {
  const GroupByTopic();

  List<TopicLessons> call(List<Lesson> lessons) {
    final groups = <String, List<Lesson>>{};
    for (final lesson in lessons) {
      for (final topic in lesson.topics) {
        (groups[topic] ??= []).add(lesson);
      }
    }
    return [for (final g in groups.entries) TopicLessons(g.key, List.unmodifiable(g.value))];
  }
}
