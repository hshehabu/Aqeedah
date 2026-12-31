import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/preferences_provider.dart';
import '../data/progress_repository_impl.dart';
import '../domain/entities/listening_progress.dart';
import '../domain/repositories/progress_repository.dart';
import '../domain/usecases/record_position.dart';

final progressRepositoryProvider = Provider<ProgressRepository>(
  (ref) => ProgressRepositoryImpl(ref.watch(preferencesProvider)),
);

final recordPositionProvider = Provider((ref) => const RecordPosition());
final resumePositionProvider = Provider((ref) => const ResumePosition());
final resumePageProvider = Provider((ref) => const ResumePage());

final progressProvider = NotifierProvider<ProgressController, ListeningProgress>(ProgressController.new);

class ProgressController extends Notifier<ListeningProgress> {
  @override
  ListeningProgress build() => ref.watch(progressRepositoryProvider).load();

  void opened(int lesson) => _update(state.copyWith(lastLesson: lesson));

  void record(int lesson, Duration position, Duration total) =>
      _update(ref.read(recordPositionProvider)(state, lesson, position, total));

  /// [page] of the kitab is in view in [lesson].
  void turnedTo(int lesson, int page) {
    if (state.pages[lesson] != page) _update(state.copyWith(pages: {...state.pages, lesson: page}));
  }

  /// [lesson] is on the screen, with the kitab or only to listen: the card on the home page opens it so again.
  void studied(int lesson, {required bool kitab}) {
    if (state.withKitab[lesson] != kitab) _update(state.copyWith(withKitab: {...state.withKitab, lesson: kitab}));
  }

  void _update(ListeningProgress next) {
    state = next;
    ref.read(progressRepositoryProvider).save(next).ignore();
  }
}
