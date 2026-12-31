import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/gen/app_localizations.dart';
import '../../lessons/presentation/providers/lessons_providers.dart';
import '../../settings/presentation/settings_providers.dart';
import '../../study/presentation/study_providers.dart';
import '../data/reminder_notifications.dart';
import '../domain/reminder.dart';

/// Set in main(); null in tests, where nothing is scheduled.
final reminderNotificationsProvider = Provider<ReminderNotifications?>((ref) => null);

/// Keeps the scheduled reminders in step with the settings, the language and the lesson to
/// study in each kitab, so a notification names the right lesson. Watched by the app.
final reminderSyncProvider = Provider<void>((ref) {
  final notifications = ref.watch(reminderNotificationsProvider);
  if (notifications == null || ref.watch(lessonsProvider).value == null) return;
  final (reminders, code) = ref.watch(settingsProvider.select((s) => (s.reminders, s.languageCode)));
  final t = lookupAppLocalizations(Locale(code));
  String title(int kitab) => ref.watch(kitabProvider(kitab))?.kitab.nameIn(code) ?? t.appTitle;
  // Lesson numbers start again in every kitab: say which. Several kitabs at once: only their names.
  String body(List<int> kutub) {
    final next = kutub.length == 1 ? ref.watch(nextInKitabProvider(kutub.single)) : null;
    return next == null
        ? kutub.map(title).join(t.listSep)
        : '${t.reminderNext(next.number)} · ${next.kitab.nameIn(code)}';
  }

  notifications.schedule([
    for (final slot in reminderSlots(reminders)) ReminderNote(slot, title: t.reminderTitle, body: body(slot.kutub)),
  ], channel: t.dailyReminder).ignore();
});
