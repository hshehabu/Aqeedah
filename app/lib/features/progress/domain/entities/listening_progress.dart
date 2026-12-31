import 'package:flutter/foundation.dart';

/// Where the student is in each lesson, which lessons are done, and the last one opened.
@immutable
class ListeningProgress {
  const ListeningProgress({
    this.positions = const {},
    this.pages = const {},
    this.withKitab = const {},
    this.completed = const {},
    this.lastLesson,
  });

  /// lesson number -> position reached, the one played last at the end.
  final Map<int, Duration> positions;

  /// lesson number -> page of the kitab last in view (1-based PDF page).
  final Map<int, int> pages;

  /// lesson number -> whether it was last studied with the kitab, or only listened to.
  final Map<int, bool> withKitab;
  final Set<int> completed;
  final int? lastLesson;

  Duration positionOf(int lesson) => positions[lesson] ?? Duration.zero;

  /// The lessons opened or heard, the latest first.
  Iterable<int> get latestFirst sync* {
    if (lastLesson case final last?) yield last;
    for (final lesson in positions.keys.toList().reversed) {
      if (lesson != lastLesson && positions[lesson]! > Duration.zero) yield lesson;
    }
  }

  /// The one of [lessons] opened or heard last; null when none of them was.
  int? latestOf(Set<int> lessons) => latestFirst.where(lessons.contains).firstOrNull;

  /// How many of these lessons are done.
  int doneOf(Iterable<int> lessons) => lessons.where(completed.contains).length;

  ListeningProgress copyWith({
    Map<int, Duration>? positions,
    Map<int, int>? pages,
    Map<int, bool>? withKitab,
    Set<int>? completed,
    int? lastLesson,
  }) => ListeningProgress(
    positions: positions ?? this.positions,
    pages: pages ?? this.pages,
    withKitab: withKitab ?? this.withKitab,
    completed: completed ?? this.completed,
    lastLesson: lastLesson ?? this.lastLesson,
  );
}
