import 'package:flutter_test/flutter_test.dart';
import 'package:aqeedah/features/lessons/domain/entities/kitab.dart';
import 'package:aqeedah/features/lessons/domain/entities/lesson.dart';
import 'package:aqeedah/features/progress/domain/entities/listening_progress.dart';
import 'package:aqeedah/features/study/domain/kitab_stage.dart';
import 'package:aqeedah/features/study/domain/step_by_step.dart';

void main() {
  const kitab = Kitab(number: 0, id: 'k', title: 'kitab');
  final all = [
    for (var n = 1; n <= 4; n++)
      Lesson(
        kitab: kitab,
        number: n,
        audioFile: '$n.mp4',
        duration: const Duration(minutes: 40),
        sizeBytes: 1,
        startPage: n,
      ),
  ];
  Lesson at(int n) => all[n - 1];
  const steps = StepByStep();
  const next = NextLesson();

  test('a kitab is started once anything of it was heard, and finished with all its lessons', () {
    KitabStage stage(ListeningProgress p) => const StageOfKitab()(all, p);
    expect(stage(const ListeningProgress()), KitabStage.fresh);
    expect(stage(const ListeningProgress(positions: {2: Duration(seconds: 9)})), KitabStage.started);
    // Only opened, or in another kitab (number 1).
    expect(stage(const ListeningProgress(positions: {2: Duration.zero}, lastLesson: 2)), KitabStage.fresh);
    expect(
      stage(const ListeningProgress(positions: {1002: Duration(minutes: 30)}, completed: {1001})),
      KitabStage.fresh,
    );
    expect(stage(const ListeningProgress(completed: {4})), KitabStage.started);
    expect(stage(const ListeningProgress(completed: {1, 2, 3, 4})), KitabStage.finished);
  });

  test('step by step: strictly in order, whatever was opened before', () {
    expect(steps.waiting(all, {}), {2: at(1), 3: at(1), 4: at(1)});
    expect(steps.waiting(all, {1}), {3: at(2), 4: at(2)});
    // 3 was finished out of order: it waits like the others, and then counts.
    expect(steps.waiting(all, {1, 3}), {3: at(2), 4: at(2)});
    expect(steps.waiting(all, {1, 2, 3}), isEmpty);
  });

  test('step by step: the lesson to study is the first one not finished', () {
    expect(next(all, ListeningProgress(lastLesson: 3, completed: {1}), inOrder: true), at(2));
    expect(next(all, ListeningProgress(lastLesson: 1, completed: {1, 3}), inOrder: true), at(2));
    expect(next(all, ListeningProgress(lastLesson: 2, completed: {1, 2, 3}), inOrder: true), at(4));
  });

  test('the lesson to study: the one in hand, then the one after, then the first unheard', () {
    expect(next(all, const ListeningProgress()), at(1));
    expect(next(all, const ListeningProgress(lastLesson: 3)), at(3));
    expect(next(all, ListeningProgress(lastLesson: 3, completed: {3})), at(4));
    expect(next(all, ListeningProgress(lastLesson: 4, completed: {1, 4})), at(2));
    expect(next(all, ListeningProgress(lastLesson: 4, completed: {1, 2, 3, 4})), at(4));
  });
}
