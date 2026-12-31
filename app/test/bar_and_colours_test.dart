import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aqeedah/core/theme/app_icons.dart';
import 'package:aqeedah/app/theme/app_theme.dart';
import 'package:aqeedah/core/storage/preferences_provider.dart';
import 'package:aqeedah/core/theme/app_palette.dart';
import 'package:aqeedah/features/downloads/domain/entities/download_status.dart';
import 'package:aqeedah/features/downloads/presentation/downloads_providers.dart';
import 'package:aqeedah/features/lessons/domain/entities/kitab.dart';
import 'package:aqeedah/features/lessons/domain/entities/lesson.dart';
import 'package:aqeedah/features/lessons/presentation/providers/lessons_providers.dart';
import 'package:aqeedah/features/player/domain/entities/playback.dart';
import 'package:aqeedah/features/player/presentation/pages/kitab_reader_page.dart';
import 'package:aqeedah/features/player/presentation/player_providers.dart';
import 'package:aqeedah/features/player/presentation/widgets/kitab_view.dart';
import 'package:aqeedah/features/player/presentation/widgets/mini_player.dart';
import 'package:aqeedah/features/player/presentation/widgets/scan_colors.dart';
import 'package:aqeedah/l10n/gen/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_fonts.dart';
import 'kitab_media.dart';

class _NoPreferences implements SharedPreferencesWithCache {
  @override
  Object? noSuchMethod(Invocation invocation) => null;
}

class _NoDownloads extends DownloadsController {
  @override
  Future<Map<int, DownloadStatus>> build() async => {};
}

const _kitab = Kitab(number: 1, id: 'ubudiyyah', title: 'العبودية', pdfBytes: 2435146);
const _lesson = Lesson(
  kitab: _kitab,
  number: 104,
  audioFile: '104.mp4',
  duration: Duration(minutes: 64),
  sizeBytes: 100,
  startPage: 40,
);
final _asked = <String>[];

class _Player extends PlayerController {
  @override
  NowPlaying build() => const NowPlaying(lesson: _lesson);
  @override
  Future<void> skip(int direction) async => _asked.add('skip $direction');
  @override
  Future<void> togglePlay() async => _asked.add('toggle');
  @override
  Future<void> close() async {
    _asked.add('close');
    state = const NowPlaying();
  }
}

