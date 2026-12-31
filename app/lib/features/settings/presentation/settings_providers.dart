import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/preferences_provider.dart';
import '../../reminder/domain/reminder.dart';
import '../data/settings_repository_impl.dart';
import '../domain/entities/app_settings.dart';
import '../domain/repositories/settings_repository.dart';

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepositoryImpl(ref.watch(preferencesProvider)),
);

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(SettingsController.new);

class SettingsController extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.watch(settingsRepositoryProvider).load();

  void setTheme(ThemePreference theme) => _update(state.copyWith(theme: theme));

  void setLanguage(String code) => _update(state.copyWith(languageCode: code));

  void setSpeed(double speed) => _update(state.copyWith(speed: speed));

  /// Off, all, one, and off again.
  void nextRepeat() =>
      _update(state.copyWith(repeat: LessonRepeat.values[(state.repeat.index + 1) % LessonRepeat.values.length]));

  void setMode(StudyMode mode) => _update(state.copyWith(mode: mode));

  void setStepByStep(bool on) => _update(state.copyWith(stepByStep: on));

  void setKeepAwake(bool on) => _update(state.copyWith(keepAwake: on));

  /// Empty: back to the order of study.
  void setKitabOrder(List<int> kutub) => _update(state.copyWith(kitabOrder: List.unmodifiable(kutub)));

  void setKitabList(bool on) => _update(state.copyWith(kitabList: on));

  /// The reminder of [kitab]; null turns it off.
  void setReminder(int kitab, Reminder? reminder) {
    final all = {...state.reminders}..remove(kitab);
    if (reminder != null) all[kitab] = reminder;
    _update(state.copyWith(reminders: all));
  }

  void _update(AppSettings next) {
    state = next;
    ref.read(settingsRepositoryProvider).save(next).ignore();
  }
}
