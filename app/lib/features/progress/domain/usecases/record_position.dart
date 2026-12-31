import '../../../lessons/domain/entities/lesson.dart';
import '../entities/listening_progress.dart';

/// Stores the position reached in a lesson, as the latest of them; marks it completed near the end. At the very end
/// the page is forgotten too: the lesson starts over, and so does the reading.
class RecordPosition {
  const RecordPosition({this.completedWithin = const Duration(minutes: 2)});

  /// With less than this left the lesson counts as finished, however long it is
  /// (it usually closes with du'a).
  final Duration completedWithin;

  ListeningProgress call(ListeningProgress current, int lesson, Duration position, Duration total) {
    final done = total > Duration.zero && total - position < completedWithin;
    final over = total > Duration.zero && position >= total - const ResumePosition().restartWithin;
    return current.copyWith(
      // Taken out first: written anew it stands at the end.
      positions: {...current.positions}
        ..remove(lesson)
        ..[lesson] = position,
      pages: over && current.pages.containsKey(lesson) ? ({...current.pages}..remove(lesson)) : current.pages,
      completed: done ? {...current.completed, lesson} : current.completed,
    );
  }
}

/// Where to start a lesson: where the student stopped, or the beginning when
/// they had (almost) finished it.
class ResumePosition {
  const ResumePosition({this.restartWithin = const Duration(seconds: 15)});

  final Duration restartWithin;

  Duration call(ListeningProgress progress, int lesson, Duration total) {
    final at = progress.positionOf(lesson);
    return at >= total - restartWithin ? Duration.zero : at;
  }
}

/// The page a lesson opens at: the one last in view, or the one it starts on. A page outside the lesson
/// (its place in the kitab was corrected since) does not count.
class ResumePage {
  const ResumePage();

  int call(ListeningProgress progress, Lesson lesson) {
    final page = progress.pages[lesson.id];
    final inside = page != null && page >= lesson.firstPage && page <= (lesson.lastPage ?? page);
    return inside ? page : lesson.startPage;
  }
}
