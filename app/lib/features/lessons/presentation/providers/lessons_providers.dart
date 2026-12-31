import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../settings/presentation/settings_providers.dart';
import '../../data/datasources/lessons_asset_data_source.dart';
import '../../data/repositories/lessons_repository_impl.dart';
import '../../domain/entities/kitab.dart';
import '../../domain/entities/lesson.dart';
import '../../domain/repositories/lessons_repository.dart';
import '../../domain/usecases/adjacent_lesson.dart';
import '../../domain/usecases/lesson_for_page.dart';
import '../../domain/usecases/group_lessons.dart';
import '../../domain/usecases/shelf_order.dart';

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

/// Every book with its lessons, in the order of study.
final kitabLessonsProvider = FutureProvider<List<KitabLessons>>((ref) async {
  final kutub = await ref.watch(kutubProvider.future);
  final lessons = await ref.watch(lessonsProvider.future);
  return ref.watch(groupByKitabProvider)(kutub, lessons);
});

/// The same as the student arranged them, for the home page and wherever the kitabs are listed.
final shelfProvider = Provider<AsyncValue<List<KitabLessons>>>((ref) {
  final order = ref.watch(settingsProvider.select((s) => s.kitabOrder));
  return ref.watch(kitabLessonsProvider).whenData((books) => const ShelfOrder()(books, order));
});

/// One kitab with its lessons.
final kitabProvider = Provider.family<KitabLessons?, int>(
  (ref, number) => ref.watch(kitabLessonsProvider).value?.where((k) => k.kitab.number == number).firstOrNull,
);

/// The topics of a kitab, each with its lessons; empty where it is shown without them.
final topicsProvider = Provider.family<List<TopicLessons>, int>((ref, kitab) {
  return const GroupByTopic()(ref.watch(kitabProvider(kitab))?.lessons ?? const []);
});
