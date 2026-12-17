import 'dart:io';

import 'package:aqeedah/app/theme/app_theme.dart';
import 'package:aqeedah/core/storage/preferences_provider.dart';
import 'package:aqeedah/features/downloads/domain/entities/download_status.dart';
import 'package:aqeedah/features/downloads/presentation/downloads_providers.dart';
import 'package:aqeedah/features/lessons/presentation/pages/home_page.dart';
import 'package:aqeedah/features/lessons/presentation/pages/kitab_page.dart';
import 'package:aqeedah/features/lessons/presentation/widgets/kitab_card.dart';
import 'package:aqeedah/features/lessons/presentation/widgets/lesson_tile.dart';
import 'package:aqeedah/features/player/domain/entities/playback.dart';
import 'package:aqeedah/features/player/presentation/player_providers.dart';
import 'package:aqeedah/features/progress/domain/entities/listening_progress.dart';
import 'package:aqeedah/features/progress/presentation/progress_providers.dart';
import 'package:aqeedah/l10n/gen/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _NoPreferences implements SharedPreferencesWithCache {
  @override
  Object? noSuchMethod(Invocation invocation) => null;
}

class _Player extends PlayerController {
  @override
  NowPlaying build() => const NowPlaying();
}

class _NoDownloads extends DownloadsController {
  @override
  Future<Map<int, DownloadStatus>> build() async => {};
}

class _Progress extends ProgressController {
  @override
  ListeningProgress build() => const ListeningProgress(
    completed: {1001, 1002, 1003, 1004, 1005, 1006, 1007, 2001, 2002},
    positions: {2003: Duration(minutes: 12)},
    lastLesson: 2003,
  );
}

Future<void> _loadFonts() async {
  Future<ByteData> read(String f) async => ByteData.sublistView(await File(f).readAsBytes());
  const dir = 'assets/fonts/ui';
  for (final (family, files) in const [
    ('Tajawal', ['Tajawal-Regular.ttf', 'Tajawal-Medium.ttf', 'Tajawal-Bold.ttf']),
    ('Amiri', ['Amiri-Regular.ttf', 'Amiri-Bold.ttf']),
    ('NotoSansEthiopic', ['NotoSansEthiopic-Regular.ttf', 'NotoSansEthiopic-Medium.ttf', 'NotoSansEthiopic-Bold.ttf']),
  ]) {
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(read('$dir/$f'));
    }
    await loader.load();
  }
  // The phone's own font, for Latin letters and digits.
  final cache = '${File(Platform.resolvedExecutable).parent.parent.parent.path}/material_fonts';
  final roboto = FontLoader('sans-serif');
  for (final f in const ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf']) {
    roboto.addFont(File('$cache/$f').readAsBytes().then(ByteData.sublistView));
  }
  await roboto.load();
}

/// Every screen size, language and theme must lay out without overflow.
/// With --update-goldens the pictures are written to test/shots/.
void main() {
  setUpAll(_loadFonts);

  Widget app(Widget home, ThemeData theme, String language, {double text = 1}) => ProviderScope(
    overrides: [
      preferencesProvider.overrideWithValue(_NoPreferences()),
      playerProvider.overrideWith(_Player.new),
      downloadsProvider.overrideWith(_NoDownloads.new),
      progressProvider.overrideWith(_Progress.new),
      playbackStateProvider.overrideWith((ref) => const Stream.empty()),
      positionProvider.overrideWith((ref) => const Stream.empty()),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme,
      locale: Locale(language),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(text)),
        child: child!,
      ),
      home: home,
    ),
  );

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 120)));
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  for (final (name, size, theme, language, text) in [
    ('sepia-am', const Size(360, 780), AppTheme.sepia(), 'am', 1.0),
    ('dark-en', const Size(360, 780), AppTheme.dark(), 'en', 1.0),
    ('light-ar', const Size(360, 780), AppTheme.light(arabic: true), 'ar', 1.0),
    ('small-big-text', const Size(320, 568), AppTheme.light(), 'am', 1.3),
    ('landscape', const Size(780, 360), AppTheme.sepia(), 'en', 1.0),
  ]) {
    testWidgets('home and kitab: $name', (tester) async {
      rootBundle.clear(); // a catalogue loaded by the previous test never completes in this one
      tester.view.devicePixelRatio = 2;
      tester.view.physicalSize = size * 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(app(const HomePage(), theme, language, text: text));
      await settle(tester);
      expect(find.byType(KitabCard), findsWidgets);
      if (autoUpdateGoldenFiles) await expectLater(find.byType(HomePage), matchesGoldenFile('shots/home-$name.png'));

      await tester.pumpWidget(app(const KitabPage(kitab: 2), theme, language, text: text));
      await settle(tester);
      expect(find.byType(LessonTile), findsWidgets);
      if (autoUpdateGoldenFiles) await expectLater(find.byType(KitabPage), matchesGoldenFile('shots/kitab-$name.png'));
      expect(tester.takeException(), isNull);
    });
  }
}
