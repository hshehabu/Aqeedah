import 'dart:convert';
import 'dart:io';

import 'package:aqeedah/core/utils/format.dart';
import 'package:aqeedah/core/config/app_config.dart';
import 'package:aqeedah/features/lessons/data/models/lesson_mapper.dart';
import 'package:aqeedah/features/lessons/domain/entities/kitab.dart';
import 'package:aqeedah/features/lessons/domain/entities/lesson.dart';
import 'package:aqeedah/features/lessons/domain/usecases/adjacent_lesson.dart';
import 'package:aqeedah/features/lessons/domain/usecases/group_lessons.dart';
import 'package:aqeedah/features/lessons/domain/usecases/shelf_order.dart';
import 'package:aqeedah/features/lessons/domain/usecases/lesson_for_page.dart';
import 'package:aqeedah/features/player/domain/usecases/build_audio_track.dart';
import 'package:aqeedah/features/progress/domain/entities/listening_progress.dart';
import 'package:aqeedah/features/progress/domain/usecases/record_position.dart';
import 'package:flutter_test/flutter_test.dart';

const _first = Kitab(number: 1, id: 'droos', title: 'a');
const _second = Kitab(number: 2, id: 'shubuhat', title: 'b', pageOffset: 3);

Lesson _lesson(Kitab kitab, int n, int page) => Lesson(
  kitab: kitab,
  number: n,
  audioFile: '${kitab.id}/${n.toString().padLeft(3, '0')}.mp3',
  duration: const Duration(minutes: 45),
  sizeBytes: 1,
  startPage: page,
);

