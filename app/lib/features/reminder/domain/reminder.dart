import 'package:flutter/foundation.dart';

/// When to be reminded of one kitab: minutes after midnight, and days (1 = Monday, as in DateTime).
@immutable
class Reminder {
  const Reminder({this.minutes = evening, this.days = everyDay});

  final int minutes;
  final Set<int> days;

  /// 8 in the evening, after the day's work and prayers.
  static const evening = 20 * 60;
  static const everyDay = {1, 2, 3, 4, 5, 6, 7};

  /// Whether both come at the same moment on some day.
  bool meets(Reminder other) => minutes == other.minutes && days.intersection(other.days).isNotEmpty;

  @override
  bool operator ==(Object other) => other is Reminder && other.minutes == minutes && setEquals(other.days, days);

  @override
  int get hashCode => Object.hash(minutes, Object.hashAllUnordered(days));
}

/// One notification of the week: a day, a time, and every kitab to be reminded of then.
@immutable
class ReminderSlot {
  const ReminderSlot(this.day, this.minutes, this.kutub);

  final int day, minutes;
  final List<int> kutub;

  /// The same for as long as its first kitab keeps this day. A kitab has one time a day, so
  /// no two slots share it.
  int get id => kutub.first * 10 + day;
}

/// The week of notifications for these reminders (kitab number -> when). Kitabs set to the same
/// time share one notification, so the phone never rings twice at once.
List<ReminderSlot> reminderSlots(Map<int, Reminder> reminders) {
  final slots = <(int, int), List<int>>{};
  for (final kitab in reminders.keys.toList()..sort()) {
    final r = reminders[kitab]!;
    for (final day in r.days) {
      (slots[(day, r.minutes)] ??= []).add(kitab);
    }
  }
  return [for (final s in slots.entries) ReminderSlot(s.key.$1, s.key.$2, s.value)];
}
