import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aqeedah/core/theme/app_icons.dart';
import 'package:aqeedah/core/widgets/round_button.dart';
import 'package:aqeedah/app/theme/app_theme.dart';
import 'package:aqeedah/core/storage/preferences_provider.dart';
import 'package:aqeedah/features/downloads/domain/entities/download_status.dart';
import 'package:aqeedah/features/downloads/presentation/downloads_providers.dart';
import 'package:aqeedah/features/lessons/domain/entities/kitab.dart';
import 'package:aqeedah/features/lessons/domain/entities/lesson.dart';
import 'package:aqeedah/features/lessons/presentation/providers/lessons_providers.dart';
import 'package:aqeedah/features/player/domain/entities/playback.dart';
import 'package:aqeedah/features/player/domain/repositories/audio_player_repository.dart';
import 'package:aqeedah/features/player/presentation/pages/kitab_reader_page.dart';
import 'package:aqeedah/features/player/presentation/pages/audio_page.dart';
import 'package:aqeedah/features/player/presentation/pages/lesson_page.dart';
import 'package:aqeedah/features/player/presentation/player_providers.dart';
import 'package:aqeedah/features/player/presentation/widgets/kitab_view.dart';
import 'package:aqeedah/features/player/presentation/widgets/page_slider.dart';
import 'package:aqeedah/features/player/presentation/widgets/player_panel.dart';
import 'package:aqeedah/features/player/presentation/widgets/scan_page.dart';
import 'package:aqeedah/features/settings/domain/entities/app_settings.dart';
import 'package:aqeedah/features/settings/presentation/settings_providers.dart';
import 'package:aqeedah/l10n/gen/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'kitab_media.dart';

class _Prefs extends Fake implements SharedPreferencesWithCache {
  final values = <String, Object>{};
  @override
  bool? getBool(String key) => values[key] as bool?;
  @override
  Future<void> setBool(String key, bool value) async => values[key] = value;
  @override
  int? getInt(String key) => values[key] as int?;
  @override
  double? getDouble(String key) => values[key] as double?;
  @override
  String? getString(String key) => values[key] as String?;
  @override
  List<String>? getStringList(String key) => values[key] as List<String>?;
  @override
  Future<void> setInt(String key, int value) async => values[key] = value;
  @override
  Future<void> setDouble(String key, double value) async => values[key] = value;
  @override
  Future<void> setString(String key, String value) async => values[key] = value;
  @override
  Future<void> setStringList(String key, List<String> value) async => values[key] = value;
  @override
  Future<void> remove(String key) async => values.remove(key);
}

class _Audio extends Fake implements AudioPlayerRepository {
  final states = StreamController<PlaybackState>.broadcast(sync: true);
  final log = <String>[];
  final starts = <Duration>[];

  /// Loading waits for it.
  Completer<void>? gate;
  @override
  bool playing = false;
  @override
  Stream<Duration> get positionStream => const Stream.empty();
  @override
  Stream<PlaybackState> get stateStream => states.stream;
  final cutOffs = StreamController<Duration>.broadcast(sync: true);
  @override
  Stream<Duration> get cutOffStream => cutOffs.stream;
  @override
  Duration get position => const Duration(minutes: 40);
  @override
  Duration? get duration => const Duration(minutes: 40);
  @override
  Future<void> load(AudioTrack track, {Duration start = Duration.zero}) async {
    await gate?.future;
    log.add('load ${track.id}');
    starts.add(start);
  }

  @override
  Future<void> play() async => playing = true;
  @override
  Future<void> pause() async {
    playing = false;
    log.add('pause');
  }

  @override
  Future<void> stop() async => playing = false;
  @override
  Future<void> seek(Duration to) async => log.add('seek ${to.inSeconds}');
  @override
  Future<void> setSpeed(double speed) async {}

  void end() => states.add(const PlaybackState(playing: true, phase: PlaybackPhase.completed));
}

class _NoDownloads extends DownloadsController {
  @override
  Future<Map<int, DownloadStatus>> build() async => {};
}

