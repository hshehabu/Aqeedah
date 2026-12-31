import '../../lessons/domain/entities/kitab.dart';
import '../../progress/domain/entities/listening_progress.dart';
import 'kitab_stage.dart';

/// The kitabs to go on with, by their numbers: those begun and not finished, the one opened or heard last first.
class KutubGoingOn {
  const KutubGoingOn([this._stage = const StageOfKitab()]);

  final StageOfKitab _stage;

  List<int> call(List<KitabLessons> books, ListeningProgress progress) {
    final kitabOf = {
      for (final book in books)
        for (final id in book.ids) id: book.kitab.number,
    };
    final stages = {for (final book in books) book.kitab.number: _stage(book.lessons, progress)};
    final kutub = {
      // The very last one may only be open, and not heard yet.
      for (final lesson in progress.latestFirst) ?kitabOf[lesson],
      ...stages.keys.where((kitab) => stages[kitab] == KitabStage.started),
    };
    return [
      for (final kitab in kutub)
        if (stages[kitab] != KitabStage.finished) kitab,
    ];
  }
}
