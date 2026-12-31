import '../../domain/entities/kitab.dart';
import '../../domain/entities/lesson.dart';

/// Format written by ../tools/build-app-data.js:
/// {"n":6,"id":"ubudiyyah","title":"العبودية","am":"አልዑቡዲያህ","en":"Al-Ubudiyyah","pageOffset":0}, "ar" when it is not called by its title, "first" when page 1 is blank,
/// and "pdfBytes" for a scan that is downloaded
Kitab kitabFromJson(Map<String, dynamic> j) => Kitab(
  number: j['n'] as int,
  id: j['id'] as String,
  title: j['title'] as String,
  names: {
    for (final language in const ['am', 'ar', 'en'])
      if (j[language] case final String name) language: name,
  },
  pageOffset: j['pageOffset'] as int? ?? 0,
  firstPage: j['first'] as int? ?? 1,
  pdfBytes: j['pdfBytes'] as int?,
);

/// {"kitab":6,"n":14,"file":"ubudiyyah/014.mp3","dur":2720,"bytes":6439381,"page":72,"to":75,"topics":["…"]}
/// and, where it is known: "line":[0.41,0.44], and "foot":0.86 (footnotes on the last page)
Lesson lessonFromJson(Map<String, dynamic> j, Map<int, Kitab> kutub) => Lesson(
  kitab: kutub[j['kitab'] as int]!,
  number: j['n'] as int,
  audioFile: j['file'] as String,
  duration: Duration(seconds: j['dur'] as int),
  sizeBytes: j['bytes'] as int,
  startPage: j['page'] as int,
  pagesFrom: j['from'] as int?,
  lastPage: j['to'] as int?,
  startLine: switch (j['line']) {
    [final num top, final num bottom] => (top: top.toDouble(), bottom: bottom.toDouble()),
    _ => null,
  },
  footnotesTop: (j['foot'] as num?)?.toDouble(),
  endLine: (j['end'] as num?)?.toDouble(),
  topics: [...?(j['topics'] as List?)?.cast<String>()],
  about: [...?(j['about'] as List?)?.cast<String>()],
);
