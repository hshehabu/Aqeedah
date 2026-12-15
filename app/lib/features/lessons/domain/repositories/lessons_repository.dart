import '../entities/kitab.dart';
import '../entities/lesson.dart';

abstract interface class LessonsRepository {
  /// All lessons kitab by kitab, in teaching order.
  Future<List<Lesson>> all();

  /// The kitabs, in order.
  Future<List<Kitab>> kutub();
}
