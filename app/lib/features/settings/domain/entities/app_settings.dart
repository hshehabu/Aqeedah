import 'package:flutter/foundation.dart';

import '../../../reminder/domain/reminder.dart';

enum ThemePreference { system, light, dark, sepia }

/// When a lesson ends while only listening: stop, go on to the next one (and around again), or play it again.
enum LessonRepeat { off, all, one }

/// How a lesson opens: with the pages of the kitab (default), or only to listen.
enum StudyMode { audio, kitab }

@immutable
class AppSettings {
  const AppSettings({
    this.theme = ThemePreference.system,
    this.languageCode = defaultLanguage,
    this.speed = 1.0,
    this.repeat = LessonRepeat.off,
    this.stepByStep = false,
    this.keepAwake = false,
    this.kitabOrder = const [],
    this.kitabList = false,
    this.reminders = const {},
    this.mode = StudyMode.kitab,
  });

  final ThemePreference theme;

  /// 'am' | 'ar' | 'en'. Amharic, the language of the dars, until another is chosen:
  /// most phones in Ethiopia are set to English, so the phone's language says little.
  final String languageCode;
  static const defaultLanguage = 'am';

  /// Playback speed, kept across lessons and launches.
  final double speed;

  final LessonRepeat repeat;

  /// Each lesson opens after the one before is finished (see StepByStep).
  final bool stepByStep;

  /// The screen stays on inside a lesson and in the full kitab.
  final bool keepAwake;

  /// The numbers of the kitabs as the student put them on the shelf; empty: the order of study.
  final List<int> kitabOrder;

  /// The kitabs under each other in a list, instead of their covers in a grid.
  final bool kitabList;

  /// Kitab number -> when to be reminded of it. A kitab without one has no reminder.
  final Map<int, Reminder> reminders;

  final StudyMode mode;

  static const supportedLanguages = ['am', 'ar', 'en'];

  AppSettings copyWith({
    ThemePreference? theme,
    String? languageCode,
    double? speed,
    LessonRepeat? repeat,
    bool? stepByStep,
    bool? keepAwake,
    List<int>? kitabOrder,
    bool? kitabList,
    Map<int, Reminder>? reminders,
    StudyMode? mode,
  }) => AppSettings(
    theme: theme ?? this.theme,
    languageCode: languageCode ?? this.languageCode,
    speed: speed ?? this.speed,
    repeat: repeat ?? this.repeat,
    stepByStep: stepByStep ?? this.stepByStep,
    keepAwake: keepAwake ?? this.keepAwake,
    kitabOrder: kitabOrder ?? this.kitabOrder,
    kitabList: kitabList ?? this.kitabList,
    reminders: reminders ?? this.reminders,
    mode: mode ?? this.mode,
  );
}
