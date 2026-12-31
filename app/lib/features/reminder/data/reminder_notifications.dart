import 'dart:async';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../domain/reminder.dart';

/// The reminders, made by the phone itself: no server and no internet.
/// Tapping one opens the app at its lesson (see [taps] and [takeLaunch]).
class ReminderNotifications {
  ReminderNotifications([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  final _taps = StreamController<String>.broadcast();
  String? _launched;
  int _turn = 0;

  /// A tap on a reminder while the app is running: the numbers of its kitabs, "6" or "6,11".
  Stream<String> get taps => _taps.stream;

  /// Never stops the app from starting: without it there is only no reminder.
  Future<void> init() async {
    try {
      await _init();
    } catch (_) {}
  }

  Future<void> _init() async {
    // The phone's own offset, named so Android understands it ("+03:00"): no time zone
    // database in the app. Scheduled again at every start, so a clock change is caught.
    final offset = DateTime.now().timeZoneOffset;
    final m = offset.inMinutes.abs();
    final name = '${offset.isNegative ? '-' : '+'}${'${m ~/ 60}'.padLeft(2, '0')}:${'${m % 60}'.padLeft(2, '0')}';
    tz.setLocalLocation(tz.Location(name, [tz.minTime], [0], [tz.TimeZone(offset, isDst: false, abbreviation: name)]));
    await _plugin.initialize(
      settings: const InitializationSettings(android: AndroidInitializationSettings('ic_notification')),
      onDidReceiveNotificationResponse: (r) => _taps.add(r.payload ?? ''),
    );
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) _launched = launch?.notificationResponse?.payload ?? '';
  }

  /// The reminder whose tap opened the app, as in [taps]; given only once.
  String? takeLaunch() {
    final launched = _launched;
    _launched = null;
    return launched;
  }

  /// Asks the phone (Android 13 and later) to show notifications; false when refused.
  Future<bool> allow() async {
    try {
      return await _plugin
              .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
              ?.requestNotificationsPermission() ??
          true;
    } catch (_) {
      return false;
    }
  }

  /// Every week from now on: these, and none of those before.
  Future<void> schedule(List<ReminderNote> notes, {required String channel}) async {
    final turn = ++_turn;
    final wanted = {for (final n in notes) n.slot.id};
    for (final old in await _plugin.pendingNotificationRequests()) {
      if (turn != _turn) return; // changed again meanwhile
      if (!wanted.contains(old.id)) await _plugin.cancel(id: old.id);
    }
    final now = tz.TZDateTime.now(tz.local);
    for (final note in notes) {
      if (turn != _turn) return;
      final ReminderSlot(:day, :minutes) = note.slot;
      tz.TZDateTime on(int ahead) =>
          tz.TZDateTime(tz.local, now.year, now.month, now.day + ahead, minutes ~/ 60, minutes % 60);
      final ahead = (day - now.weekday) % 7;
      await _plugin.zonedSchedule(
        id: note.slot.id,
        scheduledDate: on(ahead).isAfter(now) ? on(ahead) : on(ahead + 7),
        title: note.title,
        body: note.body,
        payload: note.slot.kutub.join(','),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            'reminder',
            channel,
            importance: Importance.high,
            priority: Priority.high,
            category: AndroidNotificationCategory.reminder,
          ),
        ),
        // No special permission is needed. The phone may bring it later, an hour at most (seen: 15 minutes).
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      );
    }
  }
}

/// A slot of the week with its words.
class ReminderNote {
  const ReminderNote(this.slot, {required this.title, required this.body});

  final ReminderSlot slot;
  final String title, body;
}
