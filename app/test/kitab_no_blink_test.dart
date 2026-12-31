import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aqeedah/app/theme/app_theme.dart';
import 'package:aqeedah/core/storage/preferences_provider.dart';
import 'package:aqeedah/features/downloads/domain/entities/download_status.dart';
import 'package:aqeedah/features/downloads/presentation/downloads_providers.dart';
import 'package:aqeedah/features/lessons/domain/entities/kitab.dart';
import 'package:aqeedah/features/lessons/domain/entities/lesson.dart';
import 'package:aqeedah/features/lessons/presentation/providers/lessons_providers.dart';
import 'package:aqeedah/features/player/domain/entities/playback.dart';
import 'package:aqeedah/features/player/domain/repositories/audio_player_repository.dart';
import 'package:aqeedah/features/player/presentation/pages/lesson_page.dart';
import 'package:aqeedah/features/player/presentation/player_providers.dart';
import 'package:aqeedah/features/player/presentation/widgets/kitab_view.dart';
import 'package:aqeedah/features/player/presentation/widgets/player_panel.dart';
import 'package:aqeedah/features/player/presentation/widgets/scan_page.dart';
import 'package:aqeedah/l10n/gen/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'kitab_media.dart';

const _kitab = Kitab(number: 0, id: 'ubudiyyah', title: 'العبودية', pdfBytes: 2435146);

Lesson _lesson(int n, int page) => Lesson(
  kitab: _kitab,
  number: n,
  audioFile: '$n.mp4',
  duration: const Duration(minutes: 40),
  sizeBytes: 100,
  startPage: page,
);

final _before = _lesson(1, 40), _opened = _lesson(2, 90);

/// Another lesson is playing when the page opens; the player moves on a little later.
class _Player extends PlayerController {
  @override
  NowPlaying build() => NowPlaying(lesson: _before);

  @override
  Future<void> open(Lesson lesson, {bool autoplay = true}) async => state = NowPlaying(lesson: lesson);
}

/// Nothing saved: every read answers null.
class _NoPreferences implements SharedPreferencesWithCache {
  @override
  Object? noSuchMethod(Invocation invocation) => null;
}

class _Silent extends Fake implements AudioPlayerRepository {
  @override
  Duration get position => Duration.zero;
  @override
  Duration? get duration => null;
  @override
  bool get playing => false;
}

class _NoDownloads extends DownloadsController {
  @override
  Future<Map<int, DownloadStatus>> build() async => {};
}

/// Uses the real kitab, frame by frame: the drawn page must never go blank, be redrawn
/// or jump while focus mode opens and closes.
void main() {
  setUpAll(useKitabs);
  testWidgets('opening a dars and focus mode never blink', (tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => '.dart_tool',
    );
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    // Opened ahead of time, as main() does after the home page.
    await tester.runAsync(() async {
      warmUpKitab(_kitab);
      final opened = kitabDocument(_kitab).resolveListenable();
      while (opened.document == null) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    });

    for (final size in const [Size(800, 1700), Size(1700, 800)]) {
      void systemBars(bool shown) => tester.view
        ..padding = shown ? const FakeViewPadding(top: 60, bottom: 40) : FakeViewPadding.zero
        ..viewPadding = shown ? const FakeViewPadding(top: 60, bottom: 40) : FakeViewPadding.zero;
      tester.view.physicalSize = size;
      systemBars(true);

      await tester.pumpWidget(
        ProviderScope(
          key: ValueKey(size),
          overrides: [
            preferencesProvider.overrideWithValue(_NoPreferences()),
            lessonsProvider.overrideWith((ref) async => [_before, _opened]),
            audioPlayerRepositoryProvider.overrideWithValue(_Silent()),
            playerProvider.overrideWith(_Player.new),
            downloadsProvider.overrideWith(_NoDownloads.new),
            playbackStateProvider.overrideWith((ref) => const Stream.empty()),
            positionProvider.overrideWith((ref) => const Stream.empty()),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const LessonPage(lessonId: 2),
          ),
        ),
      );

      final scan = find.descendant(of: find.byType(KitabView), matching: find.byType(RawImage));
      ui.Image? drawn() {
        final images = tester.widgetList<RawImage>(scan);
        return images.isEmpty ? null : images.first.image;
      }

      // Opening: no spinner, and never the page of the lesson that was playing.
      for (var i = 0; i < 200 && drawn() == null; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
        await tester.pump(const Duration(milliseconds: 16));
        expect(find.byWidgetPredicate((w) => w is CircularProgressIndicator && w.value == null), findsNothing);
        final kitab = find.byType(KitabView);
        if (kitab.evaluate().isNotEmpty) expect(tester.widget<KitabView>(kitab).startPage, 90);
      }
      final image = drawn();
      expect(image, isNotNull);

      Rect page() => tester.getRect(find.byType(ShownPart).first);
      double corner() {
        final paper = find.ancestor(of: scan.first, matching: find.byType(ClipRRect)).first;
        return (tester.widget<ClipRRect>(paper).borderRadius as BorderRadius).topLeft.x;
      }

      final normal = page();
      expect(corner(), pageRadius);
      final panel = tester.getRect(find.byType(PlayerPanel));
      expect(panel.bottom, size.height / 2);

      for (final open in [true, false]) {
        await tester.tapAt(Offset(size.width / 4, size.height / 4));
        var last = page();
        for (var i = 0; i < 50; i++) {
          if (i == 22) systemBars(!open); // Android hides / shows them a moment later
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
          await tester.pump(const Duration(milliseconds: 16));
          expect(identical(drawn(), image), isTrue, reason: 'redrawn: $size open=$open frame=$i');
          final now = page();
          expect((now.top - last.top).abs(), lessThan(22), reason: 'jump: $size open=$open frame=$i');
          expect((now.width - last.width).abs(), lessThan(22), reason: 'jump: $size open=$open frame=$i');
          last = now;
        }
        if (open) {
          expect(last.width, closeTo(size.width / 2, 0.5));
        } else {
          expect(last, normal);
        }
        expect(corner(), open ? 0 : pageRadius);
      }
    }
  });
}
