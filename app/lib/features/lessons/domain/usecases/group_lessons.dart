import '../entities/kitab.dart';
import '../entities/lesson.dart';

/// Puts each lesson under its kitab.
class GroupByKitab {
  const GroupByKitab();

  List<KitabLessons> call(List<Kitab> kutub, List<Lesson> lessons) => [
    for (final k in kutub) KitabLessons(k, List.unmodifiable(lessons.where((l) => l.kitab == k))),
  ];
}
