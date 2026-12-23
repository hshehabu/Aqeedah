import 'package:flutter/foundation.dart';

import 'kitab.dart';

/// One recorded dars of a kitab.
@immutable
class Lesson {
  const Lesson({
    required this.kitab,
    required this.number,
    required this.audioFile,
    required this.duration,
    required this.sizeBytes,
    required this.startPage,
    this.lastPage,
    this.startLine,
  });

  final Kitab kitab;

  /// Lesson number within its kitab, as shown.
  final int number;

  /// Unique across all kitabs (6014 = kitab 6, lesson 14): the key of downloads and progress.
  int get id => kitab.number * 1000 + number;

  /// Path on the audio host, e.g. "ubudiyyah/014.mp3".
  final String audioFile;

  /// File name of a downloaded lesson, e.g. "6014.mp3".
  String get localName => '$id.${audioFile.split('.').last}';

  /// Where a download is kept inside the app's folder, named for people.
  String get savedAs =>
      '${kitab.number} ${kitab.title}/الدرس ${'$number'.padLeft(2, '0')}.${audioFile.split('.').last}';

  final Duration duration;
  final int sizeBytes;

  /// 1-based PDF page of the kitab where the lesson starts.
  final int startPage;

  /// Last page of this lesson: where the next one starts. Null: to the end of the kitab.
  final int? lastPage;

  /// Where on [startPage] the Sheikh begins to read, as shares of the page's height.
  /// Null: not known for certain.
  final ({double top, double bottom})? startLine;

  int get printedStartPage => kitab.printedPage(startPage);

  @override
  bool operator ==(Object other) => other is Lesson && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
