import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'core/config/audio_hosts.dart';
import 'core/storage/preferences_provider.dart';
import 'features/player/data/kitab_files.dart';
import 'features/lessons/data/datasources/lessons_asset_data_source.dart';
import 'features/lessons/data/repositories/lessons_repository_impl.dart';
import 'features/lessons/presentation/providers/lessons_providers.dart';
import 'features/reminder/data/reminder_notifications.dart';
import 'features/reminder/presentation/reminder_providers.dart';
import 'features/player/data/lesson_notification.dart';
import 'features/player/presentation/player_providers.dart';
import 'features/player/presentation/widgets/kitab_view.dart';
import 'features/updates/whats_new.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // All needed before the first frame, and none waits for another: background playback +
  // lock-screen controls (must precede any AudioPlayer), the preferences (theme, language,
  // progress), and the bundled lesson catalogue.
  final lessons = LessonsRepositoryImpl(const LessonsAssetDataSource());
  final reminder = ReminderNotifications();
  final (notification, preferences, _, _, _) = await (
    LessonNotification.start(),
    SharedPreferencesWithCache.create(cacheOptions: const SharedPreferencesWithCacheOptions()),
    lessons.all(), // so the first frame shows the list, not a spinner
    reminder.init(), // and whether a tap on the reminder opened the app
    KitabFiles.init(), // where the downloaded kitabs are
  ).wait;
  final news = WhatsNew.due(preferences);

  final hosts = AudioHosts(preferences);
  runApp(
    ProviderScope(
      overrides: [
        audioHostsProvider.overrideWithValue(hosts),
        preferencesProvider.overrideWithValue(preferences),
        lessonNotificationProvider.overrideWithValue(notification),
        reminderNotificationsProvider.overrideWithValue(reminder),
        lessonsRepositoryProvider.overrideWithValue(lessons),
      ],
      child: AqeedahApp(news: news),
    ),
  );
  unawaited(hosts.refreshAtStart()); // the remembered addresses are used meanwhile

  // The kitab last listened to, once the home page has settled, so continuing opens
  // straight on its page. (The others are opened when their list is shown.)
  final last = preferences.getInt('progress.last.v1');
  if (last == null) return;
  final kitab = (await lessons.kutub()).where((k) => k.number == last ~/ 1000).firstOrNull;
  if (kitab == null) return;
  WidgetsBinding.instance.addPostFrameCallback(
    (_) => Future.delayed(const Duration(milliseconds: 500), () => warmUpKitab(kitab)),
  );
}