const _kitab = Kitab(number: 6, id: 'ubudiyyah', title: 'العبودية', pdfBytes: 2435146);
const _other = Kitab(number: 7, id: 'ahbash', title: 'x', pdfBytes: 619553);

Lesson _lesson(int n, int page, int last, [Kitab kitab = _kitab, int? from]) => Lesson(
  kitab: kitab,
  number: n,
  audioFile: '$n.mp4',
  duration: const Duration(minutes: 40),
  sizeBytes: 100,
  startPage: page,
  pagesFrom: from,
  lastPage: last,
);

void main() {
  setUpAll(useKitabs);
  final lessons = [_lesson(1, 40, 43), _lesson(2, 43, 50), _lesson(1, 4, 8, _other)];
  final first = lessons[0], second = lessons[1];

  group('when a lesson ends', () {
    Future<(ProviderContainer, _Audio)> playing(
      LessonRepeat mode,
      Lesson lesson, [
      StudyMode study = StudyMode.audio,
    ]) async {
      final audio = _Audio();
      final c = ProviderContainer(
        overrides: [
          preferencesProvider.overrideWithValue(
            _Prefs()
              ..values['settings.repeat.v1'] = mode.name
              ..values['settings.mode.v1'] = study.name,
          ),
          lessonsProvider.overrideWith((ref) async => lessons),
          audioPlayerRepositoryProvider.overrideWithValue(audio),
          downloadsProvider.overrideWith(_NoDownloads.new),
        ],
      );
      addTearDown(c.dispose);
      await c.read(lessonsProvider.future);
      await c.read(playerProvider.notifier).open(lesson);
      audio.log.clear();
      audio.end();
      await Future<void>.delayed(const Duration(milliseconds: 5));
      return (c, audio);
    }

    test('a pause while the next one loads is kept', () async {
      final (c, audio) = await playing(LessonRepeat.all, first);
      audio.states.add(const PlaybackState(playing: true, phase: PlaybackPhase.ready));
      audio.gate = Completer();
      final opening = c.read(playerProvider.notifier).open(first);
      audio
        ..playing = false
        ..states.add(const PlaybackState(playing: false, phase: PlaybackPhase.loading));
      audio.gate!.complete();
      await opening;
      expect(audio.playing, isFalse);
    });

    test('a tap while the first one loads means: do not start', () async {
      final (c, audio) = await playing(LessonRepeat.all, first);
      final player = c.read(playerProvider.notifier);
      await player.close();
      audio
        ..playing = false
        ..gate = Completer();
      final opening = player.open(first);
      expect(c.read(playerProvider).starts, isTrue);
      await player.togglePlay();
      expect(c.read(playerProvider).starts, isFalse);
      audio.gate!.complete();
      await opening;
      expect(audio.playing, isFalse);
      await player.togglePlay();
      expect(audio.playing, isTrue);
    });

    test('cut off in the middle: it says so, and play tries again at that place', () async {
      final (c, audio) = await playing(LessonRepeat.off, first);
      final player = c.read(playerProvider.notifier);
      audio
        ..playing = false
        ..cutOffs.add(const Duration(minutes: 20));
      expect(c.read(playerProvider).failed, isTrue);
      expect(c.read(playerProvider).lesson, first);
      await player.togglePlay();
      expect(c.read(playerProvider).failed, isFalse);
      expect(audio.starts.last, const Duration(minutes: 20));
      expect(audio.playing, isTrue);

      // A place chosen while there is no connection counts too.
      audio.cutOffs.add(const Duration(minutes: 20));
      await player.seekTo(const Duration(minutes: 5));
      await player.retry();
      expect(audio.starts.last, const Duration(minutes: 5));
    });

    test('off: it stops', () async {
      final (c, audio) = await playing(LessonRepeat.off, first);
      expect(audio.log, ['pause']);
      expect(c.read(playerProvider).lesson, first);
    });

    test('one: it starts again', () async {
      final (_, audio) = await playing(LessonRepeat.one, first);
      expect(audio.log, ['seek 0']);
      expect(audio.playing, isTrue);
    });

    test('all: the next one plays, and after the last the first', () async {
      final (c, audio) = await playing(LessonRepeat.all, first);
      expect(audio.log, ['load ${second.id}']);
      expect(c.read(playerProvider).lesson, second);
      final (c2, audio2) = await playing(LessonRepeat.all, second);
      expect(audio2.log, ['load ${first.id}']);
      expect(c2.read(playerProvider).lesson, first);
    });

    test('with the kitab it stops, whatever was chosen for listening', () async {
      final (_, audio) = await playing(LessonRepeat.one, first, StudyMode.kitab);
      expect(audio.log, ['pause']);
    });

    test('the button goes off, all, one, off and is remembered', () {
      final prefs = _Prefs();
      final c = ProviderContainer(overrides: [preferencesProvider.overrideWithValue(prefs)]);
      addTearDown(c.dispose);
      final seen = <LessonRepeat>[];
      for (var i = 0; i < 3; i++) {
        c.read(settingsProvider.notifier).nextRepeat();
        seen.add(c.read(settingsProvider).repeat);
      }
      expect(seen, [LessonRepeat.all, LessonRepeat.one, LessonRepeat.off]);
    });
  });

  testWidgets('a lesson that explains earlier pages opens at its line, and they are there to turn back to', (
    tester,
  ) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => '.dart_tool',
    );
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = const Size(640, 1300);
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      warmUpKitab(_kitab);
      final opened = kitabDocument(_kitab).resolveListenable();
      while (opened.document == null) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    });
    Future<void> settle() async {
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
        await tester.pump(const Duration(milliseconds: 60));
      }
    }

    final prefs = _Prefs();
    final lesson = _lesson(3, 60, 62, _kitab, 58);
    Widget app() => ProviderScope(
      key: UniqueKey(),
      overrides: [
        preferencesProvider.overrideWithValue(prefs),
        lessonsProvider.overrideWith((ref) async => [_lesson(2, 55, 60), lesson]),
        audioPlayerRepositoryProvider.overrideWithValue(_Audio()),
        downloadsProvider.overrideWith(_NoDownloads.new),
        positionProvider.overrideWith((ref) => const Stream.empty()),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: LessonPage(lessonId: lesson.id),
      ),
    );
    await tester.pumpWidget(app());
    await settle();
    expect(find.textContaining('Page 60'), findsOneWidget);
    // Back, as far as its first page and no further.
    for (var i = 0; i < 4; i++) {
      await tester.fling(find.byType(KitabView), const Offset(-300, 0), 1200);
      await settle();
    }
    expect(find.textContaining('Page 58'), findsOneWidget);
    // Left there, it is reopened there.
    await tester.pumpWidget(app());
    await settle();
    expect(find.textContaining('Page 58'), findsOneWidget);
    // And on, over the page it starts on, to its last.
    for (var i = 0; i < 6; i++) {
      await tester.fling(find.byType(KitabView), const Offset(300, 0), 1200);
      await settle();
    }
    expect(find.textContaining('Page 62'), findsOneWidget);
  });

  testWidgets('a lesson shows only its pages and is reopened where it was left; the full kitab from the bar', (
    tester,
  ) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => '.dart_tool',
    );
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = const Size(640, 1300);
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      warmUpKitab(_kitab);
      final opened = kitabDocument(_kitab).resolveListenable();
      while (opened.document == null) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    });
    Future<void> settle([int frames = 10]) async {
      for (var i = 0; i < frames; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
        await tester.pump(const Duration(milliseconds: 60));
      }
    }

    final prefs = _Prefs();
    Widget app(Widget home, {String language = 'en', double letters = 1}) => ProviderScope(
      overrides: [
        preferencesProvider.overrideWithValue(prefs),
        lessonsProvider.overrideWith((ref) async => lessons),
        audioPlayerRepositoryProvider.overrideWithValue(_Audio()),
        downloadsProvider.overrideWith(_NoDownloads.new),
        positionProvider.overrideWith((ref) => const Stream.empty()),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(letters)),
          child: child!,
        ),
        home: home,
      ),
    );
    await tester.pumpWidget(app(LessonPage(lessonId: first.id)));
    await settle();

    // Opening the lesson starts nothing: the panel waits for play, and nothing is loaded.
    final container = ProviderScope.containerOf(tester.element(find.byType(LessonPage)));
    expect(find.byIcon(AppIcons.close), findsNothing);
    expect(find.textContaining('Page 40'), findsOneWidget);
    expect(find.byType(PlayerPanel), findsOneWidget);
    expect(container.read(playerProvider).lesson, isNull);
    // The page is what the student came for: on a phone this short the bar over it is thin.
    final sheet = tester.getRect(find.byType(ShownPart).first);
    expect(sheet.top, lessThan(96));
    expect(sheet.width, greaterThanOrEqualTo(296)); // of 320, on a phone this short
    await tester.tap(find.byIcon(AppIcons.play));
    await settle();
    expect(container.read(playerProvider).lesson, first);

    // Four pages: swiping on stops at the last one. The book runs from right to left.
    expect(find.textContaining('Page 40'), findsOneWidget);
    for (var i = 0; i < 6; i++) {
      await tester.fling(find.byType(KitabView), const Offset(300, 0), 1200);
      await settle(8);
    }
    expect(find.textContaining('Page 43'), findsOneWidget);

    // As fingers really move: each step after 16 ms. Back to the right one with the same the other way.
    Future<void> swipe(List<Offset> steps, {int wait = 0}) async {
      final finger = await tester.startGesture(const Offset(160, 260));
      var time = Duration.zero;
      for (final step in steps) {
        await tester.pump(const Duration(milliseconds: 16));
        await finger.moveBy(step, timeStamp: time += const Duration(milliseconds: 16));
      }
      if (wait > 0) await tester.pump(Duration(milliseconds: wait));
      await finger.up(timeStamp: time + Duration(milliseconds: wait));
      await settle(8);
    }

    final wrong = <String>[];
    var at = 43;
    for (final (name, steps, wait) in [
      ('a quick flick, far in one step', const [Offset(9, 1), Offset(48, 3), Offset(50, 3)], 0),
      (
        'a thumb that begins downwards',
        const [Offset(6, 16), Offset(9, 18), Offset(30, 12), Offset(45, 6), Offset(40, 0)],
        0,
      ),
      ('slowly a third of the way, then let go', [for (var i = 0; i < 22; i++) const Offset(5, 0)], 200),
    ]) {
      for (final way in [-1, 1]) {
        await swipe([for (final s in steps) Offset(s.dx * way, s.dy)], wait: wait);
        if (find.textContaining('Page ${at + way}').evaluate().isEmpty) {
          wrong.add('$name, way $way');
        } else {
          at += way;
        }
      }
    }
    // Hardly moved, or begun and taken back: the page stays.
    await swipe([for (var i = 0; i < 9; i++) const Offset(-5, 0)], wait: 200);
    if (find.textContaining('Page $at').evaluate().isEmpty) wrong.add('hardly moved');
    expect(wrong, isEmpty);
    while (at < 43) {
      await tester.fling(find.byType(KitabView), const Offset(300, 0), 1200);
      await settle(8);
      at++;
    }

    await tester.tap(find.text('Full kitab'));
    await settle(14);
    expect(find.byType(KitabReaderPage), findsOneWidget);
    final reader = find.descendant(of: find.byType(KitabReaderPage), matching: find.byType(PageSlider));
    expect(find.descendant(of: reader, matching: find.text('43')), findsOneWidget);

    // Dragging the slider changes the page itself; letting go leaves the kitab there.
    final slider = tester.getRect(find.descendant(of: reader, matching: find.byType(Slider)));
    final scrub = find.descendant(of: find.byType(PageScrub), matching: find.byType(RawImage));
    expect(scrub, findsNothing);
    final drag = await tester.startGesture(slider.center + const Offset(40, 0));
    await drag.moveTo(slider.center);
    await settle(12);
    expect(scrub, findsOneWidget);
    if (autoUpdateGoldenFiles) await expectLater(find.byType(MaterialApp), matchesGoldenFile('shots/reader.png'));
    final shown = tester.widget<PageScrub>(find.byType(PageScrub)).target.value!;
    await drag.up();
    await settle();
    expect(scrub, findsNothing);
    expect(find.descendant(of: reader, matching: find.text('$shown')), findsOneWidget);
    expect(prefs.values['reader.page.v1.ubudiyyah'], shown);
    expect(shown, greaterThan(50));

    // A double tap goes closer, a drag then moves the page, another one goes back.
    final paper = find.descendant(of: find.byType(KitabReaderPage), matching: find.byType(ShownPart));
    final whole = tester.getRect(paper);
    // As much room over the page as under it.
    final over = whole.top - tester.getRect(find.byType(SoftBackButton).last).bottom;
    expect(tester.getRect(reader).top - whole.bottom, closeTo(over, 1));
    Future<void> doubleTap() async {
      await tester.tapAt(const Offset(160, 300));
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tapAt(const Offset(160, 300));
      await settle();
    }

    await doubleTap();
    final close = tester.getRect(paper);
    expect(close.width, closeTo(whole.width * ScanPage.doubleTapZoom, 1));
    await tester.dragFrom(const Offset(160, 300), const Offset(60, 40));
    await settle();
    expect(tester.getRect(paper).left, greaterThan(close.left + 30));
    expect(find.descendant(of: reader, matching: find.text('$shown')), findsOneWidget); // the same page
    if (autoUpdateGoldenFiles) await expectLater(find.byType(MaterialApp), matchesGoldenFile('shots/zoomed.png'));
    await doubleTap();
    expect(tester.getRect(paper), whole);

    // Two fingers.
    final one = await tester.startGesture(const Offset(140, 300), pointer: 11);
    final two = await tester.startGesture(const Offset(180, 300), pointer: 12);
    for (var i = 0; i < 4; i++) {
      await one.moveBy(const Offset(-10, 0));
      await two.moveBy(const Offset(10, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await one.up();
    await two.up();
    await settle();
    expect(tester.getRect(paper).width, greaterThan(whole.width * 1.8));
    await doubleTap();

    // Tapping the page hides the bars; back brings them back, then returns to the lesson.
    await tester.tapAt(const Offset(160, 300));
    await settle();
    expect(tester.getSize(find.ancestor(of: reader, matching: find.byType(ClipRect)).first).height, 0);
    expect(tester.getRect(paper).center.dy, closeTo(325, 1)); // alone on the screen: in the middle
    await tester.binding.handlePopRoute();
    await settle();
    expect(find.byType(KitabReaderPage), findsOneWidget);
    await tester.binding.handlePopRoute();
    await settle(14);
    expect(find.byType(KitabReaderPage), findsNothing);
    expect(find.textContaining('Page 43'), findsOneWidget);

    // Only to listen, and back to the pages: the same lesson, and the next one opens the same way.
    await tester.tap(find.text('Audio'));
    await settle();
    expect(find.byType(LessonPage), findsNothing);
    expect(tester.widget<AudioPage>(find.byType(AudioPage)).lessonId, first.id);
    expect(prefs.values['settings.mode.v1'], 'audio');
    expect(container.read(playerProvider).lesson, first); // it plays on
    await tester.tap(find.text('Kitab'));
    await settle();
    expect(find.byType(AudioPage), findsNothing);
    expect(find.textContaining('Page 43'), findsOneWidget);
    expect(prefs.values['settings.mode.v1'], 'kitab');

    // Left and opened again: at the page it was left at, with nothing carried over but what is saved.
    expect(prefs.values['progress.pages.v1'], '${first.id}:43');
    Future<void> reopen(int lesson, {int? page}) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(app(LessonPage(lessonId: lesson, page: page)));
      await settle();
    }

    await reopen(first.id);
    expect(find.textContaining('Page 43'), findsOneWidget);
    // Another lesson has its own; a bookmark comes first, and counts as the place from then on.
    await reopen(second.id);
    expect(find.textContaining('Page 43'), findsOneWidget);
    await reopen(first.id, page: 41);
    expect(find.textContaining('Page 41'), findsOneWidget);
    await reopen(first.id);
    expect(find.textContaining('Page 41'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Whatever the phone, the page is as wide as it can be, never smaller for the sake of the bars, and
    // stands midway between the words over it and the controls.
    for (final (size, bars) in const [
      (Size(384, 832), (35.5, 15.0)),
      (Size(360, 780), (28.0, 15.0)),
      (Size(360, 800), (24.0, 48.0)),
      (Size(412, 915), (32.0, 24.0)),
      (Size(360, 640), (24.0, 0.0)),
    ]) {
      tester.view.physicalSize = size * 2;
      tester.view.padding = tester.view.viewPadding = FakeViewPadding(top: bars.$1 * 2, bottom: bars.$2 * 2);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(app(LessonPage(lessonId: first.id)));
      await settle();
      final page = tester.getRect(find.byType(ShownPart).first);
      final words = tester.getRect(find.text('Full kitab')), controls = tester.getRect(find.byType(PlayerPanel));
      final over = page.top - words.bottom, under = controls.top - page.bottom;
      expect(under, closeTo(over + spaceUnderBar, 2), reason: '$size');
      expect(over, greaterThanOrEqualTo(0), reason: '$size');
      // The thinnest bar would leave this much.
      final most = size.height - bars.$1 - 84 - controls.height - 8;
      final ratio = page.width / page.height;
      expect(page.width, closeTo(math.min(size.width - 8, most * ratio), 1), reason: '$size');
    }
    tester.view.resetPadding();
    tester.view.resetViewPadding();

    // The bar fits the narrowest phone in every language, with large letters, upright and on its side.
    for (final language in ['am', 'ar', 'en']) {
      for (final size in const [Size(640, 1300), Size(1300, 640)]) {
        tester.view.physicalSize = size;
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(app(LessonPage(lessonId: first.id), language: language, letters: 1.6));
        await settle(4);
        expect(find.byType(PlayerPanel), findsOneWidget);
        expect(tester.takeException(), isNull, reason: '$language $size');
      }
    }

    // A tap on the lesson's name brings the lessons in from the side, from top to foot of the screen.
    await tester.tap(find.textContaining('Lesson ${first.number}').first);
    await tester.pumpAndSettle();
    final list = tester.getRect(find.byType(ListView).last),
        screen = tester.view.physicalSize / tester.view.devicePixelRatio;
    expect(list.left, 0);
    expect(list.bottom, screen.height);
    expect(list.width, lessThan(screen.width * .6));

    // A lesson that starts low on its page: on its side the page opens at the line, also when the
    // phone is turned with the page open; upright the whole page is seen.
    tester.view.physicalSize = const Size(1300, 640);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      app(
        OrientationBuilder(
          builder: (_, turned) => Scaffold(
            body: KitabView(
              kitab: first.kitab,
              startPage: 41,
              startLine: (top: .6, bottom: .64),
              focus: kAlwaysDismissedAnimation,
              fitWidth: turned == Orientation.landscape,
            ),
          ),
        ),
      ),
    );
    await settle();
    double line() {
      final page = tester.getRect(find.byType(ShownPart));
      return page.top + page.height * .6;
    }

    expect(line(), inInclusiveRange(20, 160));
    tester.view.physicalSize = const Size(640, 1300);
    await settle();
    expect(tester.getRect(find.byType(ShownPart)).top, greaterThanOrEqualTo(0));
    tester.view.physicalSize = const Size(1300, 640);
    await settle();
    expect(line(), inInclusiveRange(20, 160));
  });
}
