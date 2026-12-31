import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:aqeedah/app/theme/app_theme.dart';
import 'package:aqeedah/core/config/app_config.dart';
import 'package:aqeedah/core/storage/preferences_provider.dart';
import 'package:aqeedah/core/theme/app_icons.dart';
import 'package:aqeedah/core/utils/format.dart';
import 'package:aqeedah/core/widgets/arabic_text.dart';
import 'package:aqeedah/core/widgets/choice_row.dart';
import 'package:aqeedah/core/widgets/edge_progress.dart';
import 'package:aqeedah/core/widgets/page_edges.dart';
import 'package:aqeedah/core/widgets/round_button.dart';
import 'package:aqeedah/core/widgets/thin_progress.dart';
import 'package:aqeedah/core/widgets/undo_message.dart';
import 'package:aqeedah/features/bookmarks/bookmarks.dart';
import 'package:aqeedah/features/bookmarks/bookmarks_page.dart';
import 'package:aqeedah/features/downloads/domain/entities/download_status.dart';
import 'package:aqeedah/features/downloads/presentation/downloads_providers.dart';
import 'package:aqeedah/features/downloads/presentation/widgets/download_button.dart';
import 'package:aqeedah/features/lessons/data/models/lesson_mapper.dart';
import 'package:aqeedah/features/lessons/domain/entities/kitab.dart';
import 'package:aqeedah/features/lessons/domain/entities/lesson.dart';
import 'package:aqeedah/features/lessons/domain/usecases/group_lessons.dart';
import 'package:aqeedah/features/lessons/presentation/pages/home_page.dart';
import 'package:aqeedah/features/lessons/presentation/pages/kitab_page.dart';
import 'package:aqeedah/features/lessons/presentation/providers/lessons_providers.dart';
import 'package:aqeedah/features/lessons/presentation/widgets/chapters_card.dart';
import 'package:aqeedah/features/lessons/presentation/widgets/continue_card.dart';
import 'package:aqeedah/features/lessons/presentation/widgets/heard_line.dart';
import 'package:aqeedah/features/lessons/presentation/widgets/kitab_card.dart';
import 'package:aqeedah/features/lessons/presentation/widgets/kitab_cover.dart';
import 'package:aqeedah/features/lessons/presentation/widgets/kitab_name.dart';
import 'package:aqeedah/features/lessons/presentation/widgets/kitab_row.dart';
import 'package:aqeedah/features/lessons/presentation/widgets/kitab_summary.dart';
import 'package:aqeedah/features/lessons/presentation/widgets/lesson_in_hand_card.dart';
import 'package:aqeedah/features/lessons/presentation/widgets/lesson_tile.dart';
import 'package:aqeedah/features/lessons/presentation/widgets/other_card.dart';
import 'package:aqeedah/features/lessons/presentation/widgets/search_field.dart';
import 'package:aqeedah/features/player/domain/entities/playback.dart';
import 'package:aqeedah/features/player/domain/repositories/audio_player_repository.dart';
import 'package:aqeedah/features/player/presentation/keep_awake.dart';
import 'package:aqeedah/features/player/presentation/pages/audio_page.dart';
import 'package:aqeedah/features/player/presentation/pages/lesson_page.dart';
import 'package:aqeedah/features/player/presentation/player_providers.dart';
import 'package:aqeedah/features/player/presentation/widgets/kitab_scaffold.dart';
import 'package:aqeedah/features/player/presentation/widgets/lesson_picker.dart';
import 'package:aqeedah/features/player/presentation/widgets/mini_player.dart';
import 'package:aqeedah/features/player/presentation/widgets/page_slider.dart';
import 'package:aqeedah/features/player/presentation/widgets/player_panel.dart';
import 'package:aqeedah/features/progress/data/progress_repository_impl.dart';
import 'package:aqeedah/features/progress/domain/entities/listening_progress.dart';
import 'package:aqeedah/features/progress/presentation/progress_providers.dart';
import 'package:aqeedah/features/reminder/domain/reminder.dart';
import 'package:aqeedah/features/reminder/presentation/widgets/reminder_sheet.dart';
import 'package:aqeedah/features/settings/data/settings_repository_impl.dart';
import 'package:aqeedah/features/settings/domain/entities/app_settings.dart';
import 'package:aqeedah/features/settings/presentation/pages/settings_page.dart';
import 'package:aqeedah/features/settings/presentation/settings_providers.dart';
import 'package:aqeedah/features/study/domain/step_by_step.dart';
import 'package:aqeedah/l10n/gen/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_fonts.dart';
import 'kitab_media.dart';

class _Preferences implements SharedPreferencesWithCache {
  _Preferences([Map<String, Object>? saved]) : saved = saved ?? {};

  final Map<String, Object> saved;

  @override
  String? getString(String key) => saved[key] as String?;
  @override
  bool? getBool(String key) => saved[key] as bool?;
  @override
  int? getInt(String key) => saved[key] as int?;
  @override
  double? getDouble(String key) => saved[key] as double?;
  @override
  List<String>? getStringList(String key) => saved[key] as List<String>?;
  @override
  Future<void> setString(String key, String value) async => saved[key] = value;
  @override
  Future<void> setBool(String key, bool value) async => saved[key] = value;
  @override
  Future<void> setInt(String key, int value) async => saved[key] = value;
  @override
  Future<void> setDouble(String key, double value) async => saved[key] = value;
  @override
  Future<void> setStringList(String key, List<String> value) async => saved[key] = value;
  @override
  Object? noSuchMethod(Invocation invocation) => null;
}

void _repaint(Element element) {
  element.renderObject?.markNeedsPaint();
  element.visitChildren(_repaint);
}

class _Player extends PlayerController {
  _Player([this.lesson]);

  final Lesson? lesson;
  static final opened = <int>[];
  static int toggled = 0;

  @override
  Future<void> open(Lesson lesson, {bool autoplay = true}) async => opened.add(lesson.id);

  @override
  Future<void> togglePlay() async => toggled++;

  @override
  Future<void> close() async => state = const NowPlaying();

  @override
  NowPlaying build() => NowPlaying(lesson: lesson);
}

class _Silent extends Fake implements AudioPlayerRepository {
  @override
  Stream<PlaybackState> get stateStream => const Stream.empty();
  @override
  Duration get position => Duration.zero;
  @override
  Duration? get duration => null;
  @override
  bool get playing => false;
  @override
  Future<void> setVolume(double volume) async {}
}

/// Easy on the eyes: no letters smaller than 14, and no shadows. [lifted]: but under a small menu, or what is in the
/// hand.
void _expectCalm(String page, {bool lifted = false}) {
  Iterable<T> all<T extends RenderObject>(Type widget) =>
      find.byType(widget).evaluate().map((e) => e.renderObject).whereType<T>();
  for (final paragraph in all<RenderParagraph>(RichText)) {
    paragraph.text.visitChildren((span) {
      final style = span.style ?? paragraph.text.style;
      final icon = const ['AppIcons', 'MaterialIcons'].contains(style?.fontFamily);
      final size = icon ? 14.0 : paragraph.textScaler.scale(style?.fontSize ?? 14);
      expect(size, greaterThanOrEqualTo(14), reason: '$page: ${span.toPlainText()}');
      return true;
    });
  }
  if (lifted) return;
  for (final box in all<RenderDecoratedBox>(DecoratedBox)) {
    final shadows = switch (box.decoration) {
      BoxDecoration(:final boxShadow?) => boxShadow,
      ShapeDecoration(:final shadows?) => shadows,
      _ => const <BoxShadow>[],
    };
    expect(shadows.where((s) => s.blurRadius > 0 || s.offset != Offset.zero), isEmpty, reason: page);
  }
  for (final material in find.byType(Material).evaluate()) {
    expect((material.widget as Material).elevation, 0, reason: page);
  }
}

/// A page with what opens the panel of lessons.
class _Menu extends StatelessWidget {
  const _Menu(this.lesson, {this.onGo});

  final Lesson lesson;
  final void Function(Lesson lesson, int? page)? onGo;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Padding(
      padding: EdgeInsets.fromLTRB(pageEdge(context), isLow(context) ? 10 : 90, 20, 0),
      child: Align(
        alignment: AlignmentDirectional.topStart,
        child: Builder(
          builder: (at) => TextButton(
            onPressed: () => showLessonPicker(at, current: lesson, onGo: onGo ?? (_, _) {}, onLocked: (_) {}),
            child: const Text('…'),
          ),
        ),
      ),
    ),
  );
}

class _Downloads extends DownloadsController {
  _Downloads(this.here);

  final Map<int, DownloadStatus> here;
  final asked = <int>[], deleted = <int>[];

  @override
  Future<Map<int, DownloadStatus>> build() async => here;

  @override
  Future<void> download(Lesson lesson) async => asked.add(lesson.id);

  @override
  Future<void> delete(int lesson) async => deleted.add(lesson);
}

class _Progress extends ProgressController {
  _Progress(this.progress);

  final ListeningProgress progress;

  @override
  ListeningProgress build() => progress;
}

const _aWhile = Duration(minutes: 9);

