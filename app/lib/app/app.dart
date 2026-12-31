import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/lessons/presentation/pages/home_page.dart';
import '../features/lessons/presentation/pages/kitab_page.dart';
import '../features/lessons/presentation/providers/lessons_providers.dart';
import '../features/player/presentation/notification_sync.dart';
import '../features/player/presentation/pages/lesson_page.dart';
import '../features/reminder/presentation/reminder_providers.dart';
import '../features/settings/presentation/settings_providers.dart';
import '../features/study/presentation/study_providers.dart';
import '../l10n/gen/app_localizations.dart';
import 'theme/app_theme.dart';

class AqeedahApp extends ConsumerStatefulWidget {
  const AqeedahApp({super.key});

  @override
  ConsumerState<AqeedahApp> createState() => _AqeedahAppState();
}

class _AqeedahAppState extends ConsumerState<AqeedahApp> {
  final _navigator = GlobalKey<NavigatorState>();
  StreamSubscription<String>? _reminderTaps;

  @override
  void initState() {
    super.initState();
    final reminder = ref.read(reminderNotificationsProvider);
    if (reminder == null) return;
    _reminderTaps = reminder.taps.listen(_openReminder);
    final launch = reminder.takeLaunch();
    if (launch != null) WidgetsBinding.instance.addPostFrameCallback((_) => _openReminder(launch));
  }

  @override
  void dispose() {
    _reminderTaps?.cancel();
    super.dispose();
  }

  /// A reminder was tapped: straight to the lesson to study in its kitab. One for several
  /// kitabs opens the home page, to choose.
  Future<void> _openReminder(String kutub) async {
    await ref.read(kitabLessonsProvider.future);
    final context = _navigator.currentContext;
    if (context == null || !context.mounted) return;
    if (kutub.contains(',')) return Navigator.of(context).popUntil((page) => page.isFirst);
    final kitab = int.tryParse(kutub);
    final next = ref.read(kitab == null ? nextLessonProvider : nextInKitabProvider(kitab));
    if (next != null) {
      unawaited(LessonPage.open(context, next.id));
    } else if (kitab != null) {
      unawaited(KitabPage.open(context, kitab)); // finished: to hear any of it again
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(reminderSyncProvider); // keeps the reminders in step
    ref.watch(notificationSyncProvider); // and the buttons of the playback notification
    // Only what the app shell needs: other settings must not rebuild every page.
    final theme = ref.watch(settingsProvider.select((s) => s.theme));
    final languageCode = ref.watch(settingsProvider.select((s) => s.languageCode));
    final (light, dark, mode) = AppTheme.forPreference(theme, arabic: languageCode == 'ar');
    return MaterialApp(
      navigatorKey: _navigator,
      onGenerateTitle: (c) => AppLocalizations.of(c).appTitle,
      debugShowCheckedModeBanner: false,
      theme: light,
      darkTheme: dark,
      themeMode: mode,
      locale: Locale(languageCode),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const HomePage(),
    );
  }
}