void main() {
  setUpAll(useKitabs);
  setUpAll(loadAppFonts);

  Widget app(Widget home, ThemeData theme, String language, {double text = 1}) => ProviderScope(
    overrides: [
      preferencesProvider.overrideWithValue(_NoPreferences()),
      lessonsProvider.overrideWith((ref) async => const [_lesson]),
      downloadsProvider.overrideWith(_NoDownloads.new),
      playerProvider.overrideWith(_Player.new),
      playbackStateProvider.overrideWith((ref) => const Stream.empty()),
      positionProvider.overrideWith((ref) => const Stream.empty()),
    ],
    child: MaterialApp(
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

  testWidgets('the bar fits every phone, and its buttons and the swipe work', (tester) async {
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    for (final (width, language, text) in [(320.0, 'am', 1.3), (360.0, 'ar', 1.0), (412.0, 'en', 1.0)]) {
      tester.view.physicalSize = Size(width, 700) * 2;
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        app(
          const Scaffold(body: SizedBox(), bottomNavigationBar: MiniPlayer()),
          AppTheme.light(),
          language,
          text: text,
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull, reason: '$width');
      _asked.clear();
      final cross = tester.getCenter(find.byIcon(AppIcons.close));
      expect((cross - tester.getCenter(find.byIcon(AppIcons.next))).distance, greaterThan(50)); // not hit by mistake
      await tester.tap(find.byIcon(AppIcons.play));
      await tester.tap(find.byIcon(AppIcons.next));
      await tester.tap(find.byIcon(AppIcons.previous));
      await tester.tap(find.byIcon(AppIcons.close));
      expect(_asked, ['toggle', 'skip 1', 'skip -1', 'close']);
      await tester.pumpAndSettle();
      expect(find.byIcon(AppIcons.play), findsNothing);
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(app(const Scaffold(bottomNavigationBar: MiniPlayer()), AppTheme.light(), 'en'));
    await tester.pump();
    _asked.clear();
    await tester.fling(find.byType(MiniPlayer), const Offset(-300, 0), 1500);
    await tester.pumpAndSettle();
    expect(_asked, ['close']);
  });

  test('soft, but readable: nothing pure white or black, and letters stand out on every ground', () {
    double contrast(Color a, Color b) {
      final x = a.computeLuminance() + .05, y = b.computeLuminance() + .05;
      return x > y ? x / y : y / x;
    }

    for (final p in [AppPalette.light, AppPalette.dark, AppPalette.sepia]) {
      final grounds = [p.canvas, p.card, p.tonal, p.selected, p.tint];
      for (final color in [...grounds, p.chosen, p.title, p.body, p.primary, p.onPrimary, p.toast, p.onToast]) {
        expect(color, isNot(Colors.white));
        expect(color, isNot(Colors.black));
      }
      for (final ground in grounds) {
        for (final letters in [p.title, p.body, p.muted, p.primary]) {
          expect(contrast(letters, ground), greaterThan(4.5));
        }
        expect(contrast(p.icon, ground), greaterThan(2.9));
      }
      for (final (letters, ground) in [
        (p.onPrimary, p.primary),
        (p.onHero, p.hero),
        (p.onHeroMuted, p.hero),
        (p.onHeroButton, p.heroButton),
        (p.primary, p.chosen),
        (p.primary, p.chosen),
        (p.destructive, p.card),
        (p.onToast, p.toast),
      ]) {
        expect(contrast(letters, ground), greaterThan(4.5));
      }
    }
  });

  test('the start screen of the phone has the ground of the app: nothing flashes', () {
    for (final (folder, canvas) in [('values', AppPalette.light.canvas), ('values-night', AppPalette.dark.canvas)]) {
      final colour = canvas.toARGB32().toRadixString(16).substring(2).toUpperCase();
      final file = File('android/app/src/main/res/$folder/colors.xml');
      expect(file.readAsStringSync(), contains('<color name="canvas">#$colour</color>'));
    }
  });

  testWidgets('the page takes the colours of the theme', (tester) async {
    Future<Color> shown(Color on, ThemeData theme) async {
      final key = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          theme: theme,
          home: Center(
            child: RepaintBoundary(
              key: key,
              child: ScanColors(
                child: ColoredBox(color: on, child: const SizedBox.square(dimension: 8)),
              ),
            ),
          ),
        ),
      );
      final image = (await tester.runAsync(
        () => (key.currentContext!.findRenderObject()! as dynamic).toImage() as Future<ui.Image>,
      ))!;
      final bytes = (await tester.runAsync(() => image.toByteData()))!;
      image.dispose();
      return Color.fromARGB(bytes.getUint8(3), bytes.getUint8(0), bytes.getUint8(1), bytes.getUint8(2));
    }

    void near(Color a, Color b) {
      for (final (x, y) in [(a.r, b.r), (a.g, b.g), (a.b, b.b)]) {
        expect(x, closeTo(y, 0.012));
      }
    }

    near(await shown(Colors.white, AppTheme.light()), const Color(0xFFFBFCFE)); // never bright
    near(await shown(Colors.white, AppTheme.sepia()), AppPalette.sepia.card);
    near(await shown(Colors.white, AppTheme.dark()), AppPalette.dark.card);
    near(await shown(Colors.black, AppTheme.dark()), AppPalette.dark.body);
    final red = await shown(const Color(0xFFFF0000), AppTheme.dark());
    expect(red.r, greaterThan(red.g + 0.2)); // a red heading is still red
  });

  testWidgets('reader in the dark and on paper', (tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => '.dart_tool',
    );
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = const Size(720, 1560);
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      warmUpKitab(_kitab);
      final opened = kitabDocument(_kitab).resolveListenable();
      while (opened.document == null) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    });
    for (final (name, theme) in [('dark', AppTheme.dark()), ('sepia', AppTheme.sepia())]) {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(app(const KitabReaderPage(kitab: _kitab, page: 60), theme, 'en'));
      for (var i = 0; i < 12; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
        await tester.pump(const Duration(milliseconds: 60));
      }
      expect(tester.takeException(), isNull);
      if (autoUpdateGoldenFiles) {
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('shots/reader-$name.png'));
      }
    }
  });
}
