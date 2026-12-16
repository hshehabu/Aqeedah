import 'package:flutter/foundation.dart';

import '../../../../core/config/app_config.dart';
import 'lesson.dart';

/// One of the kitabs taught, with its own scan.
@immutable
class Kitab {
  const Kitab({required this.number, required this.id, required this.title, this.pageOffset = 0});

  /// Place in the list (1 = first).
  final int number;

  /// Folder of its audio and name of its PDF, e.g. "ubudiyyah".
  final String id;

  /// Arabic title as printed.
  final String title;

  /// Printed page number minus PDF page number.
  final int pageOffset;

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
}
