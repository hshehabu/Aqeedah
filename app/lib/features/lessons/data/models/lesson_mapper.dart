import '../../domain/entities/kitab.dart';
import '../../domain/entities/lesson.dart';

/// Format written by ../tools/build-app-data.js:
/// {"n":6,"id":"ubudiyyah","title":"العبودية","pageOffset":0}
Kitab kitabFromJson(Map<String, dynamic> j) => Kitab(
  number: j['n'] as int,
  id: j['id'] as String,
  title: j['title'] as String,
  pageOffset: j['pageOffset'] as int? ?? 0,
);

/// {"kitab":6,"n":14,"file":"ubudiyyah/014.mp3","dur":2720,"bytes":6439381,"page":72,"to":75}
/// and, where it is known: "line":[0.41,0.44]
Lesson lessonFromJson(Map<String, dynamic> j, Map<int, Kitab> kutub) => Lesson(
  kitab: kutub[j['kitab'] as int]!,
  number: j['n'] as int,
  audioFile: j['file'] as String,
  duration: Duration(seconds: j['dur'] as int),
  sizeBytes: j['bytes'] as int,
  startPage: j['page'] as int,
  lastPage: j['to'] as int?,
  startLine: switch (j['line']) {
    [final num top, final num bottom] => (top: top.toDouble(), bottom: bottom.toDouble()),
    _ => null,
  },
);
