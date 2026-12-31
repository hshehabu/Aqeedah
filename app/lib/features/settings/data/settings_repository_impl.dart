import 'package:shared_preferences/shared_preferences.dart';

import '../../reminder/domain/reminder.dart';
import '../domain/entities/app_settings.dart';
import '../domain/repositories/settings_repository.dart';

class SettingsRepositoryImpl implements SettingsRepository {
  const SettingsRepositoryImpl(this._prefs);

  final SharedPreferencesWithCache _prefs;
  static const _kTheme = 'settings.theme.v1';
  static const _kLanguage = 'settings.language.v1';
  static const _kSpeed = 'settings.speed.v1';
  static const _kRepeat = 'settings.repeat.v1';
  static const _kStepByStep = 'settings.stepByStep.v1';
  static const _kKeepAwake = 'settings.keepAwake.v1';
  static const _kKitabOrder = 'settings.kitabOrder.v1';
  static const _kKitabList = 'settings.kitabList.v1';
  static const _kReminders = 'settings.reminders.v1';
  static const _kMode = 'settings.mode.v1';

  @override
  AppSettings load() {
    final language = _prefs.getString(_kLanguage);
    return AppSettings(
      theme: ThemePreference.values.asNameMap()[_prefs.getString(_kTheme)] ?? ThemePreference.system,
      languageCode: AppSettings.supportedLanguages.contains(language) ? language! : AppSettings.defaultLanguage,
      speed: _prefs.getDouble(_kSpeed) ?? 1.0,
      repeat: LessonRepeat.values.asNameMap()[_prefs.getString(_kRepeat)] ?? LessonRepeat.off,
      stepByStep: _prefs.getBool(_kStepByStep) ?? false,
      keepAwake: _prefs.getBool(_kKeepAwake) ?? false,
      kitabOrder: [...?_prefs.getStringList(_kKitabOrder)?.map(int.tryParse).nonNulls],
      kitabList: _prefs.getBool(_kKitabList) ?? false,
      reminders: _reminders(),
      mode: StudyMode.values.asNameMap()[_prefs.getString(_kMode)] ?? StudyMode.kitab,
    );
  }

  /// "6:1200:135": kitab 6 at 20:00 on Monday, Wednesday and Friday.
  static String _write(int kitab, Reminder r) => '$kitab:${r.minutes}:${(r.days.toList()..sort()).join()}';

  Map<int, Reminder> _reminders() {
    final saved = _prefs.getStringList(_kReminders);
    if (saved == null) return _oldReminder();
    return {
      for (final text in saved)
        if (text.split(':').map(int.tryParse).toList() case [final int kitab, final int minutes, _])
          kitab: Reminder(minutes: minutes, days: _days(text.split(':').last.split(''))),
    };
  }

  static Set<int> _days(Iterable<String>? days) {
    final known = {...?days?.map(int.tryParse).nonNulls}.intersection(Reminder.everyDay);
    return known.isEmpty ? Reminder.everyDay : known;
  }

  /// Until version 1.3 there was one reminder, for the kitab last listened to: it stays with that kitab.
  Map<int, Reminder> _oldReminder() {
    if (_prefs.getBool('settings.reminderOn.v1') != true) return const {};
    final kitab = (_prefs.getInt('progress.last.v1') ?? 1000) ~/ 1000;
    final reminder = Reminder(
      minutes: _prefs.getInt('settings.reminderAt.v1') ?? Reminder.evening,
      days: _days(_prefs.getStringList('settings.reminderDays.v1')),
    );
    _prefs.setStringList(_kReminders, [_write(kitab, reminder)]).ignore();
    return {kitab: reminder};
  }

  @override
  Future<void> save(AppSettings s) async {
    await _prefs.setString(_kTheme, s.theme.name);
    await _prefs.setString(_kLanguage, s.languageCode);
    await _prefs.setDouble(_kSpeed, s.speed);
    await _prefs.setString(_kRepeat, s.repeat.name);
    await _prefs.setBool(_kStepByStep, s.stepByStep);
    await _prefs.setBool(_kKeepAwake, s.keepAwake);
    await _prefs.setStringList(_kKitabOrder, [for (final kitab in s.kitabOrder) '$kitab']);
    await _prefs.setBool(_kKitabList, s.kitabList);
    await _prefs.setStringList(_kReminders, [for (final r in s.reminders.entries) _write(r.key, r.value)]);
    await _prefs.setString(_kMode, s.mode.name);
  }
}