void main() {
  setUpAll(useKitabs);
  setUpAll(loadAppFonts);

  final json = jsonDecode(File('assets/data/lessons.json').readAsStringSync()) as Map<String, dynamic>;
  final kutub = {for (final k in json['kutub'] as List) (k as Map<String, dynamic>)['n'] as int: kitabFromJson(k)};
  final all = [for (final l in json['lessons'] as List) lessonFromJson(l as Map<String, dynamic>, kutub)];
  List<Lesson> of(int kitab) => [
    for (final l in all)
      if (l.kitab.number == kitab) l,
  ];

  List<TopicLessons> topicsOf(int kitab) => const GroupByTopic()(of(kitab));

  group('topics', () {
    test('chapters in the kitabs that are divided cleanly, in Arabic', () {
      expect({for (final k in kutub.values) k.id: topicsOf(k.number).length}..removeWhere((_, topics) => topics == 0), {
        'shubuhat': 5,
        'wasitiyya': 8,
        'ubudiyyah': 5,
        'fath-majeed': 68,
      });
      for (final topic in all.expand((l) => [...l.topics, ...l.about])) {
        expect(topic, matches(RegExp(r'^[\u0600-\u06ff\ufdfa\ufd3e\ufd3f :!()ـ]+$')));
      }
    });

    test('a short text under every lesson of six others, never both, and nothing where it is not clean', () {
      final texts = {for (final k in kutub.values) k.id: of(k.number).where((l) => l.about.isNotEmpty).length};
      expect(texts..removeWhere((_, n) => n == 0), {
        'droos': 7,
        'thalatha': 7,
        'usul-sunnah': 8,
        'ahbash': 7,
        'jahiliya': 70,
        'tahawiya': 119,
      });
      for (final l in all) {
        expect(l.about.length, lessThanOrEqualTo(2));
        expect(l.about.isEmpty || l.topics.isEmpty, isTrue);
        if (l.kitab.id == 'barbahari') expect([...l.about, ...l.topics], isEmpty);
      }
    });

    test('they follow the kitab and leave no lesson out', () {
      for (final k in [3, 5, 6, 11]) {
        var last = 0;
        for (final topic in topicsOf(k)) {
          final numbers = [for (final l in topic.lessons) l.number];
          expect(numbers, [for (var i = 0; i < numbers.length; i++) numbers.first + i], reason: topic.name);
          // It goes on from the topic before, in the same lesson or in the next.
          expect(numbers.first - last, inInclusiveRange(0, 1), reason: topic.name);
          last = numbers.last;
        }
        expect(last, of(k).length, reason: '$k');
      }
    });

    test('a lesson in which one ends and the next begins is under both', () {
      final numbers = [for (final t in topicsOf(6)) t.lessons.map((l) => l.number)];
      expect(numbers[0].last, 5);
      expect(numbers[1].first, 5);
    });
  });

  group('the lesson to study in one kitab', () {
    const next = NextLesson();
    final lessons = of(6);
    int? number(ListeningProgress p, {bool inOrder = false}) => next.inKitab(lessons, p, inOrder: inOrder)?.number;

    test('goes on where this kitab was left, whatever was heard elsewhere', () {
      expect(number(const ListeningProgress(lastLesson: 1002)), 1);
      expect(number(const ListeningProgress(completed: {6001, 6002}, lastLesson: 1002)), 3);
      // Of several begun the one played last, which stands at the end.
      const tried = Duration(seconds: 9), heard = Duration(minutes: 3);
      expect(number(const ListeningProgress(positions: {6005: heard, 6030: tried}, lastLesson: 1002)), 30);
      expect(number(const ListeningProgress(positions: {6030: tried, 6005: heard}, lastLesson: 1002)), 5);
      expect(
        number(const ListeningProgress(completed: {6001, 6005}, positions: {6030: tried, 6005: heard}, lastLesson: 1)),
        6,
      );
      // One that was only opened is forgotten once another kitab is.
      expect(
        number(const ListeningProgress(completed: {6001, 6002}, positions: {6030: Duration.zero}, lastLesson: 1002)),
        3,
      );
      expect(number(const ListeningProgress(completed: {6009}, lastLesson: 6009)), 10);
      expect(number(const ListeningProgress(completed: {6009}, lastLesson: 6009), inOrder: true), 1);
    });

    test('a finished kitab has none', () {
      expect(number(ListeningProgress(completed: {for (final l in lessons) l.id}, lastLesson: 6037)), isNull);
    });
  });

  group('reminders', () {
    test('kitabs at the same time share one notification', () {
      final slots = reminderSlots(const {
        11: Reminder(minutes: 1200),
        6: Reminder(minutes: 1200, days: {1, 5}),
        3: Reminder(minutes: 1230, days: {5}),
      });
      expect(slots, hasLength(8)); // seven evenings, and Friday's second
      expect(
        [
          for (final s in slots.where((s) => s.kutub.length == 2)) [s.day, ...s.kutub],
        ],
        [
          [1, 6, 11],
          [5, 6, 11],
        ],
      );
      expect({for (final s in slots) s.id}, hasLength(slots.length));
    });

    test('all kitabs every day at their own times stay far below what the phone allows', () {
      final slots = reminderSlots({for (final k in kutub.keys) k: Reminder(minutes: 600 + k)});
      expect(slots, hasLength(77));
      expect({for (final s in slots) s.id}, hasLength(77));
    });

    test('are kept', () async {
      final prefs = _Preferences();
      const reminders = {
        6: Reminder(minutes: 615, days: {1, 3, 5}),
        11: Reminder(),
      };
      await SettingsRepositoryImpl(prefs).save(const AppSettings(reminders: reminders));
      expect(SettingsRepositoryImpl(prefs).load().reminders, reminders);
      await SettingsRepositoryImpl(prefs).save(const AppSettings());
      expect(SettingsRepositoryImpl(prefs).load().reminders, isEmpty);
    });

    test('the one reminder of older versions stays with the kitab last heard', () {
      final prefs = _Preferences({
        'settings.reminderOn.v1': true,
        'settings.reminderAt.v1': 300,
        'settings.reminderDays.v1': ['5', '6'],
        'progress.last.v1': 10007,
      });
      const kept = {
        10: Reminder(minutes: 300, days: {5, 6}),
      };
      expect(SettingsRepositoryImpl(prefs).load().reminders, kept);
      prefs.saved['progress.last.v1'] = 6001; // another kitab since: it does not move
      expect(SettingsRepositoryImpl(prefs).load().reminders, kept);
      expect(SettingsRepositoryImpl(_Preferences({'settings.reminderOn.v1': false})).load().reminders, isEmpty);
    });
  });

  Widget app(
    Widget home,
    _Preferences prefs,
    ListeningProgress progress,
    ThemeData theme,
    String language,
    double text,
    Lesson? playing,
    _Downloads downloads,
  ) => ProviderScope(
    key: UniqueKey(),
    overrides: [
      preferencesProvider.overrideWithValue(prefs),
      playerProvider.overrideWith(() => _Player(playing)),
      audioPlayerRepositoryProvider.overrideWithValue(_Silent()),
      downloadsProvider.overrideWith(() => downloads),
      progressProvider.overrideWith(() => _Progress(progress)),
      kutubProvider.overrideWithValue(AsyncData(kutub.values.toList())),
      lessonsProvider.overrideWithValue(AsyncData(all)),
      kitabLessonsProvider.overrideWithValue(AsyncData(const GroupByKitab()(kutub.values.toList(), all))),
      playbackStateProvider.overrideWith((ref) => const Stream.empty()),
      positionProvider.overrideWith((ref) => Stream.value(const Duration(minutes: 9))),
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

  Future<void> show(
    WidgetTester tester,
    Widget page, {
    _Preferences? prefs,
    ListeningProgress progress = const ListeningProgress(),
    Size size = const Size(360, 780),
    ThemeData? theme,
    String language = 'en',
    double text = 1,
    EdgeInsets bars = EdgeInsets.zero,
    Lesson? playing,
    _Downloads? downloads,
  }) async {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = size * 2;
    tester.view.padding = tester.view.viewPadding = FakeViewPadding(
      left: bars.left * 2,
      top: bars.top * 2,
      right: bars.right * 2,
      bottom: bars.bottom * 2,
    );
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      app(
        page,
        prefs ?? _Preferences(),
        progress,
        theme ?? AppTheme.light(),
        language,
        text,
        playing,
        downloads ?? _Downloads({}),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> shot(String name) async {
    _expectCalm(name, lifted: name.contains('moving') || name.startsWith('delete'));
    if (!autoUpdateGoldenFiles) return;
    // With covers and soft shadows, which tests leave out.
    final tester = TestWidgetsFlutterBinding.instance;
    await tester.runAsync(() async {
      for (final image in find.byType(Image).evaluate()) {
        await precacheImage((image.widget as Image).image, image);
      }
    });
    debugDisableShadows = false;
    WidgetsBinding.instance.rootElement!.visitChildren(_repaint);
    await tester.pump(const Duration(milliseconds: 300));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('shots/$name.png'));
    debugDisableShadows = true;
    WidgetsBinding.instance.rootElement!.visitChildren(_repaint);
    await tester.pump();
  }

  test('an update keeps everything that version 1.1.0 saved', () async {
    final prefs = _Preferences({
      'progress.positions.v1': '6014:345,3002:60',
      'progress.completed.v1': ['1001', '6013'],
      'progress.last.v1': 6014,
      'bookmarks.v1': ['{"l":6014,"s":700,"p":72}'],
      'settings.theme.v1': 'sepia',
      'settings.language.v1': 'ar',
      'settings.speed.v1': 1.25,
      'settings.repeat.v1': 'one',
      'settings.stepByStep.v1': true,
      'settings.mode.v1': 'audio',
      'settings.reminderOn.v1': true,
      'settings.reminderAt.v1': 1200,
      'settings.reminderDays.v1': ['1', '2', '3', '4', '5', '6', '7'],
    });
    for (var launch = 1; launch <= 2; launch++) {
      final progress = ProgressRepositoryImpl(prefs).load(), settings = SettingsRepositoryImpl(prefs).load();
      expect(progress.positions, {6014: const Duration(seconds: 345), 3002: const Duration(seconds: 60)});
      expect(progress.completed, {1001, 6013});
      expect(progress.lastLesson, 6014);
      expect(
        (settings.theme, settings.languageCode, settings.speed, settings.repeat, settings.stepByStep, settings.mode),
        (ThemePreference.sepia, 'ar', 1.25, LessonRepeat.one, true, StudyMode.audio),
      );
      expect(settings.reminders, const {6: Reminder(minutes: 1200)});
      expect(settings.keepAwake, isFalse);
      expect(settings.kitabOrder, isEmpty);
      final container = ProviderContainer(overrides: [preferencesProvider.overrideWithValue(prefs)]);
      expect(container.read(bookmarksProvider), const [Bookmark(lesson: 6014, at: Duration(seconds: 700), page: 72)]);
      container.dispose();
      // Saved by this version, and opened again.
      await ProgressRepositoryImpl(prefs).save(progress);
      await SettingsRepositoryImpl(prefs).save(settings);
    }
  });

  test('the version under the settings is that of the app', () {
    expect(File('pubspec.yaml').readAsStringSync(), contains('\nversion: ${AppInfo.version}+'));
  });

  test('the screen stays on only inside a lesson, and only when chosen', () async {
    final calls = <Object?>[];
    TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('dars/screen'),
      (call) async => calls.add(call.arguments),
    );
    final container = ProviderContainer(overrides: [preferencesProvider.overrideWithValue(_Preferences())]);
    addTearDown(container.dispose);
    final settings = container.read(settingsProvider.notifier);
    final lesson = container.listen(keepAwakeProvider, (_, _) {});
    await container.pump();
    expect(calls, isEmpty);
    settings.setKeepAwake(true);
    await container.pump();
    expect(calls, [true]);
    final fullKitab = container.listen(keepAwakeProvider, (_, _) {});
    fullKitab.close(); // back from the full kitab to the lesson
    await container.pump();
    expect(calls, [true]);
    lesson.close();
    await container.pump();
    expect(calls, [true, false]);
  });

  group('the shelf', () {
    List<int> order(WidgetTester tester) => [
      for (final card in tester.widgetList<KitabCard>(find.byType(KitabCard))) card.book.kitab.number,
    ];
    final study = [for (final k in kutub.values) k.number];
    Future<void> choose(WidgetTester tester, String order) async {
      await tester.tap(find.byIcon(AppIcons.sort));
      await tester.pumpAndSettle();
      await tester.tap(find.text(order));
      await tester.pumpAndSettle();
    }

    String ticked(WidgetTester tester) =>
        tester.widgetList<ChoiceRow>(find.byType(ChoiceRow)).singleWhere((c) => c.selected).label;
    Finder card(int n) => find.byWidgetPredicate((w) => w is KitabCard && w.book.kitab.number == n);

    test('Fath al-Majid first, then in the order of study', () => expect(study, [11, 1, 2, 3, 5, 4, 7, 9, 8, 6, 10]));

    for (final language in ['am', 'ar']) {
      testWidgets('a long press moves a kitab, and the order can be brought back: $language', (tester) async {
        final prefs = _Preferences();
        await show(tester, const HomePage(), prefs: prefs, language: language);
        final to = tester.getCenter(card(1)), from = tester.getCenter(card(3));
        final places = [
          for (final n in [1, 2]) tester.getTopLeft(card(n)),
        ];
        final finger = await tester.startGesture(from);
        await tester.pump(const Duration(milliseconds: 600));
        await finger.moveTo(Offset.lerp(from, to, .6)!);
        await tester.pump();
        await finger.moveTo(to);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        await shot('shelf-moving-$language');
        await tester.pump(const Duration(milliseconds: 400));
        expect(order(tester).take(4), [11, 3, 1, 2]);
        expect(tester.getTopLeft(card(1)), places[1]); // it has made room
        expect(prefs.saved['settings.kitabOrder.v1'], isNull);
        await finger.up();
        await tester.pumpAndSettle();
        expect(tester.getTopLeft(card(3)), places[0]);
        expect(prefs.saved['settings.kitabOrder.v1'], ['11', '3', '1', '2', '5', '4', '7', '9', '8', '6', '10']);
        await shot('shelf-moved-$language');

        await show(tester, const HomePage(), prefs: prefs, language: language); // the next launch
        expect(order(tester).take(4), [11, 3, 1, 2]);
        final t = lookupAppLocalizations(Locale(language));
        expect(find.byIcon(AppIcons.undo), findsNothing);
        // Under the last kitab only how to move one; the orders are behind the sign over the shelf.
        expect(tester.getTopLeft(find.text(t.moveHint)).dy, greaterThan(tester.getBottomLeft(card(10)).dy));
        await tester.tap(find.byIcon(AppIcons.sort));
        await tester.pumpAndSettle();
        await shot('shelf-order-$language');
        expect(
          [for (final c in tester.widgetList<ChoiceRow>(find.byType(ChoiceRow))) c.label],
          [t.orderDefault, t.orderByLevel, t.orderByLessons, t.orderOwn],
        );
        expect(ticked(tester), t.orderOwn);
        await tester.tap(find.text(t.orderDefault));
        await tester.pumpAndSettle();
        await shot('shelf-undo-$language');
        expect(order(tester), study);
        expect(prefs.saved['settings.kitabOrder.v1'], isEmpty);
        expect(find.text(t.moveHint), findsOneWidget);
      });
    }

    testWidgets('by the number of lessons, and as suggested again; the check is at the one in use', (tester) async {
      final prefs = _Preferences();
      await show(tester, const HomePage(), prefs: prefs);
      await tester.tap(find.byIcon(AppIcons.sort));
      await tester.pumpAndSettle();
      expect(ticked(tester), 'Default');
      expect(find.text('My order'), findsNothing);
      await tester.tap(find.text('Default')); // the same: nothing happens
      await tester.pumpAndSettle();
      expect(find.text('Undo'), findsNothing);

      await choose(tester, 'Number of lessons');
      final counts = [for (final n in order(tester)) of(n).length];
      expect(counts, [...counts]..sort());
      expect((order(tester).first, order(tester).last), (1, 11));
      await show(tester, const HomePage(), prefs: prefs); // the next launch
      expect([for (final n in order(tester)) of(n).length], counts);
      await tester.tap(find.byIcon(AppIcons.sort));
      await tester.pumpAndSettle();
      expect(ticked(tester), 'Number of lessons');
      await tester.tap(find.text('Default'));
      await tester.pumpAndSettle();
      expect(order(tester), study);
      expect(prefs.saved['settings.kitabOrder.v1'], isEmpty);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect([for (final n in order(tester)) of(n).length], counts);
    });

    testWidgets('by level: from the kitab for beginners to the hardest', (tester) async {
      final prefs = _Preferences();
      await show(tester, const HomePage(), prefs: prefs);
      await choose(tester, 'Level (beginner to advanced)');
      expect(order(tester), [1, 2, 3, 5, 4, 7, 9, 8, 6, 11, 10]);
      await show(tester, const HomePage(), prefs: prefs); // the next launch
      await tester.tap(find.byIcon(AppIcons.sort));
      await tester.pumpAndSettle();
      expect(ticked(tester), 'Level (beginner to advanced)');
      expect(find.text('My order'), findsNothing);
    });

    testWidgets('held at the edge the page scrolls: the last kitab to the top, the first to the end', (tester) async {
      final prefs = _Preferences();
      await show(tester, const HomePage(), prefs: prefs);
      await tester.scrollUntilVisible(card(10), 300, scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      Future<void> carry(int kitab, Offset edge, Offset Function() end) async {
        final finger = await tester.startGesture(tester.getCenter(card(kitab)));
        await tester.pump(const Duration(milliseconds: 600));
        await finger.moveTo(edge);
        for (var i = 0; i < 400; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        await finger.moveTo(end());
        await tester.pump(const Duration(milliseconds: 300));
        await finger.up();
        await tester.pumpAndSettle();
      }

      await carry(10, const Offset(90, 100), () => const Offset(90, 200));
      expect(order(tester), [10, 11, 1, 2, 3, 5, 4, 7, 9, 8, 6]);
      // The empty place beside the last one counts as the end.
      await carry(10, const Offset(90, 760), () => const Offset(270, 640));
      expect(order(tester), study);
      expect(prefs.saved['settings.kitabOrder.v1'], isEmpty); // back where it was: nothing to remember
      expect(tester.takeException(), isNull);
    });

    final rows = find.byType(KitabRow);
    List<int> lines(WidgetTester tester) => [
      for (final row in tester.widgetList<KitabRow>(rows)) row.book.kitab.number,
    ];
    Finder line(int n) => find.byWidgetPredicate((w) => w is KitabRow && w.book.kitab.number == n);

    testWidgets('one tap shows the kitabs as a list, and the choice is remembered', (tester) async {
      final prefs = _Preferences();
      await show(tester, const HomePage(), prefs: prefs);
      expect(rows, findsNothing);
      await tester.tap(find.byIcon(AppIcons.list));
      await tester.pumpAndSettle();
      expect(find.byType(KitabCard), findsNothing);
      expect(lines(tester), study);
      expect(prefs.saved['settings.kitabList.v1'], isTrue);

      await show(tester, const HomePage(), prefs: prefs); // the next launch
      expect(lines(tester), study);
      await tester.tap(line(4));
      await tester.pumpAndSettle();
      expect(find.byWidgetPredicate((w) => w is KitabPage && w.kitab == 4), findsOneWidget);
      await tester.tap(find.byType(SoftBackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(AppIcons.covers));
      await tester.pumpAndSettle();
      expect(order(tester), study);
      expect(prefs.saved['settings.kitabList.v1'], isFalse);
    });

    testWidgets('a long press moves a kitab in the list too; every change can be undone', (tester) async {
      final prefs = _Preferences({'settings.kitabList.v1': true});
      final undo = find.text('Undo');
      final hint = find.text('Press and hold a kitab to move it');
      await show(tester, const HomePage(), prefs: prefs);
      expect(hint, findsOneWidget);
      final to = tester.getCenter(line(1)), finger = await tester.startGesture(tester.getCenter(line(4)));
      await tester.pump(const Duration(milliseconds: 600));
      await finger.moveTo(tester.getCenter(line(2)));
      await tester.pump(const Duration(milliseconds: 300));
      await shot('list-moving');
      await finger.moveTo(to);
      await tester.pump(const Duration(milliseconds: 300));
      await finger.up();
      await tester.pumpAndSettle();
      final own = [11, 4, 1, 2, 3, 5, 7, 9, 8, 6, 10];
      expect(lines(tester), own);
      expect(hint, findsOneWidget);
      await tester.tap(undo);
      await tester.pumpAndSettle();
      expect(lines(tester), study);
      expect(prefs.saved['settings.kitabOrder.v1'], isEmpty);
      expect(undo, findsNothing);

      final again = await tester.startGesture(tester.getCenter(line(4)));
      await tester.pump(const Duration(milliseconds: 600));
      await again.moveTo(to);
      await tester.pump(const Duration(milliseconds: 300));
      await again.up();
      await tester.pumpAndSettle();
      expect(undo, findsOneWidget);
      // Scrolling does not take it away, five seconds do.
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -60));
      await tester.pumpAndSettle();
      expect(undo, findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      expect(undo, findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(undo, findsNothing);
      expect(lines(tester), own);
      expect(prefs.saved['settings.kitabOrder.v1'], [for (final n in own) '$n']);
      expect(undo, findsNothing);
      await show(tester, const HomePage(), prefs: prefs); // the next launch: still a list, in this order
      expect(lines(tester), own);
      await choose(tester, 'Default');
      expect(lines(tester), study);
      await tester.tap(undo);
      await tester.pumpAndSettle();
      expect(lines(tester), own);
      expect(undo, findsNothing);

      // It does not stay over another page.
      await choose(tester, 'Default');
      await tester.tap(find.byIcon(AppIcons.settings));
      await tester.pumpAndSettle();
      await tester.pump(undoStays);
      await tester.pumpAndSettle();
      expect(undo, findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('held at the edge the list scrolls too', (tester) async {
      await show(
        tester,
        const HomePage(),
        prefs: _Preferences({'settings.kitabList.v1': true}),
        size: const Size(360, 600),
      );
      final view = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
      Future<void> carry(int kitab, double edge) async {
        final finger = await tester.startGesture(tester.getCenter(line(kitab)));
        await tester.pump(const Duration(milliseconds: 600));
        await finger.moveTo(Offset(180, edge));
        for (var i = 0; i < 400; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        await finger.up();
        await tester.pumpAndSettle();
      }

      await carry(study.first, 590);
      expect(view.pixels, view.maxScrollExtent);
      expect(lines(tester), [...study.skip(1), study.first]);
      await carry(study.first, 100);
      expect(view.pixels, 0);
      expect(lines(tester).indexOf(study.first), lessThan(2));
    });

    testWidgets('begun, finished or neither: all of them stay on the shelf, each says how far it is', (tester) async {
      final own = _Preferences({
        'settings.kitabOrder.v1': ['11', '10', '9', '8', '7', '6', '5', '4', '3', '2', '1'],
      });
      for (final list in [false, true]) {
        own.saved['settings.kitabList.v1'] = list;
        await show(
          tester,
          const HomePage(),
          progress: ListeningProgress(
            completed: {for (final l in of(1)) l.id, for (final l in of(3).take(4)) l.id},
            positions: const {8001: Duration(seconds: 20), 3005: Duration(minutes: 5)},
            lastLesson: 3005,
          ),
          prefs: own,
        );
        expect(list ? lines(tester) : order(tester), [11, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1]);
        Finder on(int kitab) => list ? line(kitab) : card(kitab);
        Finder says(int kitab, String text) => find.descendant(of: on(kitab), matching: find.text(text));
        expect(says(1, 'Listened'), findsOneWidget);
        expect(find.descendant(of: on(1), matching: find.byIcon(AppIcons.check)), findsOneWidget);
        expect(says(3, 'Listened to 4 of 21'), findsOneWidget);
        expect(says(8, '45 lessons'), findsOneWidget); // a little of the first lesson
        expect(says(2, '7 lessons'), findsOneWidget);
        // Said in words, and only there: the one line of the page is that of the lesson to go on with.
        for (final kitab in [1, 2, 3, 8]) {
          expect(find.descendant(of: on(kitab), matching: find.byType(ThinProgress)), findsNothing);
        }
      }
    });

    testWidgets('before the first lesson the kitabs alone, afterwards where to go on', (tester) async {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (_) async => '.dart_tool',
      );
      await show(tester, const HomePage());
      final here = find.byType(ContinueCard);
      Finder inCard(String text) => find.descendant(of: here, matching: find.textContaining(text));
      expect(here, findsNothing);
      expect(find.text('Continue learning'), findsNothing);
      expect(find.text('7 lessons'), findsWidgets); // not "0 of 7"
      expect(find.textContaining('Listened'), findsNothing);
      expect(find.byType(ThinProgress), findsNothing);

      await show(tester, const HomePage(), progress: const ListeningProgress(lastLesson: 3001));
      expect(inCard('Next lesson'), findsOneWidget); // opened, and nothing heard yet
      expect(inCard('Lesson 1'), findsOneWidget);
      expect(tester.widget<KitabCover>(find.descendant(of: here, matching: find.byType(KitabCover))).kitab.number, 3);
      // The lesson in the player is on the card; the bar comes once the card is scrolled away.
      await show(tester, const HomePage(), playing: of(4).first);
      expect(tester.widget<KitabCover>(find.descendant(of: here, matching: find.byType(KitabCover))).kitab.number, 4);
      expect(find.byType(MiniPlayer), findsNothing);
      await shot('home-card');
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -80));
      await tester.pumpAndSettle();
      expect(find.byType(MiniPlayer), findsNothing); // a part of the card is still to be seen
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
      await tester.pumpAndSettle();
      expect(find.byType(MiniPlayer), findsOneWidget);
      await shot('home-bar');
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 2000));
      await tester.pumpAndSettle();
      expect(find.byType(MiniPlayer), findsNothing);
    });

    testWidgets('a tap still opens the kitab, and a slide still scrolls', (tester) async {
      await show(tester, const HomePage());
      await tester.drag(card(3), const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(order(tester), study);
      await tester.tap(card(3));
      await tester.pumpAndSettle();
      expect(find.byType(KitabPage), findsOneWidget);
    });
  });

  final half = ListeningProgress(
    completed: {
      for (final l in [...of(1), ...of(2), ...of(3).take(4)]) l.id,
      for (var n = 1; n <= 30; n++) 11000 + n,
    },
    positions: const {11031: _aWhile},
    lastLesson: 11031,
  );

  /// Three kitabs begun, the last one 8.
  final several = half.copyWith(
    positions: const {3005: Duration(minutes: 21), 11031: _aWhile, 8006: Duration(minutes: 17)},
    lastLesson: 8006,
  );

  testWidgets('chapters: a long name begins on the right in every line, one that is heard has its check', (
    tester,
  ) async {
    await show(
      tester,
      const KitabPage(kitab: 11),
      progress: ListeningProgress(completed: {for (var n = 1; n <= 28; n++) 11000 + n}),
    );
    final card = find.byType(ChaptersCard);
    expect(find.descendant(of: card, matching: find.byIcon(AppIcons.check)), findsWidgets);
    expect(find.descendant(of: card, matching: find.textContaining('· Listened')), findsWidgets);

    // The card stands on the left; in it the lines end where the longest of them ends.
    final long = find.descendant(
      of: card,
      matching: find.byWidgetPredicate((w) => w is Text && (w.data ?? '').startsWith('باب من حقق')),
    );
    final text = tester.renderObject<RenderParagraph>(find.descendant(of: long, matching: find.byType(RichText)));
    final lines = text.getBoxesForSelection(
      TextSelection(baseOffset: 0, extentOffset: tester.widget<Text>(long).data!.length),
    );
    final rows = <int, double>{};
    for (final line in lines) {
      rows.update(line.top.round() ~/ 20, (r) => r > line.right ? r : line.right, ifAbsent: () => line.right);
    }
    expect(rows.length, 2);
    for (final right in rows.values) {
      expect(right, closeTo(text.size.width, 1));
    }
    expect(tester.getTopLeft(long).dx, lessThan(60));
  });

  testWidgets('a lesson that goes on into the next chapter shows both names while listening', (tester) async {
    for (final id in [11181, 11031, 11182, 3005]) {
      await show(tester, AudioPage(lessonId: id), size: const Size(320, 568), text: 1.3);
      final topics = of(id ~/ 1000).firstWhere((l) => l.id == id).topics;
      expect(topics.length, id == 11181 || id == 11031 ? 2 : 1);
      for (final topic in topics) {
        expect(find.text(topic), findsOneWidget);
      }
    }
  });

  // On its side: the camera at one end, the status bar on top.
  const onSide = EdgeInsets.fromLTRB(36, 26, 0, 17), onOtherSide = EdgeInsets.fromLTRB(0, 26, 36, 17);
  for (final (name, size, theme, language, text, bars) in [
    ('light-am', const Size(390, 844), AppTheme.light(), 'am', 1.0, EdgeInsets.zero),
    ('sepia-am', const Size(360, 780), AppTheme.sepia(), 'am', 1.0, EdgeInsets.zero),
    ('dark-en', const Size(360, 780), AppTheme.dark(), 'en', 1.0, EdgeInsets.zero),
    ('light-ar', const Size(360, 780), AppTheme.light(arabic: true), 'ar', 1.0, EdgeInsets.zero),
    ('small-big-text', const Size(320, 568), AppTheme.light(), 'am', 1.3, EdgeInsets.zero),
    ('landscape', const Size(780, 360), AppTheme.sepia(), 'en', 1.0, EdgeInsets.zero),
    ('landscape-am', const Size(832, 384), AppTheme.light(), 'am', 1.0, onSide),
    ('landscape-ar', const Size(832, 384), AppTheme.dark(arabic: true), 'ar', 1.0, onOtherSide),
    ('landscape-small', const Size(568, 320), AppTheme.light(), 'am', 1.3, EdgeInsets.zero),
    ('tablet-landscape', const Size(1280, 800), AppTheme.light(), 'am', 1.0, EdgeInsets.zero),
    ('tablet', const Size(800, 1280), AppTheme.light(), 'am', 1.0, EdgeInsets.zero),
  ]) {
    testWidgets('every screen fits: $name', (tester) async {
      Future<void> at(Widget page, {ListeningProgress? progress, _Preferences? prefs, Lesson? playing}) => show(
        tester,
        page,
        progress: progress ?? half,
        prefs: prefs,
        size: size,
        theme: theme,
        language: language,
        text: text,
        bars: bars,
        playing: playing,
        downloads: _Downloads({
          for (final id in [2001, 2005, 3003, 3004, 11029, 11031]) id: const Downloaded(''),
          3005: const Downloading(.4),
          11032: const NotDownloaded(.6),
        }),
      );
      _Preferences set({bool steps = false}) => _Preferences({
        'settings.reminders.v1': ['6:1200:1234567', '11:315:15'],
        'settings.stepByStep.v1': steps,
      });

      await at(const HomePage(), progress: several);
      await shot('home-$name');
      await at(const HomePage(), progress: const ListeningProgress(lastLesson: 2003, positions: {2003: _aWhile}));
      await shot('home-one-$name');
      await at(const HomePage(), progress: const ListeningProgress());
      await shot('home-first-$name');
      await at(const HomePage(), progress: several);
      final shelf = find.byType(Scrollable).first;
      await tester.drag(shelf, const Offset(0, -90)); // the card half way under the header
      await tester.pumpAndSettle();
      await shot('home-scrolled-$name');
      await at(const HomePage(), playing: of(6).first);
      await shot('playing-$name');
      await at(
        const HomePage(),
        prefs: _Preferences({
          'settings.kitabList.v1': true,
          'settings.kitabOrder.v1': ['2', '11', '1', '3', '4', '5', '7', '8', '9', '6', '10'],
        }),
        progress: several,
      );
      await shot('home-list-$name');
      expect(find.byType(KitabRow), findsNWidgets(11));
      await at(const BookmarksPage());
      await shot('no-bookmarks-$name');
      final marked = _Preferences({
        'bookmarks.v1': [
          '{"l":6003,"s":700,"p":44}',
          '{"l":11031,"s":95,"p":120,"n":"العبادة اسم جامع لكل ما يحبه الله ويرضاه من الأقوال والأعمال الظاهرة والباطنة"}',
          '{"l":3004,"s":1210,"p":30,"n":"ይህን ቦታ ከሽፉ ሹቡሀት ላይ ደግመህ አዳምጥ"}',
        ],
      });
      await at(const BookmarksPage(), prefs: marked);
      await shot('bookmarks-$name');
      expect(find.byIcon(AppIcons.pen), findsOneWidget); // for the one without a note
      await tester.tap(find.textContaining('العبادة اسم'));
      await tester.pumpAndSettle();
      await shot('note-$name');
      final page = ValueNotifier(120), target = ValueNotifier<int?>(null);
      await at(
        Scaffold(
          bottomNavigationBar: PageSlider(page: page, target: target, count: 902, onGo: (_) {}),
        ),
      );
      await shot('slider-$name');
      await tester.tap(find.text('120'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '457');
      await tester.pumpAndSettle();
      await shot('page-number-$name');
      await at(const KitabPage(kitab: 3), prefs: set(steps: true));
      await shot('chapters-$name');
      final locked = find.byWidgetPredicate((w) => w is LessonTile && w.lesson.number == 8);
      await tester.ensureVisible(locked);
      await tester.pumpAndSettle();
      await tester.tap(locked);
      await tester.pumpAndSettle();
      await shot('locked-$name');
      await at(const KitabPage(kitab: 8), progress: const ListeningProgress());
      await shot('kitab-new-$name');
      await at(const KitabPage(kitab: 11));
      await shot('kitab-$name');
      await at(const KitabPage(kitab: 9), progress: const ListeningProgress(completed: {9014}, lastLesson: 9015));
      await shot('kitab-short-$name');
      await at(const KitabPage(kitab: 2), playing: of(2).first);
      await shot('kitab-done-$name');
      final here = find.byIcon(Icons.more_vert_rounded);
      // On a low screen the lessons begin under its edge.
      if (here.evaluate().isEmpty) await tester.scrollUntilVisible(here, 60, scrollable: find.byType(Scrollable).first);
      await tester.ensureVisible(here.first);
      await tester.pumpAndSettle();
      await tester.tap(here.first);
      await tester.pumpAndSettle();
      await shot('delete-$name');
      await tester.tap(find.byIcon(Icons.delete_outline_rounded));
      await tester.pumpAndSettle();
      await shot('delete-sure-$name');
      for (final (kitab, n) in [(2, 2), (3, 5), (11, 150)]) {
        await at(_Menu(of(kitab)[n - 1]), playing: of(kitab)[n - 1]);
        await tester.tap(find.byType(TextButton));
        await tester.pumpAndSettle();
        await shot('menu-$kitab-$name');
        final menu = tester.getRect(find.byType(ListView));
        // At the side it is opened from, down to the foot of the screen, with room beside it to close it.
        expect(menu.bottom, size.height);
        expect(menu.height, greaterThan(size.height * .7));
        expect(menu.width, lessThan(size.width * .85));
        language == 'ar' ? expect(menu.right, size.width - bars.right) : expect(menu.left, bars.left);
        final row = tester.getRect(find.ancestor(of: find.byType(PlayButton), matching: find.byType(InkWell)).last);
        expect(row.top, greaterThanOrEqualTo(menu.top));
        expect(row.bottom, lessThanOrEqualTo(menu.bottom));
      }
      await at(const AudioPage(lessonId: 11031));
      await shot('listen-$name');
      expect(
        tester.getTopLeft(find.byType(PlayButton)).dy,
        greaterThan(tester.getBottomLeft(find.byType(SpeedButton)).dy),
      );
      await tester.ensureVisible(find.byIcon(AppIcons.timer));
      await tester.tap(find.byIcon(AppIcons.timer));
      await tester.pumpAndSettle();
      await shot('timer-$name');
      await at(_Menu(of(11)[149]));
      await tester.tap(find.byType(TextButton));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '15');
      await tester.pumpAndSettle();
      await shot('menu-found-$name');
      await at(const AudioPage(lessonId: 3005));
      await at(const KitabPage(kitab: 6), prefs: set());
      await tester.tap(find.byType(ReminderBell));
      await tester.pumpAndSettle();
      await shot('reminder-$name');
      await at(const SettingsPage(), prefs: set(steps: true));
      await shot('settings-$name');
      await tester.tap(find.byIcon(AppIcons.bell));
      await tester.pumpAndSettle();
      await shot('reminders-$name');
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('under the kitab: play has air, both sides are the same, and it fits narrow phones', (tester) async {
    final lesson = of(3)[4];
    for (final (name, width, theme) in [
      ('light', 384.0, AppTheme.light()),
      ('sepia', 384.0, AppTheme.sepia()),
      ('dark', 384.0, AppTheme.dark()),
      ('narrow', 320.0, AppTheme.light()),
    ]) {
      await show(
        tester,
        Scaffold(
          bottomNavigationBar: PlayerPanel(lesson: lesson, onGo: (_) {}, onBookmark: () {}),
        ),
        size: Size(width, 170),
        theme: theme,
        progress: half,
      );
      await shot('controls-$name');
      final play = tester.getCenter(find.byType(PlayButton)).dx;
      double from(IconData icon) => tester.getCenter(find.byIcon(icon)).dx - play;
      expect(play, moreOrLessEquals(width / 2));
      expect(from(AppIcons.forward10), moreOrLessEquals(-from(AppIcons.back10)));
      expect(from(AppIcons.next), moreOrLessEquals(-from(AppIcons.previous)));
      if (width < 384) continue;
      expect(from(AppIcons.forward10), moreOrLessEquals(61, epsilon: 2));
      expect(from(AppIcons.next), moreOrLessEquals(108, epsilon: 2));
      expect(from(AppIcons.bookmark), moreOrLessEquals(156, epsilon: 2));
    }
  });

  testWidgets('the small player: every kitab by name with the number of the lesson, the time below', (tester) async {
    for (final (language, size) in [
      ('am', const Size(384, 100)),
      ('en', const Size(360, 100)),
      ('ar', const Size(384, 100)),
    ]) {
      for (var kitab = 1; kitab <= 11; kitab++) {
        final lesson = of(kitab).last;
        await show(
          tester,
          const Scaffold(bottomNavigationBar: MiniPlayer()),
          size: size,
          language: language,
          theme: AppTheme.light(arabic: language == 'ar'),
          playing: lesson,
        );
        await shot('bar-$language-$kitab');
        final name = KitabName.unbroken(lesson.kitab.nameIn(language));
        expect(find.text('$name\u00A0${lesson.number}'), findsOneWidget);
        expect(find.textContaining(formatDuration(lesson.duration)), findsOneWidget);
      }
    }
  });

  testWidgets('the continue card says how many minutes are left, the small player the time', (tester) async {
    final lesson = all.firstWhere((l) => l.id == 11031);
    final left = minutesLeft(const Duration(minutes: 9), lesson.duration);
    void says(String time) {
      final card = find.byWidgetPredicate((w) => w is ContinueCard && w.lesson == lesson);
      for (final text in [KitabName.unbroken('Fath al-Majid'), 'Lesson 31 · $time']) {
        expect(
          find.descendant(of: card, matching: find.text(text)),
          findsOneWidget,
          reason: text,
        );
      }
    }

    await show(tester, const HomePage(), progress: half);
    says('$left min left');
    await show(tester, const HomePage(), playing: lesson);
    says('$left min left');
    await show(tester, const Scaffold(bottomNavigationBar: MiniPlayer()), playing: lesson);
    expect(find.text(KitabName.unbroken('Fath al-Majid\u00A031')), findsOneWidget);
    expect(find.text(formatProgress(const Duration(minutes: 9), lesson.duration)), findsOneWidget);
    final line = tester.widget<EdgeProgress>(find.byType(EdgeProgress));
    expect(line.value, closeTo(9 * 60 / lesson.duration.inSeconds, .001));
    expect(tester.getSize(find.byType(EdgeProgress)).width, 360); // along the whole bar
    await show(tester, const HomePage(), progress: const ListeningProgress(lastLesson: 11031));
    says('${minutesLeft(Duration.zero, lesson.duration)} min');
  });

  testWidgets('the card opens the lesson the way it was studied last, its play button only plays', (tester) async {
    _Preferences listening() => _Preferences({'settings.mode.v1': 'audio'});
    final card = find.byWidgetPredicate((w) => w is ContinueCard && w.lesson.id == 11031);
    final play = find.descendant(of: card, matching: find.byIcon(AppIcons.play));
    for (final language in ['en', 'ar']) {
      _Player.opened.clear();
      final name = find.descendant(of: card, matching: find.text(KitabName.unbroken(kutub[11]!.nameIn(language))));
      await show(tester, const HomePage(), progress: half, prefs: listening(), language: language);
      await tester.tap(name);
      await tester.pumpAndSettle();
      expect(find.byWidgetPredicate((w) => w is AudioPage && w.lessonId == 11031 && !w.play), findsOneWidget);
      expect(_Player.opened, isEmpty);

      // This lesson was studied with the kitab, whatever was chosen for others since.
      final withKitab = half.copyWith(withKitab: {11031: true});
      await show(tester, const HomePage(), progress: withKitab, prefs: listening(), language: language);
      await tester.tap(name);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byWidgetPredicate((w) => w is LessonPage && w.lessonId == 11031 && !w.play), findsOneWidget);

      await show(tester, const HomePage(), progress: half, prefs: listening(), language: language);
      await tester.tap(play);
      await tester.pumpAndSettle();
      expect(find.byType(HomePage), findsOneWidget);
      expect(find.byType(AudioPage), findsNothing);
      expect(_Player.opened, [11031]);
    }
  });

  testWidgets('a bookmark can carry a note, written at once or later', (tester) async {
    final prefs = _Preferences({'settings.mode.v1': 'audio'});
    await show(tester, const AudioPage(lessonId: 3005), prefs: prefs);
    await tester.tap(find.text('Bookmark'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Write a note'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'التوحيد أولاً ');
    await tester.tapAt(const Offset(180, 20)); // pushed away without "Save": it is kept
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);

    await show(tester, const BookmarksPage(), prefs: prefs); // the next launch
    expect(tester.widget<Text>(find.text('التوحيد أولاً')).textDirection, TextDirection.rtl);
    await tester.tap(find.text('التوحيد أولاً'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Tawhid first');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Tawhid first'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.delete_outline_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Tawhid first'), findsNothing);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Tawhid first'), findsOneWidget);

    // The message goes away with the next touch, once there was time to read it.
    await tester.tap(find.byIcon(Icons.delete_outline_rounded));
    await tester.pumpAndSettle();
    await tester.pump(undoStaysLost);
    expect(find.text('Undo'), findsOneWidget);
    await tester.tapAt(const Offset(180, 400));
    await tester.pumpAndSettle();
    expect(find.text('Undo'), findsNothing);
  });

  testWidgets('the kitab keeps its size behind the keyboard, and the sheet stands on it', (tester) async {
    const kitab = Key('kitab');
    final page = ValueNotifier(20), target = ValueNotifier<int?>(null);
    await show(
      tester,
      KitabScaffold(
        bar: (_, _) => const SizedBox(height: 60),
        kitab: (_, _, _) => const SizedBox.expand(key: kitab),
        controls: (_) => PageSlider(page: page, target: target, count: 41, onGo: (_) {}),
      ),
      bars: const EdgeInsets.only(top: 30, bottom: 20),
    );
    final before = tester.getRect(find.byKey(kitab));
    await tester.tap(find.text('20'));
    await tester.pumpAndSettle();
    tester.view.viewInsets = const FakeViewPadding(bottom: 600); // 300 high
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byKey(kitab)), before);
    expect(tester.getBottomLeft(find.text('Go')).dy, lessThan(480));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the full kitab goes to a page by its printed number', (tester) async {
    final page = ValueNotifier(40), target = ValueNotifier<int?>(null);
    final went = <int>[];
    await show(
      tester,
      Scaffold(
        bottomNavigationBar: PageSlider(page: page, target: target, first: 2, count: 902, offset: -1, onGo: went.add),
      ),
    );
    Future<void> ask(String number) async {
      await tester.enterText(find.byType(TextField), number);
      await tester.tap(find.text('Go'));
      await tester.pumpAndSettle();
    }

    await tester.tap(find.text('39')); // page 40 of the file
    await tester.pumpAndSettle();
    expect(find.text('1 – 901'), findsOneWidget);
    await ask('');
    await ask('0');
    await ask('902');
    expect(find.byType(TextField), findsOneWidget); // there is no such page: it still asks
    expect(went, isEmpty);
    await ask('457');
    expect(find.byType(TextField), findsNothing);
    expect(went, [458]);
    expect(find.text('457'), findsOneWidget);
    await tester.tap(find.text('457'));
    await tester.pumpAndSettle();
    await ask('١٢٣'); // from the Arabic keyboard
    expect(went, [458, 124]);
  });

  for (final language in ['am', 'ar', 'en']) {
    testWidgets('every name is whole on the card, however large the letters: $language', (tester) async {
      for (final text in [1.0, 1.3, 1.6, 2.0]) {
        // Alone, and beside another one, where the card is narrower.
        for (final (kitab, alone) in [
          for (final k in kutub.values) ...[(k, true), (k, false)],
        ]) {
          final last = ListeningProgress(
            positions: {if (!alone) (kitab.number == 1 ? 2003 : 1003): _aWhile},
            lastLesson: kitab.number * 1000 + 1,
          );
          await show(tester, const HomePage(), progress: last, language: language, text: text);
          expect(find.byType(ContinueCard), findsOneWidget);
          expect(find.byType(OtherCard), findsNWidgets(alone ? 0 : 1));
          final name = tester.renderObject<RenderParagraph>(
            find.descendant(
              of: find.descendant(
                of: find.byType(ContinueCard),
                matching: find.text(KitabName.unbroken(kitab.nameIn(language))),
              ),
              matching: find.byType(RichText),
            ),
          );
          final reason = '${kitab.id} $language $text $alone';
          expect(name.didExceedMaxLines, isFalse, reason: reason);
          // No word is broken, and it is never smaller than what stands under it.
          expect(name.getMinIntrinsicWidth(double.infinity), lessThanOrEqualTo(name.size.width + .01), reason: reason);
          expect((name.text.style!.fontSize)!, greaterThan(text > 1.5 ? 10 : 14), reason: reason);
          expect(tester.takeException(), isNull, reason: reason);
        }
      }
    });
  }

  testWidgets('the longest name is whole in the player too', (tester) async {
    for (final language in ['am', 'ar', 'en']) {
      for (final (width, text) in [(384.0, 1.0), (360.0, 1.0), (320.0, 1.0), (384.0, 1.3), (384.0, 2.0)]) {
        for (final (page, playing, inside) in [
          (const KitabPage(kitab: 1), of(5)[19], find.byType(MiniPlayer)),
          (const AudioPage(lessonId: 5020), null, find.byType(AudioPage)),
        ]) {
          final reason = '$language $width $text $page';
          await show(tester, page, playing: playing, language: language, text: text, size: Size(width, 800));
          final name = tester.renderObject<RenderParagraph>(
            find.descendant(
              of: find.descendant(of: inside, matching: find.byType(KitabName)),
              matching: find.byType(RichText),
            ),
          );
          expect(name.didExceedMaxLines, isFalse, reason: reason);
          expect(name.getMinIntrinsicWidth(double.infinity), lessThanOrEqualTo(name.size.width + .01), reason: reason);
          expect(tester.takeException(), isNull, reason: reason);
          if (text != 1.3) await shot('name-${playing == null ? 'listen' : 'small'}-$language-${width.round()}-$text');
        }
      }
    }
  });

  testWidgets('very large letters', (tester) async {
    for (final (text, list) in [(1.6, false), (2.0, false), (2.0, true)]) {
      await show(
        tester,
        const HomePage(),
        progress: several,
        prefs: _Preferences({'settings.kitabList.v1': list}),
        size: const Size(384, 832),
        language: 'am',
        text: text,
      );
      await shot('home-large-$text${list ? '-list' : ''}');
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('the card and the kitab offer the same lesson', (tester) async {
    for (final (progress, kitab, n) in [
      (const ListeningProgress(lastLesson: 11031), 11, 31),
      (const ListeningProgress(completed: {11031}, lastLesson: 11031), 11, 32),
      (const ListeningProgress(completed: {3001, 3002, 3003, 3008}, lastLesson: 3003), 3, 4),
      // Heard out of order: on with this kitab, before any other.
      (const ListeningProgress(completed: {3005, 3006}, lastLesson: 3005), 3, 7),
      (ListeningProgress(completed: {3021}, lastLesson: 3021), 3, 1),
      // The kitab is finished: another one.
      (ListeningProgress(completed: {for (final l in of(1)) l.id}, lastLesson: 1007), 2, 1),
    ]) {
      await show(tester, const HomePage(), progress: progress);
      expect(
        [
          for (final card in tester.widgetList<ContinueCard>(find.byType(ContinueCard))) card.lesson.id,
          for (final card in tester.widgetList<OtherCard>(find.byType(OtherCard))) card.lesson.id,
        ],
        [kitab * 1000 + n],
      );
      await show(tester, KitabPage(kitab: kitab), progress: progress);
      final offered = find.byType(LessonInHandCard, skipOffstage: false);
      expect(tester.widget<LessonInHandCard>(offered).lesson.number, n);
    }
  });

  testWidgets('the card opens the lesson as it was last studied, without a sound; its play button only plays', (
    tester,
  ) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => '.dart_tool',
    );
    for (final (withKitab, page) in [(true, LessonPage), (false, AudioPage)]) {
      _Player.opened.clear();
      _Player.toggled = 0;
      await show(
        tester,
        const KitabPage(kitab: 3),
        progress: ListeningProgress(completed: const {3001}, lastLesson: 3001, withKitab: {3002: withKitab}),
      );
      final card = find.byType(LessonInHandCard);
      await tester.tap(find.descendant(of: card, matching: find.byIcon(AppIcons.play)));
      await tester.pumpAndSettle();
      expect(_Player.opened, [3002]);
      expect(find.byType(KitabPage), findsOneWidget);
      expect(find.byType(MiniPlayer), findsNothing); // it is all in sight already
      _Player.opened.clear();
      await tester.tap(find.descendant(of: card, matching: find.textContaining('esson\u00a02')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(page), findsOneWidget);
      expect([..._Player.opened, _Player.toggled], [0]);
    }
  });

  testWidgets('far down the lessons a small play button stands in for the card', (tester) async {
    final small = find.descendant(of: find.byType(RoundButton), matching: find.byIcon(AppIcons.play));
    final prefs = _Preferences({'settings.mode.v1': 'audio'});
    _Player.opened.clear();
    await show(tester, const KitabPage(kitab: 11), progress: half, prefs: prefs);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(small, findsOneWidget);
    // Beside the search it takes the place of the bell, and gives it back.
    expect(find.byType(ReminderBell), findsNothing);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 5000));
    await tester.pumpAndSettle();
    expect(small, findsNothing);
    expect(find.byType(ReminderBell), findsOneWidget);
    expect(find.text('Continue lesson\u00a031').hitTestable(), findsOneWidget);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.tap(small);
    await tester.pumpAndSettle();
    expect(_Player.opened, [11031]);
    expect(find.byType(KitabPage), findsOneWidget); // it plays in the bar

    await show(tester, const KitabPage(kitab: 11), progress: half, playing: of(11)[30]);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.byType(MiniPlayer), findsOneWidget);
    expect(small, findsNothing); // the mini player has one
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 9000));
    await tester.pumpAndSettle();
    expect(find.byType(MiniPlayer), findsNothing); // the card plays it
    await shot('kitab-playing');
    // The lesson of another kitab has no card here: its bar stays.
    await show(tester, const KitabPage(kitab: 11), progress: half, playing: of(3)[4]);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 9000));
    await tester.pumpAndSettle();
    expect(find.byType(MiniPlayer), findsOneWidget);
  });

  testWidgets('the kitabs are called by their name in the language of the app', (tester) async {
    for (final k in kutub.values) {
      expect(k.names.keys, ['am', if (k.id == 'wasitiyya') 'ar', 'en'], reason: k.id);
    }
    // The files on the phones are named after the title: that one never changes.
    expect(kutub[5]!.title, 'العقيدة الواسطية');
    for (final (kitab, language, name) in [
      (3, 'am', 'ከሽፉ ሹቡሀት'),
      (3, 'en', 'Kashf ash-Shubuhat'),
      (3, 'ar', 'كشف الشبهات'),
      (5, 'am', 'ሙዘኪራህ ዐለል ዐቂደቲል ዋሲጢያህ'),
      (5, 'en', 'Mudhakkirah ala al-Aqidah al-Wasitiyyah'),
      (5, 'ar', 'مذكرة على العقيدة الواسطية'),
    ]) {
      await show(tester, const HomePage(), language: language);
      expect(find.text(KitabName.unbroken(name)), findsOneWidget, reason: language);
      await show(tester, KitabPage(kitab: kitab), language: language);
      expect(find.text(KitabName.unbroken(name)), findsWidgets, reason: language);
      expect(find.bySemanticsLabel(name), findsWidgets, reason: language); // read out without the joiner in it
    }
  });

  testWidgets('the phone\'s own way back moves the page as the app\'s button does', (tester) async {
    Future<void> message(String method, [Object? arguments]) =>
        tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          'flutter/backgesture',
          const StandardMethodCodec().encodeMethodCall(MethodCall(method, arguments)),
          (_) {},
        );
    Future<List<double>> leaving(Future<void> Function() back) async {
      await show(tester, const HomePage());
      await tester.tap(find.byType(KitabCard).first);
      await tester.pumpAndSettle();
      await back();
      await tester.pump();
      final places = <double>[];
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 50));
        places.add(tester.getTopLeft(find.byType(KitabPage)).dx);
      }
      await tester.pumpAndSettle();
      expect(find.byType(KitabPage), findsNothing);
      return places;
    }

    final button = await leaving(() => tester.tap(find.byType(SoftBackButton)));
    expect(button.last, greaterThan(200));
    final event = {
      'touchOffset': [2.0, 300.0],
      'progress': 0.0,
      'swipeEdge': 0,
    };
    expect(
      await leaving(() async {
        await message('startBackGesture', event);
        await message('updateBackGestureProgress', {...event, 'progress': 0.3});
        await message('commitBackGesture');
      }),
      button,
    );
    expect(await leaving(() => tester.binding.handlePopRoute()), button);
  });

  for (final (name, list) in [('covers', false), ('list', true)]) {
    testWidgets('no cover flies between the pages, however far down they are: $name', (tester) async {
      final prefs = _Preferences({'settings.kitabList.v1': list});
      await show(tester, const HomePage(), progress: half, prefs: prefs);
      final home = find.byType(KitabCover, skipOffstage: false),
          last = find.byWidgetPredicate(
            (w) => (w is KitabCard && w.book.kitab.number == 10) || (w is KitabRow && w.book.kitab.number == 10),
          );
      Finder inside(Finder page) => find.descendant(of: page, matching: home);
      final page = find.byType(KitabPage), cover = inside(page), left = inside(last);
      await tester.scrollUntilVisible(last, 200, scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      final place = tester.getTopLeft(left).dy;

      // In: both stay at their own height, each on its page.
      await tester.tap(last);
      await tester.pump();
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 60));
        expect(cover, findsOneWidget);
        expect(left, findsOneWidget);
        expect(tester.getTopLeft(left).dy, place);
      }
      await tester.pumpAndSettle();

      // Back, from the end of the lessons.
      final lessons = find.descendant(of: page, matching: find.byType(Scrollable)).first;
      tester.state<ScrollableState>(lessons).position.jumpTo(100000);
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pump();
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 60));
        expect(left, findsOneWidget);
        expect(tester.getTopLeft(left).dy, place);
      }
      await tester.pumpAndSettle();
      expect(page, findsNothing);
    });
  }

  testWidgets('sliding the lessons towards where they came from closes them, the other way in Arabic', (tester) async {
    for (final (language, way) in [('en', 1.0), ('am', 1.0), ('ar', -1.0)]) {
      await show(tester, const HomePage(), language: language);
      await tester.tap(find.byType(KitabCard).first);
      await tester.pumpAndSettle();
      final page = find.byType(KitabPage);

      // It follows the finger, and comes back when let go early.
      var finger = await tester.startGesture(const Offset(180, 600));
      await finger.moveBy(Offset(way * 30, 0));
      await finger.moveBy(Offset(way * 90, 0));
      await tester.pump();
      expect(tester.getTopLeft(page).dx, closeTo(way * 100, 25), reason: language);
      await finger.moveBy(Offset(way * -80, 0));
      await tester.pump(const Duration(milliseconds: 300));
      await finger.up();
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(page).dx, 0, reason: language);

      // The other way, or up and down, nothing.
      await tester.dragFrom(const Offset(180, 600), Offset(way * -150, 0));
      await tester.pumpAndSettle();
      await tester.dragFrom(const Offset(180, 600), const Offset(8, -150));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(page).dx, 0, reason: language);

      // Far enough: it goes on from there, never back first.
      finger = await tester.startGesture(Offset(180 - way * 90, 600));
      await finger.moveBy(Offset(way * 30, 0));
      await finger.moveBy(Offset(way * 160, 0));
      await tester.pump(const Duration(milliseconds: 300));
      var before = tester.getTopLeft(page).dx * way;
      expect(before, greaterThan(140), reason: language);
      await finger.up();
      await tester.pump();
      while (page.evaluate().isNotEmpty) {
        final now = tester.getTopLeft(page).dx * way;
        expect(now, greaterThanOrEqualTo(before), reason: language);
        before = now;
        await tester.pump(const Duration(milliseconds: 30));
      }
      await tester.pumpAndSettle();
      expect(Navigator.of(tester.element(find.byType(HomePage))).userGestureInProgress, isFalse);

      // The page under it answers at once.
      await tester.tap(find.byType(KitabCard).first);
      await tester.pumpAndSettle();
      expect(page, findsOneWidget, reason: language);
    }
  });

  testWidgets('a slide on the small player puts only that away', (tester) async {
    await show(tester, const HomePage(), playing: of(6).first);
    await tester.tap(find.byType(KitabCard).first);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(MiniPlayer), const Offset(120, 0));
    await tester.pump();
    expect(tester.getTopLeft(find.byType(KitabPage)).dx, 0);
    await tester.pumpAndSettle();
  });

  testWidgets('more covers stand beside each other on a wider screen', (tester) async {
    for (final (width, columns) in [(320, 2), (360, 2), (430, 2), (600, 3), (800, 4), (1000, 5), (1280, 6)]) {
      await show(tester, const HomePage(), size: Size(width.toDouble(), 1000));
      final first = tester.getTopLeft(find.byType(KitabCard).first).dy;
      final row = [
        for (final e in find.byType(KitabCard).evaluate())
          if (tester.getTopLeft(find.byWidget(e.widget)).dy == first) tester.getSize(find.byWidget(e.widget)).width,
      ];
      expect(row, hasLength(math.min(columns, kutub.length)), reason: '$width');
      expect(row.first, inInclusiveRange(130, 240), reason: '$width');
    }
  });

  testWidgets('on its side: lessons beside the summary, and Save in sight', (tester) async {
    const phone = Size(832, 384);
    await show(tester, const KitabPage(kitab: 3), progress: half, size: phone, bars: onSide);
    final study = find.byWidgetPredicate((w) => w is LessonTile && w.lesson.number == 5);
    expect(tester.getRect(study).left, greaterThan(tester.getRect(find.byType(KitabSummary)).right));
    expect(tester.getRect(study).bottom, lessThan(384));
    await tester.tap(find.byType(ReminderBell));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('Save')).bottom, lessThan(384 - 17));

    // Turned upright and back: the same chapter is open and the lesson to study still in view.
    Navigator.of(tester.element(find.text('Save'))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('المقدمة'));
    await tester.pumpAndSettle();
    for (final size in const [Size(384, 832), phone]) {
      tester.view.physicalSize = size * 2;
      await tester.pumpAndSettle();
      expect(find.text('Lesson 2'), findsWidgets);
      expect(tester.getRect(study).bottom, lessThan(size.height));
    }

    // The same room on both sides, whichever has the camera.
    for (final bars in [onSide, onOtherSide]) {
      await show(tester, const HomePage(), size: phone, bars: bars);
      final cards = find.byType(KitabCard);
      expect(tester.getRect(cards.first).left, 48);
      expect(tester.getRect(cards.at(4)).right, 832 - 48);
    }
  });

  testWidgets('chapters: the one being studied is open, others open and close', (tester) async {
    await show(tester, const KitabPage(kitab: 3), progress: half, size: const Size(360, 2400));
    List<int> shown() => [for (final w in tester.widgetList<LessonTile>(find.byType(LessonTile))) w.lesson.number];
    expect(find.byType(ChaptersCard), findsOneWidget);
    expect(shown(), [3, 4, 5, 6, 7, 8]);
    expect(find.text('Lessons 1–2 · Listened'), findsOneWidget);
    expect(find.text('Continue lesson\u00a05'), findsOneWidget);
    await tester.tap(find.text('المقدمة'));
    await tester.pumpAndSettle();
    expect(shown(), [1, 2, 3, 4, 5, 6, 7, 8]);
    await tester.tap(find.text('Lessons 3–8'));
    await tester.pumpAndSettle();
    expect(shown(), [1, 2]);
  });

  testWidgets('every row brings its own lesson, also a locked one; what is here says so before it is deleted', (
    tester,
  ) async {
    final downloads = _Downloads({3001: const Downloaded(''), 3002: const Downloading(.4)});
    await show(
      tester,
      const KitabPage(kitab: 3),
      prefs: _Preferences({'settings.stepByStep.v1': true}),
      size: const Size(360, 2400),
      downloads: downloads,
    );
    await tester.tap(find.text('Lessons 3–8'));
    await tester.pumpAndSettle();
    Finder inRow(int n, Finder what) => find.descendant(
      of: find.byWidgetPredicate((w) => w is LessonTile && w.lesson.number == n).first,
      matching: what,
    );

    expect(inRow(6, find.byIcon(AppIcons.lock)), findsOneWidget);
    await tester.tap(inRow(6, find.byType(DownloadButton)));
    await tester.pumpAndSettle();
    expect(downloads.asked, [3006]);
    expect(find.byType(LessonTile), findsWidgets); // the lesson itself did not open
    expect(find.byType(BottomSheet), findsNothing);

    expect(find.byIcon(AppIcons.check), findsNothing);
    expect(inRow(2, find.byIcon(AppIcons.close)), findsOneWidget);
    expect(inRow(1, find.byIcon(Icons.more_vert_rounded)), findsOneWidget);
    expect(find.byIcon(Icons.more_vert_rounded), findsOneWidget); // only on what is here
    expect(inRow(1, find.byIcon(AppIcons.download)), findsNothing);
    Future<void> open() async {
      await tester.tap(inRow(1, find.byType(DownloadButton)));
      await tester.pumpAndSettle();
      expect(find.textContaining(RegExp(r'^Downloaded · [\d.]+ MB$')), findsOneWidget);
    }

    Future<void> ask(String answer) async {
      await open();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Delete the downloaded audio'), findsOneWidget);
      expect(downloads.deleted, isEmpty);
      await tester.tap(find.text(answer));
      await tester.pumpAndSettle();
    }

    await open();
    await tester.tapAt(const Offset(20, 2300)); // beside the menu
    await tester.pumpAndSettle();
    expect(find.text('Delete'), findsNothing);
    await ask('Cancel');
    expect(downloads.deleted, isEmpty);
    await ask('Delete');
    expect(downloads.deleted, [3001]);
    expect(downloads.asked, [3006]);

    await show(tester, const AudioPage(lessonId: 3001), downloads: _Downloads({3001: const Downloaded('')}));
    expect(find.text('Downloaded'), findsOneWidget);
    expect(find.byIcon(AppIcons.check), findsNothing);
  });

  testWidgets('a chapter opened low on the screen moves up, so its lessons are seen at once', (tester) async {
    await show(tester, const KitabPage(kitab: 11), size: const Size(360, 600));
    final list = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
    final screen = tester.getRect(find.byType(CustomScrollView));
    Finder name(int i) => find.text(topicsOf(11)[i].name);
    Finder lesson(int n) => find.byWidgetPredicate((w) => w is LessonTile && w.lesson.number == n);
    Future<void> open(int i, double at) async {
      list.jumpTo((list.pixels + tester.getRect(name(i)).top - at).clamp(0, double.infinity));
      await tester.pumpAndSettle();
      await tester.tap(name(i));
      await tester.pumpAndSettle();
    }

    // Three lessons at the foot of the screen: all of them are seen.
    await open(4, screen.bottom - 60);
    final fear = topicsOf(11)[4].lessons;
    expect(tester.getRect(lesson(fear.last.number).first).bottom, lessThanOrEqualTo(screen.bottom));
    // Eleven are more than fit: the name goes up to the top, and stays in sight.
    await open(2, screen.bottom - 60);
    expect(topicsOf(11)[2].lessons, hasLength(11));
    final bar = tester.getRect(find.byType(CustomScrollView)).top;
    expect(tester.getRect(name(2)).top, inInclusiveRange(bar, bar + 40));
    // High enough already: nothing moves. Closed again: neither.
    await open(6, bar + 50);
    final before = list.pixels;
    await tester.tap(name(6));
    await tester.pumpAndSettle();
    expect(list.pixels, before);
    await tester.tap(name(6));
    await tester.pumpAndSettle();
    // The very last chapter too.
    list.jumpTo(list.maxScrollExtent);
    await tester.pumpAndSettle();
    await tester.tap(name(67));
    await tester.pumpAndSettle();
    expect(tester.getRect(lesson(198).first).bottom, lessThanOrEqualTo(screen.bottom));
  });

  testWidgets('the menu of lessons: chapters, the open lesson with its play sign, a handle for many', (tester) async {
    final went = <int>[];
    Future<void> open(int kitab, int n) async {
      await show(tester, _Menu(of(kitab)[n - 1], onGo: (l, _) => went.add(l.id)), progress: half);
      await tester.tap(find.byType(TextButton));
      await tester.pumpAndSettle();
    }

    // A chapter stands over the lesson it begins in, once; other kitabs have none.
    await open(3, 1);
    final chapters = find.descendant(of: find.byType(ListView), matching: find.byType(ArabicText));
    expect(tester.widget<ArabicText>(chapters.first).text, of(3).first.topics.first);
    expect(tester.getTopLeft(chapters.first).dy, lessThan(tester.getTopLeft(find.text('Lesson 1')).dy));
    final heads = {for (final l in of(3)) ...l.topics}.length;
    expect(heads, 5);
    final seen = <String>{};
    for (var i = 0; i < 12; i++) {
      seen.addAll([for (final w in tester.widgetList<ArabicText>(chapters)) w.text]);
      await tester.drag(find.byType(ListView), const Offset(0, -150));
      await tester.pumpAndSettle();
    }
    expect(seen, hasLength(heads));

    // It opens with the name of the chapter it is in, unless that began too long ago.
    await open(3, 5);
    expect(tester.widget<ArabicText>(chapters.first).text, of(3)[4].topics.first);
    // The next chapter is nearer to its own lessons than to the ones before it.
    final next = tester.getRect(chapters.at(1));
    final before = tester.getRect(find.text('Lesson 8')).bottom, after = tester.getRect(find.text('Lesson 9')).top;
    expect(next.top - before, greaterThan(after - next.bottom + 12));
    expect(tester.getTopLeft(chapters.first).dy, lessThan(tester.getTopLeft(find.text('Lesson 5')).dy));
    await open(6, 30);
    expect(find.text('Lesson 30'), findsOneWidget);

    // 198 lessons: it opens at the one in hand, and the handle at the side leads to the end at once.
    await open(11, 150);
    expect(find.text('Lesson 149'), findsOneWidget);
    expect(find.text('Lesson 150'), findsOneWidget);
    _Player.opened.clear();
    await tester.tap(find.byType(PlayButton));
    await tester.pumpAndSettle();
    expect(_Player.opened, [11150]); // it plays, and the menu is still there
    final menu = tester.getRect(find.byType(ListView));
    final at = tester.widget<ListView>(find.byType(ListView)).controller!.position;
    // The middle of the handle, which is 56 high and keeps 16 from the ends.
    final handle = 16 + 28 + (menu.height - 32 - 56) * at.pixels / at.maxScrollExtent;
    await tester.dragFrom(Offset(menu.right - 4, menu.top + handle), Offset(0, menu.height));
    await tester.pumpAndSettle();
    expect(find.text('Lesson 198'), findsOneWidget);
    await tester.tap(find.text('Lesson 198'));
    await tester.pumpAndSettle();
    expect(find.byType(ListView), findsNothing);
    expect(went, [11198]);
    // Slid back to its side, or tapped beside: closed, and nothing chosen.
    await open(11, 150);
    await tester.fling(find.text('Lesson 150'), const Offset(-200, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.byType(ListView), findsNothing);
    await tester.tap(find.byType(TextButton));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(350, 600));
    await tester.pumpAndSettle();
    expect(find.byType(ListView), findsNothing);
    expect(went, [11198]);
    // The last one opens at the end of the list, not past it.
    await open(11, 198);
    expect(find.text('Lesson 198'), findsOneWidget);
    expect(find.text('Lesson 193'), findsOneWidget);
    await open(10, 60);
    expect(chapters, findsNothing);
    expect(find.text('Lesson 58'), findsOneWidget);
  });

  testWidgets('the menu finds a lesson, a page and a topic; a short kitab has nothing to search', (tester) async {
    final went = <(int, int?)>[];
    Future<void> open(int kitab, int n) async {
      await show(tester, _Menu(of(kitab)[n - 1], onGo: (l, page) => went.add((l.id, page))));
      await tester.tap(find.byType(TextButton));
      await tester.pumpAndSettle();
    }

    final box = find.byType(TextField);
    Future<void> type(String words) async {
      await tester.enterText(box, words);
      await tester.pumpAndSettle();
    }

    await open(11, 150);
    // The number itself first, then the page, then what begins with it.
    await type('19');
    expect(find.text('Lesson 19'), findsOneWidget);
    expect(find.text('Lesson 190'), findsOneWidget);
    expect(find.text('Lesson 150'), findsNothing);
    await tester.tap(find.text('Page 19').first);
    await tester.pumpAndSettle();
    expect(went.single.$2, 19);
    expect(of(11).firstWhere((l) => l.id == went.single.$1).startPage, lessThanOrEqualTo(19));
    went.clear();
    // The digits of an Arabic keyboard, and its key that searches.
    await open(11, 150);
    await type('١٩٨');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(went, [(11198, null)]);
    // Words, without the marks and the hamza of the printed name.
    await open(11, 150);
    final topic = topicsOf(11)[4];
    await type(topic.name.replaceAll(RegExp('[أإآ]'), 'ا').replaceAll(RegExp(r'[\u064b-\u065f]'), ''));
    expect(find.text('Lesson ${topic.lessons.first.number}'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await type('xyz');
    expect(find.text('Nothing found.'), findsOneWidget);
    await type('');
    expect(find.text('Lesson 150'), findsOneWidget);
    // The page of a kitab whose print counts otherwise than the file.
    went.clear();
    await open(3, 1);
    final printed = of(3)[9].printedStartPage;
    await type('$printed');
    await tester.tap(find.text('Page $printed').first);
    await tester.pumpAndSettle();
    expect(went.single.$2, of(3)[9].startPage);
    // What is written under the lessons is found too.
    await open(9, 1);
    await type(of(9)[30].about.first);
    expect(find.text('Lesson 31'), findsWidgets);

    await open(2, 1);
    expect(box, findsNothing);
    await open(10, 60);
    expect(find.text('Topic, lesson or page'), findsOneWidget);
    await open(8, 1);
    expect(find.text('Lesson or page'), findsOneWidget); // nothing in this one has a name
  });

  testWidgets('play stands on every row and leaves the rest of it to open the lesson', (tester) async {
    _Player.opened.clear();
    Finder inRow(int n, IconData icon) => find.descendant(
      of: find.byWidgetPredicate((w) => w is LessonTile && w.lesson.number == n).first,
      matching: find.byIcon(icon),
    );
    final listen = _Preferences({'settings.mode.v1': 'audio'});
    const heard = ListeningProgress(completed: {8001});
    await show(tester, const KitabPage(kitab: 8), prefs: listen, progress: heard, size: const Size(360, 1600));
    expect(inRow(1, AppIcons.check), findsOneWidget);
    expect(inRow(1, AppIcons.play), findsNothing);
    expect(inRow(5, AppIcons.play), findsOneWidget);
    await tester.tap(find.text('Lesson 5'));
    await tester.pumpAndSettle();
    expect(find.byType(AudioPage), findsOneWidget);
    expect(_Player.opened, isEmpty); // it only opens
    await show(tester, const KitabPage(kitab: 8), prefs: listen, progress: heard, size: const Size(360, 1600));
    await tester.tap(inRow(5, AppIcons.play));
    await tester.pumpAndSettle();
    expect(find.byType(AudioPage), findsOneWidget);
    expect(_Player.opened, [8005]);
  });

  testWidgets('the download button says how much is still to come', (tester) async {
    final lessons = of(2);
    String mb(Iterable<Lesson> some) => '${(some.fold(0, (sum, l) => sum + l.sizeBytes) / (1 << 20)).round()} MB';
    await show(tester, const KitabPage(kitab: 2));
    expect(find.text('Download · ${mb(lessons)}'), findsOneWidget);
    await show(
      tester,
      const KitabPage(kitab: 2),
      downloads: _Downloads({2001: const Downloaded(''), 2005: const Downloaded('')}),
    );
    expect(find.text('Download · ${mb(lessons.where((l) => l.id != 2001 && l.id != 2005))}'), findsOneWidget);
    await show(
      tester,
      const KitabPage(kitab: 2),
      downloads: _Downloads({for (final l in lessons) l.id: const Downloaded('')}),
    );
    expect(find.text('Downloaded'), findsOneWidget);
    expect(find.byIcon(AppIcons.download), findsNothing);
  });

  testWidgets('a finished kitab says so; the lesson in the player has its play sign in the list', (tester) async {
    await show(tester, const KitabPage(kitab: 2), progress: half, playing: of(2).first, size: const Size(360, 1200));
    expect(find.descendant(of: find.byType(HeardWords), matching: find.text('Listened')), findsOneWidget);
    expect(find.descendant(of: find.byType(HeardWords), matching: find.byIcon(AppIcons.check)), findsOneWidget);
    final row = find.byWidgetPredicate((w) => w is LessonTile && w.lesson.number == 1);
    final sign = find.descendant(of: row, matching: find.byIcon(AppIcons.play));
    _Player.toggled = 0;
    await tester.tap(sign);
    await tester.pumpAndSettle();
    expect(_Player.toggled, 1);
    expect(find.byType(KitabPage), findsOneWidget); // the lesson did not open
    // Put away: a tick like the others.
    ProviderScope.containerOf(tester.element(row)).read(playerProvider.notifier).close();
    await tester.pumpAndSettle();
    expect(find.byType(LessonTile), findsNWidgets(of(2).length));
    expect(sign, findsNothing);
    expect(find.descendant(of: row, matching: find.byIcon(AppIcons.check)), findsOneWidget);

    // The card is there with a lesson in the player and without one.
    await show(tester, const KitabPage(kitab: 6), playing: of(6).first);
    expect(find.byType(LessonInHandCard), findsOneWidget);
    ProviderScope.containerOf(tester.element(find.byType(KitabPage))).read(playerProvider.notifier).close();
    await tester.pumpAndSettle();
    expect(find.text('Start lesson\u00a01'), findsOneWidget);
  });

  final searchButton = find.byTooltip('Search');

  testWidgets('only the three long kitabs have a search, beside the bell; its field comes when it is asked for', (
    tester,
  ) async {
    for (final kitab in kutub.keys) {
      await show(tester, KitabPage(kitab: kitab));
      final long = const [9, 10, 11].contains(kitab);
      expect(searchButton, long ? findsOneWidget : findsNothing, reason: '$kitab');
      expect(find.byType(SearchField), findsNothing, reason: '$kitab');
      if (!long) continue;
      expect(tester.getRect(searchButton).right, lessThan(tester.getRect(find.byType(ReminderBell)).left));
      final name = tester.getRect(find.byType(KitabName).first);
      await tester.tap(searchButton);
      await tester.pumpAndSettle();
      expect(find.text('Topic, lesson or page'), findsOneWidget, reason: '$kitab');
      expect(tester.testTextInput.isVisible, isTrue); // the keyboard at once
      expect(searchButton, findsNothing);
      expect(find.byType(ReminderBell), findsOneWidget);
      expect(tester.getRect(find.byType(KitabName).first), name); // nothing in the header jumps
    }
  });

  testWidgets('the search is left by its cross and by the way back, and the lessons are where they were', (
    tester,
  ) async {
    double at() => tester.widget<CustomScrollView>(find.byType(CustomScrollView)).controller!.offset;
    await show(tester, const KitabPage(kitab: 10), progress: const ListeningProgress(lastLesson: 10060));
    final before = at();
    expect(before, greaterThan(1000));
    for (final leave in [find.byTooltip('Close'), find.byType(SoftBackButton)]) {
      await tester.tap(searchButton);
      await tester.pumpAndSettle();
      expect(at(), 0);
      await tester.enterText(find.byType(TextField), '7');
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Delete')); // empties it, for something else
      await tester.pumpAndSettle();
      expect(find.byType(SearchField), findsOneWidget);
      await tester.tap(leave);
      await tester.pumpAndSettle();
      expect(find.byType(SearchField), findsNothing);
      expect(find.byType(KitabPage), findsOneWidget);
      expect(at(), before);
      expect(tester.testTextInput.isVisible, isFalse);
    }
    // Where the chapters were folded anew meanwhile, it is as when the page was opened.
    await show(tester, const KitabPage(kitab: 11), progress: const ListeningProgress(lastLesson: 11100));
    final opened = at();
    await tester.tap(searchButton);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '7');
    await tester.pumpAndSettle();
    await tester.tap(find.byType(SoftBackButton));
    await tester.pumpAndSettle();
    expect(at(), opened);
    expect(find.byWidgetPredicate((w) => w is LessonTile && w.lesson.number == 100), findsWidgets);
  });

  testWidgets('search over the lessons: a number, a word, nothing; back leaves it first', (tester) async {
    List<int> shown() => [for (final w in tester.widgetList<LessonTile>(find.byType(LessonTile))) w.lesson.number];
    Future<void> type(String text) async {
      if (searchButton.evaluate().isNotEmpty) {
        await tester.tap(searchButton);
        await tester.pumpAndSettle();
      }
      await tester.enterText(find.byType(TextField), text);
      await tester.pumpAndSettle();
    }

    final prefs = _Preferences({'settings.mode.v1': 'audio'});
    await show(tester, const KitabPage(kitab: 11), progress: half, prefs: prefs, size: const Size(360, 1600));
    await type('45');
    expect(shown(), [45]);
    expect(find.text('Page 45'), findsOneWidget);
    expect(find.byType(LessonInHandCard), findsNothing); // room for what is found
    await type('١٩'); // Arabic digits
    expect(shown().take(5), [19, 190, 191, 192, 193]);
    // One chapter: its lessons at once. Several: their names, to be opened.
    await type('الخوف من الشرك');
    expect(shown(), [29, 30, 31]);
    await type('السحر');
    expect(shown(), isEmpty);
    expect(tester.widget<ChaptersCard>(find.byType(ChaptersCard)).chapters, hasLength(2));
    await tester.tap(find.text('باب ما جاء في السحر'));
    await tester.pumpAndSettle();
    expect(shown(), [101, 102, 103]);
    await type('ተውሒድ');
    expect(find.text('Nothing found.'), findsOneWidget);
    expect(find.textContaining('in Arabic'), findsOneWidget);

    // Back: out of the search, then out of the page.
    await tester.tap(find.byType(SoftBackButton));
    await tester.pumpAndSettle();
    expect(find.byType(KitabPage), findsOneWidget);
    expect(find.text('Nothing found.'), findsNothing);
    expect(find.byType(LessonInHandCard), findsOneWidget);

    // A lesson opens as from the list, a page in the kitab with its lesson.
    await type('45');
    await tester.tap(find.text('Lesson 45'));
    await tester.pumpAndSettle();
    expect(tester.widget<AudioPage>(find.byType(AudioPage)).lessonId, 11045);
    Navigator.of(tester.element(find.byType(AudioPage))).pop();
    await tester.pumpAndSettle();
    expect(shown(), [45]); // still there
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => '.dart_tool',
    );
    await tester.tap(find.text('Page 45'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    final page = tester.widget<LessonPage>(find.byType(LessonPage));
    expect((page.lessonId, page.page), (11008, 45));

    // Kitabs whose lessons have topics of their own.
    await show(tester, const KitabPage(kitab: 9), prefs: prefs, size: const Size(360, 1600));
    await type('الأولياء');
    expect(shown(), [3, 4, 5, 6, 22]);
    await show(tester, const KitabPage(kitab: 10), prefs: prefs);
    await type('الشفاعة');
    expect(shown(), [42, 44]);
  });

  testWidgets('the search field stays in sight, beside the summary too', (tester) async {
    for (final (size, bars) in [(const Size(360, 780), EdgeInsets.zero), (const Size(832, 384), onSide)]) {
      await show(tester, const KitabPage(kitab: 10), size: size, bars: bars);
      final field = find.byType(SearchField);
      await tester.tap(searchButton);
      await tester.pumpAndSettle();
      expect(field.hitTestable(), findsOneWidget);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -3000));
      await tester.pumpAndSettle();
      expect(field.hitTestable(), findsOneWidget);
      // Over the lessons, not over the summary beside them.
      expect(tester.getRect(field).bottom, lessThan(tester.getRect(find.byType(CustomScrollView)).top));
      expect(tester.getRect(field).left, greaterThan(tester.getRect(find.byType(CustomScrollView)).left));
    }
  });

  testWidgets('no topic of a lesson is cut', (tester) async {
    for (final kitab in [1, 2, 4, 7, 9, 10]) {
      await show(tester, KitabPage(kitab: kitab), size: const Size(320, 14000));
      for (final tile in find.byType(LessonTile).evaluate()) {
        for (final text
            in find.descendant(of: find.byWidget(tile.widget), matching: find.byType(RichText)).evaluate()) {
          expect((text.renderObject! as RenderParagraph).didExceedMaxLines, isFalse, reason: '$kitab');
        }
      }
    }
  });

  testWidgets('every kitab opens at the lesson to study', (tester) async {
    for (final (kitab, n) in [
      (3, 2), (3, 15), (5, 20), (6, 33), //
      (9, 3), (9, 20), (9, 45), (9, 69), (9, 70), (7, 7), (10, 119), (11, 100), (11, 198),
    ]) {
      await show(
        tester,
        KitabPage(kitab: kitab),
        progress: ListeningProgress(lastLesson: kitab * 1000 + n),
      );
      final tile = find.byWidgetPredicate((w) => w is LessonTile && w.lesson.number == n);
      expect(tile, findsWidgets, reason: '$kitab $n');
      expect(tester.getRect(tile.first).top, inInclusiveRange(58, 728), reason: '$kitab $n');
    }
  });

  testWidgets('a kitab heard to its end begins again, or goes on where it is heard again', (tester) async {
    await show(tester, const KitabPage(kitab: 1), progress: half);
    expect(find.textContaining('Continue'), findsNothing);
    expect(find.text('Start lesson\u00a01'), findsOneWidget);
    final all = {for (final l in of(1)) l.id};
    await show(
      tester,
      const KitabPage(kitab: 1),
      progress: ListeningProgress(completed: all, positions: const {1003: _aWhile}, lastLesson: 11031),
    );
    expect(find.text('Continue lesson\u00a03'), findsOneWidget);
    await show(tester, const KitabPage(kitab: 1), progress: half);
    expect(find.text('Full kitab'), findsOneWidget);
  });

  testWidgets('the bell sets the reminder of its own kitab, says when it shares its time, and turns it off', (
    tester,
  ) async {
    final prefs = _Preferences({
      'settings.reminders.v1': ['11:1200:15'],
    });
    await show(tester, const KitabPage(kitab: 6), prefs: prefs);
    expect(find.byIcon(AppIcons.bell), findsOneWidget);
    await tester.tap(find.byType(ReminderBell));
    await tester.pumpAndSettle();
    final other = KitabName.unbroken(kutub[11]!.nameIn('en'));
    expect(find.textContaining('$other is at the same time'), findsOneWidget);
    expect(find.text('Turn off this reminder'), findsNothing); // nothing to turn off yet
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(prefs.saved['settings.reminders.v1'], ['11:1200:15', '6:1200:1234567']);
    expect(find.byIcon(AppIcons.bellOn), findsOneWidget);

    await tester.tap(find.byType(ReminderBell));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Turn off this reminder'));
    await tester.pumpAndSettle();
    expect(prefs.saved['settings.reminders.v1'], ['11:1200:15']);
    expect(find.byIcon(AppIcons.bell), findsOneWidget);
  });
}
