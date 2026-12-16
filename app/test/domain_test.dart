import 'dart:convert';
import 'dart:io';

import 'package:aqeedah/core/utils/format.dart';
import 'package:aqeedah/features/lessons/data/models/lesson_mapper.dart';
import 'package:aqeedah/features/lessons/domain/entities/kitab.dart';
import 'package:aqeedah/features/lessons/domain/entities/lesson.dart';
import 'package:aqeedah/features/lessons/domain/usecases/adjacent_lesson.dart';
import 'package:aqeedah/features/lessons/domain/usecases/group_lessons.dart';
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

  test('the bundled catalogue is complete', () {
    final json = jsonDecode(File('assets/data/lessons.json').readAsStringSync()) as Map<String, dynamic>;
    final kutub = (json['kutub'] as List).cast<Map<String, dynamic>>().map(kitabFromJson).toList();
    final byNumber = {for (final k in kutub) k.number: k};
    final all = (json['lessons'] as List).cast<Map<String, dynamic>>().map((j) => lessonFromJson(j, byNumber)).toList();
    expect(
      {for (final b in const GroupByKitab()(kutub, all)) b.kitab.id: b.lessons.length},
      {'droos': 7, 'thalatha': 7, 'shubuhat': 21, 'usul-sunnah': 8, 'wasitiyya': 20, 'ubudiyyah': 37, 'ahbash': 7},
    );
    expect(all.map((l) => l.id).toSet(), hasLength(107));
    for (final k in kutub) {
      expect(File(k.asset).existsSync(), isTrue, reason: k.asset);
    }
    for (final (i, l) in all.indexed) {
      expect(l.duration.inMinutes, greaterThan(5), reason: '${l.id}');
      expect(l.sizeBytes, greaterThan(500000), reason: '${l.id}');
      expect(l.printedStartPage, greaterThan(0));
      if (i > 0 && all[i - 1].kitab == l.kitab) {
        expect(l.number, all[i - 1].number + 1);
        expect(l.startPage, greaterThanOrEqualTo(all[i - 1].startPage), reason: '${l.id}');
      }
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
    test('completes past 95%', () {
      final p = record(const ListeningProgress(), 7, const Duration(minutes: 39), total);
      expect(p.completed, {7});
    });
    test('resumes where stopped, restarts a finished lesson', () {
      final mid = record(const ListeningProgress(), 7, const Duration(minutes: 10), total);
      expect(resume(mid, 7, total), const Duration(minutes: 10));
      final end = record(const ListeningProgress(), 7, total - const Duration(seconds: 5), total);
      expect(resume(end, 7, total), Duration.zero);
    });
  });

  group('player', () {
    final build = BuildAudioTrack(remoteUris: (f) => [Uri.parse('https://host/aqeedah/').resolve(f)]);
    test('streams when not downloaded, plays the file when it is', () {
      expect(build(lessons[0]).uris.single.toString(), 'https://host/aqeedah/droos/001.mp3');
      expect(build(lessons[0], localPath: '/data/lessons/1001.mp3').uris.single.scheme, 'file');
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