void main() {
  final lessons = [_lesson(_first, 1, 5), _lesson(_first, 2, 9), _lesson(_second, 1, 2), _lesson(_second, 2, 7)];

  group('lesson', () {
    test('ids never collide between kitabs', () {
      expect(lessons.map((l) => l.id), [1001, 1002, 2001, 2002]);
      expect(lessons.map((l) => l.localName), ['1001.mp3', '1002.mp3', '2001.mp3', '2002.mp3']);
      expect(lessons.toSet(), hasLength(4));
    });
    test('shows the page number printed in the book', () {
      expect(lessons[0].printedStartPage, 5);
      expect(lessons[2].printedStartPage, 5);
    });
  });

  test('AdjacentLesson stays inside the kitab', () {
    const adjacent = AdjacentLesson();
    expect(adjacent(lessons, lessons[0], -1), isNull);
    expect(adjacent(lessons, lessons[0], 1), lessons[1]);
    expect(adjacent(lessons, lessons[1], 1), isNull);
    expect(adjacent(lessons, lessons[2], -1), isNull);
    expect(adjacent(lessons, lessons[3], 1), isNull);
  });

  test('GroupByKitab', () {
    final books = const GroupByKitab()(const [_first, _second], lessons);
    expect(books.map((b) => b.lessons.map((l) => l.id).toList()).toList(), [
      [1001, 1002],
      [2001, 2002],
    ]);
  });

  test('ShelfOrder', () {
    final books = [
      for (final n in [1, 2, 7, 3]) KitabLessons(Kitab(number: n, id: 'k$n', title: '$n'), const []),
    ];
    List<int> shelf(List<int> order) => [for (final b in const ShelfOrder()(books, order)) b.kitab.number];
    expect(shelf([]), [1, 2, 7, 3]);
    expect(shelf([3, 7, 2, 1]), [3, 7, 2, 1]);
    expect(shelf([3, 2, 1]), [3, 2, 7, 1]); // 7 came with a later version: after 2, as in the order of study
    expect(shelf([3, 7, 2]), [1, 3, 7, 2]);
    expect(shelf([9, 3, 3, 1, 2, 7]), [3, 1, 2, 7]); // what is not there, or twice, does no harm
  });

  test('the bundled catalogue is complete', () {
    final json = jsonDecode(File('assets/data/lessons.json').readAsStringSync()) as Map<String, dynamic>;
    final kutub = (json['kutub'] as List).cast<Map<String, dynamic>>().map(kitabFromJson).toList();
    for (final k in kutub) {
      expect(File(k.cover).existsSync(), isTrue, reason: k.id);
      expect(File(ContentConfig.nowPlayingAsset(k.id)).existsSync(), isTrue, reason: k.id);
    }
    final byNumber = {for (final k in kutub) k.number: k};
    final all = (json['lessons'] as List).cast<Map<String, dynamic>>().map((j) => lessonFromJson(j, byNumber)).toList();
    expect(
      {for (final b in const GroupByKitab()(kutub, all)) b.kitab.id: b.lessons.length},
      {
        'droos': 7,
        'thalatha': 7,
        'shubuhat': 21,
        'usul-sunnah': 8,
        'wasitiyya': 20,
        'ubudiyyah': 37,
        'ahbash': 7,
        'barbahari': 45,
        'jahiliya': 70,
        'tahawiya': 119,
        'fath-majeed': 198,
      },
    );
    expect(all.map((l) => l.id).toSet(), hasLength(539));
    for (final k in kutub) {
      // Downloaded on first open, so it must not also weigh down the app; and only the very file the markers were
      // measured on is taken.
      expect(k.isRemote, isTrue, reason: k.id);
      expect(File(k.asset).existsSync(), isFalse, reason: k.asset);
    }
    for (final (i, l) in all.indexed) {
      expect(l.duration.inMinutes, greaterThan(5), reason: '${l.id}');
      expect(l.sizeBytes, greaterThan(500000), reason: '${l.id}');
      expect(l.printedStartPage, greaterThan(0));
      if (i > 0 && all[i - 1].kitab == l.kitab) {
        expect(l.number, all[i - 1].number + 1);
        expect(l.startPage, greaterThanOrEqualTo(all[i - 1].startPage), reason: '${l.id}');
        // On a shared page the marker must sit below the one before (moving one start can leave the next behind it).
        if (l.startPage == all[i - 1].startPage && l.startLine != null && all[i - 1].startLine != null) {
          expect(l.startLine!.top, greaterThan(all[i - 1].startLine!.top), reason: '${l.id}');
        }
      }
      // Footnotes kept clear only below the next lesson's start, on this lesson's last page.
      if (l.footnotesTop case final foot?) {
        final next = all[i + 1];
        expect(next.kitab, l.kitab, reason: '${l.id}');
        expect(next.startPage, l.lastPage, reason: '${l.id}');
        expect(foot, greaterThan(next.startLine!.top), reason: '${l.id}');
      }
    }
    expect(all.where((l) => l.footnotesTop != null), hasLength(298));
    // Tahawiyya 1, 83, 98 and 106 stop before the next lesson starts; the pages between are read in no lesson, and the
    // reader says so. Masail al-Jahiliyya 12 goes on past it: the next one reads that page's text again.
    final ended = all.where((l) => l.endLine != null).toList();
    expect(ended.map((l) => l.id), [9012, 10001, 10083, 10098, 10106]);
    for (final l in ended) {
      final next = all[all.indexOf(l) + 1];
      expect(l.footnotesTop, isNull);
      if (l.id == 9012) {
        expect((next.startPage, l.lastPage), (60, 61));
        continue;
      }
      expect(l.lastPage, lessThan(next.startPage - 1));
      final kitab = all.where((x) => x.kitab == l.kitab);
      for (var page = l.lastPage! + 1; page < next.startPage; page++) {
        expect(const LessonForPage()(kitab, page), isNull, reason: 'page $page');
      }
      expect(const LessonForPage()(kitab, l.lastPage!), l);
    }
    // Kashf ash-Shubuhat: from its third lesson on he first reads more of the text, then explains from where he had
    // stopped, on earlier pages. They belong to the lesson too, and never reach behind the lesson before.
    final early = all.where((l) => l.pagesFrom != null).toList();
    expect(early.map((l) => l.kitab.id).toSet(), {'shubuhat'});
    expect(early.length, greaterThan(12));
    for (final l in early) {
      final before = all[all.indexOf(l) - 1];
      expect(l.firstPage, inInclusiveRange(before.firstPage, l.startPage - 1), reason: '${l.id}');
    }
    for (final l in all.where((l) => l.pagesFrom == null)) {
      expect(l.firstPage, l.startPage);
    }
  });

  group('progress', () {
    const record = RecordPosition();
    const resume = ResumePosition();
    const total = Duration(minutes: 40);

    test('records position without completing early', () {
      final p = record(const ListeningProgress(), 7, const Duration(minutes: 10), total);
      expect(p.positionOf(7), const Duration(minutes: 10));
      expect(p.completed, isEmpty);
    });
    test('finished with less than two minutes left, however long it is', () {
      for (final total in const [Duration(minutes: 22), total, Duration(minutes: 74)]) {
        bool finished(Duration left) => record(const ListeningProgress(), 7, total - left, total).completed.contains(7);
        expect(finished(const Duration(minutes: 3)), isFalse);
        expect(finished(const Duration(minutes: 2)), isFalse);
        expect(finished(const Duration(minutes: 1, seconds: 59)), isTrue);
        expect(finished(Duration.zero), isTrue);
      }
      // One finished by the older rule stays so.
      final p = record(const ListeningProgress(completed: {7}), 7, const Duration(minutes: 5), total);
      expect(p.completed, {7});
    });
    test('resumes where stopped, restarts a finished lesson', () {
      final mid = record(const ListeningProgress(), 7, const Duration(minutes: 10), total);
      expect(resume(mid, 7, total), const Duration(minutes: 10));
      final end = record(const ListeningProgress(), 7, total - const Duration(seconds: 5), total);
      expect(resume(end, 7, total), Duration.zero);
    });
    test('reopens the page last in view, and a finished lesson at its first', () {
      const lesson = Lesson(
        kitab: _first,
        number: 7,
        audioFile: '',
        duration: total,
        sizeBytes: 1,
        startPage: 40,
        lastPage: 43,
      );
      const page = ResumePage();
      expect(page(const ListeningProgress(), lesson), 40);
      final read = ListeningProgress(pages: {lesson.id: 42, 1: 5});
      expect(page(read, lesson), 42);
      final mid = record(read, lesson.id, const Duration(minutes: 39), total);
      expect(page(mid, lesson), 42);
      final end = record(read, lesson.id, total, total);
      expect(page(end, lesson), 40);
      expect(end.pages, {1: 5});
      // Remembered before the lesson's place in the kitab was corrected.
      expect(page(ListeningProgress(pages: {lesson.id: 39}), lesson), 40);
      expect(page(ListeningProgress(pages: {lesson.id: 44}), lesson), 40);
      // Pages before the line it starts on, when he explains them in it.
      const early = Lesson(
        kitab: _first,
        number: 7,
        audioFile: '',
        duration: total,
        sizeBytes: 1,
        startPage: 40,
        pagesFrom: 38,
        lastPage: 43,
      );
      expect(page(const ListeningProgress(), early), 40);
      expect(page(ListeningProgress(pages: {early.id: 38}), early), 38);
      expect(page(ListeningProgress(pages: {early.id: 37}), early), 40);
    });
  });

  group('player', () {
    test('a track carries what the lock screen shows', () {
      final track = const BuildAudioTrack()(
        lessons[0],
        Uri.file('/data/lessons/1.mp4'),
        title: 'الدرس 1 · a',
        teacher: 'الشيخ',
      );
      expect(track.id, '1001');
      expect(track.title, startsWith('الدرس 1 · '));
    });
    test('SeekTarget clamps to the lesson', () {
      const seek = SeekTarget();
      const total = Duration(minutes: 40);
      expect(seek(const Duration(seconds: 5), const Duration(seconds: -10), total), Duration.zero);
      expect(seek(const Duration(minutes: 39, seconds: 55), const Duration(seconds: 10), total), total);
    });
  });

  test('formatDuration', () {
    expect(formatDuration(const Duration(minutes: 5, seconds: 9)), '05:09');
    expect(formatDuration(const Duration(hours: 1, minutes: 5, seconds: 9)), '1:05:09');
  });
}
