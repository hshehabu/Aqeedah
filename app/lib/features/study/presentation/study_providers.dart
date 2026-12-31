import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../lessons/domain/entities/lesson.dart';
import '../../lessons/presentation/providers/lessons_providers.dart';
import '../../player/domain/entities/playback.dart';
import '../../player/presentation/player_providers.dart';
import '../../progress/presentation/progress_providers.dart';
import '../../settings/presentation/settings_providers.dart';
import '../domain/going_on.dart';
import '../domain/kitab_stage.dart';
import '../domain/step_by_step.dart';

final stepByStepProvider = Provider((ref) => const StepByStep());

/// The lessons that wait for their turn; empty when step by step is off.
final _waitingProvider = Provider<Map<int, Lesson>>((ref) {
  if (!ref.watch(settingsProvider.select((s) => s.stepByStep))) return const {};
  final all = ref.watch(lessonsProvider).value ?? const [];
  return ref.read(stepByStepProvider).waiting(all, ref.watch(progressProvider.select((p) => p.completed)));
});

/// Null when lesson [id] may be opened; otherwise the open one to go on with.
final lockedByProvider = Provider.family<Lesson?, int>((ref, id) => ref.watch(_waitingProvider.select((w) => w[id])));

/// The lesson to study now (see [NextLesson]).
final nextLessonProvider = Provider<Lesson?>((ref) {
  final all = ref.watch(lessonsProvider).value;
  if (all == null) return null;
  ref.watch(progressProvider.select((p) => (p.completed, p.lastLesson)));
  final inOrder = ref.watch(settingsProvider.select((s) => s.stepByStep));
  return const NextLesson()(all, ref.read(progressProvider), inOrder: inOrder);
});

/// The lesson to study in kitab [number]; what its reminder opens. Null once it is finished.
final nextInKitabProvider = Provider.family<Lesson?, int>((ref, number) {
  final book = ref.watch(kitabProvider(number));
  if (book == null) return null;
  final ids = book.ids.toSet();
  ref.watch(progressProvider.select((p) => (p.completed, p.latestOf(ids))));
  final inOrder = ref.watch(settingsProvider.select((s) => s.stepByStep));
  return const NextLesson().inKitab(book.lessons, ref.read(progressProvider), inOrder: inOrder);
});

/// The lessons to go on with, one of every kitab that is begun and not finished ([KutubGoingOn]): that of the player
/// first, then the kitab opened or heard last. Empty before the first lesson.
final goingOnProvider = NotifierProvider<GoingOn, List<Lesson>>(GoingOn.new);

class GoingOn extends Notifier<List<Lesson>> {
  @override
  List<Lesson> build() {
    final books = ref.watch(kitabLessonsProvider).value ?? const [];
    final progress = ref.watch(progressProvider);
    final loaded = ref.watch(upNextProvider) ?? ref.watch(playerProvider.select((s) => s.lesson));
    final kutub = {?loaded?.kitab.number, ...const KutubGoingOn()(books, progress)};
    final lessons = [for (final kitab in kutub) ?ref.watch(inHandOfProvider(kitab))];
    // The last one of them is finished: the one to study after it.
    if (lessons.isNotEmpty || progress.lastLesson == null) return lessons;
    final next = ref.watch(nextLessonProvider);
    return [if (next != null) ref.watch(nextInKitabProvider(next.kitab.number)) ?? next];
  }

  /// The place in a lesson is saved every few seconds: that alone changes nothing here.
  @override
  bool updateShouldNotify(List<Lesson> previous, List<Lesson> next) => !listEquals(previous, next);
}

/// The lesson the student is at in kitab [number]: the one in the player (at its end the next one), else the one to go
/// on with. Null once the kitab is finished.
final inHandOfProvider = Provider.family<Lesson?, int>((ref, number) {
  final loaded = ref.watch(upNextProvider) ?? ref.watch(playerProvider.select((s) => s.lesson));
  return loaded?.kitab.number == number ? loaded : ref.watch(nextInKitabProvider(number));
});

/// The lesson kitab [number] offers at the top of its page: the one in hand. Once the whole kitab is heard, the one that
/// is heard again, or else the first.
final offeredInKitabProvider = Provider.family<Lesson?, int>((ref, number) {
  if (ref.watch(inHandOfProvider(number)) case final lesson?) return lesson;
  final book = ref.watch(kitabProvider(number));
  final again = book == null
      ? null
      : ref.watch(
          progressProvider.select((s) => s.latestOf({...book.ids.where((id) => s.positionOf(id) > Duration.zero)})),
        );
  return book?.lessons.where((l) => l.id == again).firstOrNull ?? book?.lessons.firstOrNull;
});

/// How far the student is with kitab [number].
final kitabStageProvider = Provider.family<KitabStage, int>((ref, number) {
  final lessons = ref.watch(kitabProvider(number))?.lessons;
  return lessons == null ? KitabStage.fresh : const StageOfKitab()(lessons, ref.watch(progressProvider));
});

/// Step by step: whether the player's next lesson waits for the one playing.
final nextLockedProvider = Provider<bool>((ref) {
  final current = ref.watch(playerProvider.select((s) => s.lesson));
  final all = ref.watch(lessonsProvider).value;
  if (current == null || all == null) return false;
  final next = ref.read(adjacentLessonProvider)(all, current, 1);
  return next != null && ref.watch(lockedByProvider(next.id)) != null;
});

/// The lesson played to its end and stopped: the one to go on with, offered in the bars
/// instead of the finished one. Null while it plays, and at the last lesson.
final upNextProvider = Provider<Lesson?>((ref) {
  final state = ref.watch(playbackStateProvider).value;
  final current = ref.watch(playerProvider.select((s) => s.lesson));
  if (current == null || state == null || state.playing || state.phase != PlaybackPhase.completed) return null;
  final all = ref.watch(lessonsProvider).value;
  final next = all == null ? null : ref.read(adjacentLessonProvider)(all, current, 1);
  return next == null || ref.watch(lockedByProvider(next.id)) != null ? null : next;
});

/// The last lesson of a kitab played to its end: its other lessons not finished yet, the
/// first of them first (none: the whole kitab is done). Null otherwise.
final kitabEndProvider = Provider<List<Lesson>?>((ref) {
  final state = ref.watch(playbackStateProvider).value;
  final current = ref.watch(playerProvider.select((s) => s.lesson));
  if (current == null || state == null || state.playing || state.phase != PlaybackPhase.completed) return null;
  final all = ref.watch(lessonsProvider).value;
  if (all == null || ref.read(adjacentLessonProvider)(all, current, 1) != null) return null;
  final done = ref.watch(progressProvider.select((p) => p.completed));
  return [
    for (final l in all)
      if (l.kitab == current.kitab && l != current && !done.contains(l.id)) l,
  ];
});
