import '../../lessons/domain/entities/lesson.dart';
import '../../progress/domain/entities/listening_progress.dart';

/// How far the student is with a kitab.
enum KitabStage { fresh, started, finished }

/// Started: any of its lessons was played, however short. Finished: all of them are.
class StageOfKitab {
  const StageOfKitab();

  KitabStage call(List<Lesson> lessons, ListeningProgress progress) {
    final done = progress.doneOf(lessons.map((l) => l.id));
    if (done == lessons.length) return KitabStage.finished;
    final heard = done > 0 || lessons.any((l) => progress.positionOf(l.id) > Duration.zero);
    return heard ? KitabStage.started : KitabStage.fresh;
  }
}
