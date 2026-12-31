import 'dart:async';
import 'dart:io';

import 'package:aqeedah/app/theme/app_theme.dart';
import 'package:aqeedah/core/theme/app_icons.dart';
import 'package:aqeedah/features/lessons/domain/entities/kitab.dart';
import 'package:aqeedah/features/player/data/kitab_files.dart';
import 'package:aqeedah/features/player/presentation/widgets/kitab_gate.dart';
import 'package:aqeedah/l10n/gen/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_fonts.dart';

const _kitab = Kitab(number: 3, id: 'shubuhat', title: 'كشف الشبهات', pdfBytes: 10000000);

/// Brings what the test says, when it says so, and keeps count of the downloads that run at once.
class _Files extends KitabFiles {
  _Files() : super(urisFor: (_) => const []);

  double here = 0;
  int running = 0, most = 0, asked = 0;
  void Function(double)? _onProgress;
  Completer<void>? _done;

  void come(double to) => _onProgress!(here = to);
  void finish() => _done!.complete();
  void breakOff() => _done!.completeError(const SocketException('gone'));

  @override
  Future<void> download(Kitab kitab, {void Function(double)? onProgress, CancelToken? cancel}) async {
    asked++;
    most = ++running > most ? running : most;
    _onProgress = onProgress;
    final done = _done = Completer();
    cancel!.whenCancel.then((e) {
      if (!done.isCompleted) done.completeError(e);
    }).ignore();
    try {
      await done.future;
    } finally {
      await Future<void>.delayed(const Duration(milliseconds: 50)); // it lets go of the file
      running--;
    }
  }

  @override
  Future<void> discard(Kitab kitab) async {
    expect(running, 0);
    here = 0;
  }
}

void main() {
  setUpAll(loadAppFonts);
  late _Files files;
  setUp(() {
    KitabFiles.folder = Directory.systemTemp.createTempSync('gate').path;
    files = _Files();
  });
  tearDown(() => Directory(KitabFiles.folder!).deleteSync(recursive: true));

  Future<void> show(
    WidgetTester tester, {
    String language = 'en',
    ThemeData? theme,
    Size size = const Size(384, 560),
    double letters = 1,
  }) async {
    tester.view
      ..devicePixelRatio = 2
      ..physicalSize = size * 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [kitabFilesProvider.overrideWithValue(files)],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme ?? AppTheme.light(),
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(letters)),
            child: child!,
          ),
          home: Scaffold(
            body: KitabGate(kitab: _kitab, child: () => const Text('the pages')),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> tap(WidgetTester tester, IconData icon) async {
    await tester.tap(find.byIcon(icon));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('a kitab is downloaded, paused, gone on with, and then it opens', (tester) async {
    await show(tester);
    expect(find.textContaining('10.0 MB'), findsOneWidget);
    expect(files.asked, 0); // never by itself
    await tap(tester, AppIcons.download);
    files.come(.32);
    await tester.pump();
    expect(find.text('3.2 of 10.0 MB'), findsOneWidget);
    await tap(tester, AppIcons.pause);
    expect(find.text('Paused · 3.2 of 10.0 MB'), findsOneWidget);
    expect(files.running, 0);
    await tap(tester, AppIcons.play);
    expect(find.text('3.2 of 10.0 MB'), findsOneWidget); // not back to the beginning
    files.come(1);
    files.finish();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();
    expect(find.text('the pages'), findsOneWidget);
  });

  testWidgets('dismissed, nothing of it is left and it is offered again', (tester) async {
    await show(tester);
    await tap(tester, AppIcons.download);
    files.come(.5);
    await tester.pump();
    await tap(tester, AppIcons.close);
    expect(files.here, 0);
    expect(find.text('Download the kitab'), findsOneWidget);
    // Also while it is paused.
    await tap(tester, AppIcons.download);
    files.come(.4);
    await tester.pump();
    await tap(tester, AppIcons.pause);
    await tap(tester, AppIcons.close);
    expect(files.here, 0);
    expect(find.text('Download the kitab'), findsOneWidget);
  });

  testWidgets('pressed quickly after each other, only one writes at a time', (tester) async {
    await show(tester);
    await tester.tap(find.byIcon(AppIcons.download));
    await tester.pump();
    for (final icon in [AppIcons.close, AppIcons.download, AppIcons.close, AppIcons.download]) {
      await tester.tap(find.byIcon(icon));
      await tester.pump(const Duration(milliseconds: 5));
    }
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
    expect((files.running, files.most), (1, 1));
    files.finish();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();
    expect(find.text('the pages'), findsOneWidget);
  });

  testWidgets('a lost connection says so and keeps what came; the app opened anew offers to go on', (tester) async {
    final part = File('${KitabFiles.pathOf(_kitab)}.${_kitab.pdfBytes}.part')
      ..createSync(recursive: true)
      ..writeAsBytesSync(List.filled(2500000, 0));
    await show(tester);
    expect(find.text('Paused · 2.5 of 10.0 MB'), findsOneWidget);
    await tap(tester, AppIcons.play);
    files.breakOff();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();
    expect(find.text('Download failed. Check your connection.'), findsOneWidget);
    expect(find.text('2.5 of 10.0 MB'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    // For real: what is left of it goes.
    await tester.runAsync(() => KitabFiles(urisFor: (_) => const []).discard(_kitab));
    expect(part.existsSync(), isFalse);
  });

  testWidgets('it fits: languages, colours, on its side, large letters', (tester) async {
    for (final (name, language, theme, size, letters) in [
      ('am', 'am', AppTheme.light(), const Size(384, 560), 1.0),
      ('ar', 'ar', AppTheme.sepia(), const Size(384, 560), 1.0),
      ('dark', 'en', AppTheme.dark(), const Size(384, 560), 1.0),
      ('low', 'am', AppTheme.light(), const Size(740, 190), 1.0),
      ('small', 'am', AppTheme.light(), const Size(320, 330), 1.6),
    ]) {
      files = _Files();
      await show(tester, language: language, theme: theme, size: size, letters: letters);
      if (autoUpdateGoldenFiles) {
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('shots/gate-$name-offer.png'));
      }
      await tester.ensureVisible(find.byIcon(AppIcons.download));
      await tap(tester, AppIcons.download);
      files.come(.45);
      await tester.pump();
      if (autoUpdateGoldenFiles) {
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('shots/gate-$name.png'));
      }
      expect(tester.takeException(), isNull, reason: name);
    }
  });
}
