import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aqeedah/app/theme/app_theme.dart';
import 'package:aqeedah/core/storage/preferences_provider.dart';
import 'package:aqeedah/features/downloads/domain/entities/download_status.dart';
import 'package:aqeedah/features/downloads/presentation/downloads_providers.dart';
import 'package:aqeedah/features/lessons/data/models/lesson_mapper.dart';
import 'package:aqeedah/features/lessons/presentation/providers/lessons_providers.dart';
import 'package:aqeedah/features/player/data/kitab_files.dart';
import 'package:aqeedah/features/player/domain/entities/playback.dart';
import 'package:aqeedah/features/player/presentation/pages/lesson_page.dart';
import 'package:aqeedah/features/player/presentation/player_providers.dart';
import 'package:aqeedah/features/player/presentation/widgets/kitab_view.dart';
import 'package:aqeedah/features/player/presentation/widgets/scan_page.dart';
import 'package:aqeedah/l10n/gen/app_localizations.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_fonts.dart';
import 'kitab_media.dart';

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

/// The pages are shown without their empty edges: all of a kitab in one shape, whole, and with the marks still on their
/// lines.
void main() {
  setUpAll(loadAppFonts);

  final json = jsonDecode(File('assets/data/lessons.json').readAsStringSync()) as Map<String, dynamic>;
  final kutub = {for (final k in json['kutub'] as List) (k as Map<String, dynamic>)['n'] as int: kitabFromJson(k)};
  final all = [for (final l in json['lessons'] as List) lessonFromJson(l as Map<String, dynamic>, kutub)];

  testWidgets('real pages', (tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => '.dart_tool',
    );
    addTearDown(tester.view.reset);
    useKitabs();
    final documents = <int, PdfDocument>{};
    await tester.runAsync(() async {
      for (final kitab in kutub.values.where(KitabFiles.has)) {
        final opened = kitabDocument(kitab).resolveListenable();
        while (opened.document == null) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
        }
        documents[kitab.number] = opened.document!;
      }
    });
    expect(documents.length, 11);

    Future<void> settle([int frames = 14]) async {
      for (var i = 0; i < frames; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
        await tester.pump(const Duration(milliseconds: 60));
      }
    }

    Future<void> show(Widget home, Size size, {ThemeData? theme}) async {
      tester.view
        ..devicePixelRatio = 2
        ..physicalSize = size * 2
        ..viewPadding = FakeViewPadding(top: size.width < size.height ? 71 : 0, bottom: 48)
        ..padding = FakeViewPadding(top: size.width < size.height ? 71 : 0, bottom: 48);
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            preferencesProvider.overrideWithValue(_NoPreferences()),
            lessonsProvider.overrideWith((ref) async => all),
            playerProvider.overrideWith(_Player.new),
            downloadsProvider.overrideWith(_NoDownloads.new),
            playbackStateProvider.overrideWith((ref) => const Stream.empty()),
            positionProvider.overrideWith((ref) => const Stream.empty()),
          ],
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: theme ?? AppTheme.light(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: home,
          ),
        ),
      );
      await settle();
    }

    Future<void> shot(String name) async {
      if (autoUpdateGoldenFiles) await expectLater(find.byType(MaterialApp), matchesGoldenFile('shots/page-$name.png'));
    }

    for (final MapEntry(key: number, value: document) in documents.entries) {
      final id = kutub[number]!.id;
      // Turning the pages, they are all equally high; the covers are as they are.
      final shapes = <double>{};
      for (var page = 1; page <= document.pages.length; page++) {
        final part = shownPart(document, page), scan = document.pages[page - 1];
        if (part.width == 1 && part.height == 1) continue;
        shapes.add(scan.height * part.height / (scan.width * part.width));
      }
      final sorted = shapes.toList()..sort();
      expect(sorted.last - sorted.first, lessThan(.002), reason: id);
      expect(sorted.first, closeTo(1.517, .002), reason: id);
      // Every start and end lies on what is shown.
      for (final l in all.where((l) => l.kitab.number == number)) {
        final part = shownPart(document, l.startPage);
        expect(part.width, id == 'thalatha' ? 1 : lessThan(1), reason: '$id ${l.number}: a cover?');
        if (l.startLine case final line?) {
          expect(line.top >= part.top && line.bottom <= part.bottom, isTrue, reason: '$id ${l.number}: $line in $part');
        }
        if (l.endLine case final end?) {
          final last = shownPart(document, l.lastPage!);
          expect(end, inInclusiveRange(last.top, last.bottom), reason: '$id ${l.number}: end');
        }
      }
    }

    const phone = Size(384, 832);
    for (final kitab in kutub.values.where((k) => documents.containsKey(k.number))) {
      final lesson = all.where((l) => l.kitab == kitab).elementAt(3);
      await show(LessonPage(lessonId: lesson.id), phone);
      // It stands where the page of Bulugh does: close under the bar, hardly further from the controls.
      final paper = tester.getRect(find.byType(ShownPart).first), room = tester.getRect(find.byType(KitabView));
      expect(paper.top - room.top, inInclusiveRange(1.5, 6), reason: kitab.id);
      expect(room.bottom - paper.bottom, lessThan(11), reason: kitab.id);
      await shot(kitab.id);
    }
    // Kashf, scanned in many sizes: the page stands still while its neighbour comes in.
    final kashf = all.where((l) => l.kitab.id == 'shubuhat').elementAt(4);
    await show(LessonPage(lessonId: kashf.id), phone);
    final before = tester.getRect(find.byType(ShownPart).first);
    await tester.fling(find.byType(KitabView), const Offset(300, 0), 1200);
    await settle();
    final after = tester.getRect(find.byType(ShownPart).first);
    expect(after.height, closeTo(before.height, .5));
    expect(after.top, closeTo(before.top, .5));
    await shot('shubuhat-next');
    await show(LessonPage(lessonId: kashf.id), phone, theme: AppTheme.dark());
    await shot('shubuhat-dark');
    await show(LessonPage(lessonId: kashf.id), const Size(832, 384), theme: AppTheme.sepia());
    await shot('shubuhat-landscape');
  }, timeout: const Timeout(Duration(minutes: 4)));
}
