import 'package:flutter/foundation.dart';

import '../../../../core/config/app_config.dart';
import 'lesson.dart';

/// One of the kitabs taught, with its own scan.
@immutable
class Kitab {
  const Kitab({
    required this.number,
    required this.id,
    required this.title,
    this.names = const {},
    this.pageOffset = 0,
    this.firstPage = 1,
    this.pdfBytes,
  });

  /// Its own for good, wherever it stands on the shelf: progress, bookmarks and downloads are kept under it.
  final int number;

  /// Folder of its audio and name of its PDF, e.g. "ubudiyyah".
  final String id;

  /// Arabic title as printed. The saved files are named after it.
  final String title;

  /// What it is called in each language, by its code. In Arabic only where that is not the [title].
  final Map<String, String> names;

  String nameIn(String languageCode) => names[languageCode] ?? title;

  /// Printed page number minus PDF page number.
  final int pageOffset;

  /// The first PDF page the full reader shows: 2 when page 1 of the scan is blank.
  final int firstPage;

  /// The kitab does not come inside the app: its scan is downloaded the first time it is opened
  /// (see KitabFiles), and this is its exact size. Null: bundled as [asset].
  final int? pdfBytes;

  bool get isRemote => pdfBytes != null;

  String get asset => ContentConfig.kitabAsset(id);
  String get cover => ContentConfig.coverAsset(id);

  /// The number printed on PDF page [page], so it agrees with a paper copy.
  int printedPage(int page) => page + pageOffset;

  @override
  bool operator ==(Object other) => other is Kitab && other.number == number;

  @override
  int get hashCode => number.hashCode;
}

/// A kitab with its lessons, in order.
@immutable
class KitabLessons {
  const KitabLessons(this.kitab, this.lessons);

  final Kitab kitab;
  final List<Lesson> lessons;

  Iterable<int> get ids => lessons.map((l) => l.id);
}

/// A topic of a kitab (a bab, a fasl) with its lessons.
@immutable
class TopicLessons {
  const TopicLessons(this.name, this.lessons);

  final String name;
  final List<Lesson> lessons;

  Iterable<int> get ids => lessons.map((l) => l.id);
}
