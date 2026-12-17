import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/lessons_asset_data_source.dart';
import '../../data/repositories/lessons_repository_impl.dart';
import '../../domain/entities/kitab.dart';
import '../../domain/entities/lesson.dart';
import '../../domain/repositories/lessons_repository.dart';
import '../../domain/usecases/adjacent_lesson.dart';
import '../../domain/usecases/lesson_for_page.dart';
import '../../domain/usecases/group_lessons.dart';

final lessonsRepositoryProvider = Provider<LessonsRepository>(
  (ref) => LessonsRepositoryImpl(const LessonsAssetDataSource()),
);

final adjacentLessonProvider = Provider((ref) => const AdjacentLesson());
final lessonForPageProvider = Provider((ref) => const LessonForPage());

final lessonsProvider = FutureProvider<List<Lesson>>((ref) => ref.watch(lessonsRepositoryProvider).all());

final lessonByIdProvider = Provider.family<Lesson?, int>(
  (ref, id) => ref.watch(lessonsProvider).value?.where((l) => l.id == id).firstOrNull,
);

final groupByKitabProvider = Provider((ref) => const GroupByKitab());

final kutubProvider = FutureProvider<List<Kitab>>((ref) => ref.watch(lessonsRepositoryProvider).kutub());

/// Every book with its lessons, for the home list.
final kitabLessonsProvider = FutureProvider<List<KitabLessons>>((ref) async {
  final kutub = await ref.watch(kutubProvider.future);
  final lessons = await ref.watch(lessonsProvider.future);
  return ref.watch(groupByKitabProvider)(kutub, lessons);
});
