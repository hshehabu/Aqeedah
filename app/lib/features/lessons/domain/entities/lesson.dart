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
    this.pagesFrom,
    this.lastPage,
    this.startLine,
    this.footnotesTop,
    this.endLine,
    this.topics = const [],
    this.about = const [],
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

  /// The first page of this lesson, when he explains pages before [startPage] in it. In Kashf ash-Shubuhat he opens
  /// with more of the text above the line, then goes on in the notes below it from where he had stopped. Null: none.
  final int? pagesFrom;

  /// The first of its pages; it still opens at [startPage].
  int get firstPage => pagesFrom ?? startPage;

  /// Last page of this lesson: where the next one starts. Null: to the end of the kitab.
  final int? lastPage;

  /// Where on [startPage] the Sheikh begins to read, as shares of the page's height.
  /// Null: not known for certain.
  final ({double top, double bottom})? startLine;

  /// On [lastPage], below where the next lesson starts: the rule over the footnotes, as a share of
  /// the page's height. They belong to this lesson, so the next lesson's fade stops there.
  final double? footnotesTop;

  /// Where on [lastPage] the Sheikh stops reading, when that is not where the next lesson starts: below it the page
  /// is softened, as under the next lesson's start. The pages up to the next lesson are then in no recording, or the
  /// next lesson reads something again. Null: he reads on.
  final double? endLine;

  /// What the kitab speaks of in this lesson, in its own Arabic words: the topic it starts in,
  /// then those that begin further on. Its chapters. Empty in a kitab that is shown without them.
  final List<String> topics;

  /// The same in a kitab whose lessons are too few or its topics too short for chapters: one or two, written
  /// under the lesson itself. Empty in all others.
  final List<String> about;

  int get printedStartPage => kitab.printedPage(startPage);

  @override
  bool operator ==(Object other) => other is Lesson && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
