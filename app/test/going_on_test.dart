import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:aqeedah/app/theme/app_theme.dart';
import 'package:aqeedah/core/storage/preferences_provider.dart';
import 'package:aqeedah/core/theme/app_icons.dart';
import 'package:aqeedah/core/theme/app_palette.dart';
import 'package:aqeedah/features/downloads/domain/entities/download_status.dart';
import 'package:aqeedah/features/downloads/presentation/downloads_providers.dart';
import 'package:aqeedah/features/lessons/data/models/lesson_mapper.dart';
import 'package:aqeedah/features/lessons/domain/entities/lesson.dart';
import 'package:aqeedah/features/lessons/domain/usecases/group_lessons.dart';
import 'package:aqeedah/features/lessons/presentation/pages/home_page.dart';
import 'package:aqeedah/features/lessons/presentation/providers/lessons_providers.dart';
import 'package:aqeedah/features/lessons/presentation/widgets/continue_card.dart';
import 'package:aqeedah/features/lessons/presentation/widgets/kitab_name.dart';
import 'package:aqeedah/features/lessons/presentation/widgets/others_row.dart';
import 'package:aqeedah/features/lessons/presentation/widgets/other_card.dart';
import 'package:aqeedah/features/lessons/presentation/widgets/welcome_card.dart';
import 'package:aqeedah/features/lessons/presentation/widgets/view_switch.dart';
import 'package:aqeedah/features/player/domain/entities/playback.dart';
import 'package:aqeedah/features/player/presentation/player_providers.dart';
import 'package:aqeedah/features/player/presentation/widgets/mini_player.dart';
import 'package:aqeedah/features/progress/data/progress_repository_impl.dart';
import 'package:aqeedah/features/progress/domain/entities/listening_progress.dart';
import 'package:aqeedah/features/progress/domain/usecases/record_position.dart';
import 'package:aqeedah/features/progress/presentation/progress_providers.dart';
import 'package:aqeedah/features/study/domain/going_on.dart';
import 'package:aqeedah/features/study/presentation/study_providers.dart';
import 'package:aqeedah/l10n/gen/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_fonts.dart';

class _Preferences extends Fake implements SharedPreferencesWithCache {
  final saved = <String, Object>{};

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
}

/// Holds a lesson and notes it down like the real one, without a sound.
class _Player extends PlayerController {
  @override
  NowPlaying build() => const NowPlaying();

  @override
  Future<void> open(Lesson lesson, {bool autoplay = true}) async {
    ref.read(progressProvider.notifier).opened(lesson.id);
    state = NowPlaying(lesson: lesson);
  }

  @override
  Future<void> togglePlay() async {}
}

class _NoDownloads extends DownloadsController {
  @override
  Future<Map<int, DownloadStatus>> build() async => {};
}

void main() {
  setUpAll(loadAppFonts);

  final json = jsonDecode(File('assets/data/lessons.json').readAsStringSync()) as Map<String, dynamic>;
  final kutub = {for (final k in json['kutub'] as List) (k as Map<String, dynamic>)['n'] as int: kitabFromJson(k)};
  final all = [for (final l in json['lessons'] as List) lessonFromJson(l as Map<String, dynamic>, kutub)];
  final books = const GroupByKitab()(kutub.values.toList(), all);
  Lesson lesson(int id) => all.singleWhere((l) => l.id == id);
  const record = RecordPosition(), aWhile = Duration(minutes: 9);

  ListeningProgress heard(Iterable<int> lessons) => lessons.fold(
    const ListeningProgress(),
    (p, id) => record(p.copyWith(lastLesson: id), id, aWhile, lesson(id).duration),
  );
  ListeningProgress finished(ListeningProgress progress, int kitab) => progress.copyWith(
    completed: {
      ...progress.completed,
      for (final l in all)
        if (l.kitab.number == kitab) l.id,
    },
  );

  group('which kitabs, and in which order', () {
    List<int> goingOn(ListeningProgress p) => const KutubGoingOn()(books, p);

    test('every kitab that was begun, the one played last first', () {
      expect(goingOn(const ListeningProgress()), isEmpty);
      expect(goingOn(heard([3005])), [3]);
      expect(goingOn(heard([3005, 11031, 8001])), [8, 11, 3]);
      // Back in the first one, in another of its lessons, and in the very same one.
      expect(goingOn(heard([3005, 11031, 8001, 3006])), [3, 8, 11]);
      expect(goingOn(heard([3005, 11031, 8001, 3005])), [3, 8, 11]);
    });

    test('a finished one is gone; one that was only opened stays until another is', () {
      expect(goingOn(finished(heard([3005, 11031, 8001]), 11)), [8, 3]);
      final opened = record(heard([3005]).copyWith(lastLesson: 8001), 8001, Duration.zero, aWhile);
      expect(goingOn(opened), [8, 3]);
      expect(goingOn(opened.copyWith(lastLesson: 2001)), [2, 3]);
    });

    test('the order lasts from one launch to the next', () async {
      final prefs = _Preferences();
      await ProgressRepositoryImpl(prefs).save(heard([3005, 11031, 8001, 3005]).copyWith(lastLesson: 1001));
      expect(prefs.saved['progress.positions.v1'], '11031:540,8001:540,3005:540');
      expect(goingOn(ProgressRepositoryImpl(prefs).load()), [1, 3, 8, 11]);
    });

    test('the place saved every few seconds rebuilds nothing', () async {
      final container = ProviderContainer(
        overrides: [
          preferencesProvider.overrideWithValue(_Preferences()),
          playerProvider.overrideWith(_Player.new),
          lessonsProvider.overrideWithValue(AsyncData(all)),
          kitabLessonsProvider.overrideWithValue(AsyncData(books)),
          playbackStateProvider.overrideWith((ref) => const Stream.empty()),
        ],
      );
      addTearDown(container.dispose);
      final seen = <List<int>>[];
      container.listen(goingOnProvider, (_, now) => seen.add([for (final l in now) l.id]), fireImmediately: true);
      final progress = container.read(progressProvider.notifier);
      Future<void> play(int id, int minute) async {
        progress.record(id, Duration(minutes: minute), lesson(id).duration);
        await container.pump();
      }

      await container.read(playerProvider.notifier).open(lesson(3005));
      await container.pump();
      for (final minute in [1, 2, 3]) {
        await play(3005, minute);
      }
      await container.read(playerProvider.notifier).open(lesson(8001));
      await container.pump();
      await play(8001, 1);
      await play(8001, 2);
      // The end of lesson 1 of kitab 8, and the next one.
      progress.record(8001, lesson(8001).duration, lesson(8001).duration);
      await container.read(playerProvider.notifier).open(lesson(8002));
      await container.pump();
      expect(seen, [
        <int>[],
        [3005],
        [8001, 3005],
        [8002, 3005],
      ]);
    });
  });

  group('the cards', () {
    late _Preferences prefs;
    Future<void> show(
      WidgetTester tester,
      ListeningProgress progress, {
      Size size = const Size(360, 780),
      String language = 'en',
      double text = 1,
    }) async {
      await ProgressRepositoryImpl(prefs = _Preferences()).save(progress);
      tester.view.devicePixelRatio = 2;
      tester.view.physicalSize = size * 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            preferencesProvider.overrideWithValue(prefs),
            playerProvider.overrideWith(_Player.new),
            downloadsProvider.overrideWith(_NoDownloads.new),
            kutubProvider.overrideWithValue(AsyncData(kutub.values.toList())),
            lessonsProvider.overrideWithValue(AsyncData(all)),
            kitabLessonsProvider.overrideWithValue(AsyncData(books)),
            playbackStateProvider.overrideWith((ref) => const Stream.empty()),
            positionProvider.overrideWith((ref) => const Stream.empty()),
          ],
          child: MaterialApp(
            theme: AppTheme.light(arabic: language == 'ar'),
            locale: Locale(language),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(text)),
              child: child!,
            ),
            home: const HomePage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    final cards = find.byType(OtherCard), big = find.byType(ContinueCard);
    Finder card(int kitab) => find.byWidgetPredicate((w) => w is OtherCard && w.lesson.kitab.number == kitab);
    Finder play(int kitab) => find.descendant(of: card(kitab), matching: find.byIcon(AppIcons.play));

    /// The big card first.
    List<int> order(WidgetTester tester) => [
      for (final c in tester.widgetList<ContinueCard>(big)) c.lesson.kitab.number,
      for (final c in tester.widgetList<OtherCard>(cards)) c.lesson.kitab.number,
    ];

    testWidgets('before the first lesson a word of welcome; one kitab: the big card alone', (tester) async {
      await show(tester, const ListeningProgress());
      expect(find.byType(WelcomeCard), findsOneWidget);
      // The signs at the top stand alone; screen readers still say what they are.
      for (final (icon, name) in [(AppIcons.bookmarks, 'Bookmarks'), (AppIcons.settings, 'Settings')]) {
        expect(find.byIcon(icon), findsOneWidget);
        expect(find.text(name), findsNothing);
        expect(find.byTooltip(name), findsOneWidget);
      }
      expect(order(tester), isEmpty);
      await show(tester, heard([3005]));
      expect(find.byType(WelcomeCard), findsNothing);
      expect(order(tester), [3]);
      expect(find.text('Others you started'), findsNothing);
      expect((tester.getRect(big).left, tester.getRect(big).right), (20, 340));
      expect(find.descendant(of: big, matching: find.text('Continue learning')), findsOneWidget);
      expect(find.descendant(of: big, matching: find.textContaining('Lesson 5 · ')), findsOneWidget);
    });

    testWidgets('the others are swiped card by card, and a part of the next one is in sight', (tester) async {
      for (final language in ['en', 'ar']) {
        await show(tester, heard([1001, 3005, 11031, 8001]), language: language);
        expect(order(tester), [8, 11, 3, 1]);
        final rtl = language == 'ar';
        double from(Rect card) => rtl ? 360 - card.right : card.left;
        double to(Rect card) => rtl ? 360 - card.left : card.right;
        Rect at(int kitab) => tester.getRect(card(kitab));
        expect(from(at(11)), moreOrLessEquals(20));
        expect(from(at(3)), inInclusiveRange(200, 270)); // its cover and a part of its name look in
        expect({for (final c in cards.evaluate()) tester.getSize(find.byWidget(c.widget)).height}, hasLength(1));

        // One swipe, one card; it comes to rest at its beginning. The last one ends where the page does.
        final step = Offset(rtl ? 200 : -200, 0);
        await tester.drag(card(11), step);
        await tester.pumpAndSettle();
        expect(from(at(3)), moreOrLessEquals(20, epsilon: .6));
        await tester.fling(card(3), step / 3, 700);
        await tester.pumpAndSettle();
        expect(to(at(1)), moreOrLessEquals(340, epsilon: .6));
        // Hardly moved: it goes back.
        await tester.drag(card(1), step / -4);
        await tester.pumpAndSettle();
        expect(to(at(1)), moreOrLessEquals(340, epsilon: .6));
        await tester.fling(card(1), step * -1, 3000);
        await tester.pumpAndSettle();
        expect(from(at(11)), moreOrLessEquals(20, epsilon: .6));
      }
    });

    testWidgets('the phone is turned: the cards take their places again', (tester) async {
      await show(tester, heard([5001, 3005, 11031, 1001, 8001]));
      expect(order(tester), [8, 1, 11, 3, 5]);
      await tester.drag(card(1), const Offset(-200, 0));
      await tester.pumpAndSettle();
      expect(tester.getRect(card(11)).left, moreOrLessEquals(20, epsilon: .6));
      tester.view.physicalSize = const Size(780, 360) * 2;
      await tester.pumpAndSettle();
      expect([for (final c in cards.evaluate()) tester.getRect(find.byWidget(c.widget)).left.round()], contains(20));
      expect(tester.takeException(), isNull);
    });

    testWidgets('all of them stand beside each other where there is room', (tester) async {
      await show(tester, heard([1001, 3005, 11031, 8001]), size: const Size(1280, 800));
      expect(tester.getRect(cards.first).left, 20);
      expect(tester.getRect(cards.last).right, moreOrLessEquals(1260));
    });

    testWidgets('the one that is played goes up to the big card; a second tap does not start the next by mistake', (
      tester,
    ) async {
      await show(tester, heard([1001, 3005, 11031, 8001]));
      expect(order(tester), [8, 11, 3, 1]);
      final finger = tester.getCenter(play(11));
      await tester.tapAt(finger);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(order(tester), [11, 8, 3, 1]);
      // Now under the finger, or nearly: a long name makes the big card a line higher, or the small ones wider.
      expect((tester.getCenter(play(8)) - finger).distance, lessThan(40));
      await tester.tapAt(finger);
      await tester.pumpAndSettle();
      expect(order(tester), [11, 8, 3, 1]);
      expect(prefs.saved['progress.last.v1'], 11031);
      expect(find.byType(MiniPlayer), findsNothing); // it is all in sight already

      // Later the same tap counts. From the end of the row: it is seen from its beginning again.
      await tester.fling(card(8), const Offset(-200, 0), 5000);
      await tester.pumpAndSettle();
      await tester.tap(play(1));
      await tester.pumpAndSettle();
      expect(order(tester), [1, 8, 11, 3]); // nothing of 11 was heard
      expect(tester.getRect(card(8)).left, 20);
    });

    testWidgets('its last lesson is finished: the card is gone, also while the others keep their places', (
      tester,
    ) async {
      await show(tester, finished(heard([1001, 3005, 11031, 8001]), 1));
      expect(order(tester), [8, 11, 3]);
      await show(tester, finished(heard([3005, 11031, 8001]), 3).copyWith(lastLesson: 3021));
      expect(order(tester), [8, 11]);
      // Nothing else was begun: the one to study after it.
      await show(tester, finished(heard([1007]), 1));
      expect(order(tester), [2]);
      // All eleven are finished: any of them, to hear it again.
      await show(tester, [for (final n in kutub.keys) n].fold(heard([10119]), finished));
      expect(tester.takeException(), isNull);
      expect(order(tester).length, lessThan(2));
    });

    testWidgets('a miss beside the play sign still plays, anywhere else the lesson opens', (tester) async {
      await show(tester, heard([3005, 8001]));
      final sign = tester.getRect(
        find.descendant(of: cards, matching: find.byWidgetPredicate((w) => w is Material)).last,
      );
      expect(sign.width, 40);
      await tester.tapAt(sign.topCenter - const Offset(0, 4));
      await tester.pumpAndSettle();
      expect(find.byType(HomePage), findsOneWidget);
      expect(prefs.saved['progress.last.v1'], 3005);
      expect(tester.takeException(), isNull);
    });

    test('how wide they are', () {
      for (final width in [320.0, 360.0, 384.0, 411.0, 480.0, 600.0, 780.0, 800.0, 1280.0]) {
        for (final needed in [150.0, 192.0, 208.0, 240.0, 300.0]) {
          for (var count = 1; count <= 11; count++) {
            final reason = '$width $needed $count';
            final card = OthersRow.widthOf(width, 20, count, needed), all = card * count + 10 * (count - 1);
            if (all <= width - 40 + .01) {
              expect(all, moreOrLessEquals(width - 40, epsilon: .01), reason: reason); // from edge to edge
              if (count > 1) expect(card, greaterThanOrEqualTo(math.min(needed, 230)), reason: reason);
              continue;
            }
            // More than fit: the next one is seen, more than its cover but not nearly all of it.
            final next = (width - 20) % (card + 10);
            expect(next, inInclusiveRange(63.9, card * .85 + .1), reason: reason);
            // Wide enough for the longest name wherever the screen allows it.
            final most = width - 20 - math.min(90, width * .2) - 10;
            expect(card, greaterThanOrEqualTo(math.min(needed, most) - .01), reason: reason);
          }
        }
      }
      // A quarter narrower than with only the cover of the next one in sight, where the names are short.
      expect(OthersRow.widthOf(384, 20, 3, 190), moreOrLessEquals(277.2 * .75, epsilon: .01));
    });

    testWidgets('narrow cards: every name still stands there whole, on every phone and with large letters', (
      tester,
    ) async {
      for (final language in ['am', 'en', 'ar']) {
        for (final (width, text) in [
          (320.0, 1.0),
          (360.0, 1.0),
          (384.0, 1.0),
          (360.0, 1.3),
          (384.0, 1.3),
          (320.0, 2.0),
        ]) {
          // All but one stand in the row, each once at its beginning.
          await show(
            tester,
            heard([for (final n in kutub.keys) n * 1000 + 1]),
            size: Size(width, 800),
            language: language,
            text: text,
          );
          final each = tester.widgetList<OtherCard>(cards).toList();
          expect(each, hasLength(10));
          for (final OtherCard(:lesson) in each) {
            final reason = '${lesson.kitab.id} $language $width $text';
            final name = tester.renderObject<RenderParagraph>(
              find.descendant(
                of: find.descendant(of: card(lesson.kitab.number), matching: find.byType(KitabName)),
                matching: find.byType(RichText),
              ),
            );
            expect(
              name.getMinIntrinsicWidth(double.infinity),
              lessThanOrEqualTo(name.size.width + .01),
              reason: reason,
            );
            if (text > 1.5) continue;
            // Never smaller than nine tenths, and on two lines but for the smallest phone and the one very long name.
            expect(name.text.style!.fontSize, greaterThan(language == 'ar' ? 13 : 12.6), reason: reason);
            if (width > 320 && text == 1) {
              final lines = name.size.height / (name.text.style!.fontSize! * name.text.style!.height!);
              expect(lines, lessThan(lesson.kitab.id == 'wasitiyya' && language == 'en' ? 3.1 : 2.1), reason: reason);
            }
          }
          expect(tester.takeException(), isNull);
        }
      }
    });

    testWidgets('covers or list: both signs always there, a light circle behind the one that is on', (tester) async {
      for (final language in ['en', 'ar']) {
        await show(tester, const ListeningProgress(), language: language);
        final t = lookupAppLocalizations(Locale(language));
        for (final list in [false, true, false]) {
          await tester.tap(find.byTooltip(list ? t.showAsList : t.showCovers));
          await tester.pumpAndSettle();
          expect(prefs.saved['settings.kitabList.v1'] ?? false, list);
          final p = AppPalette.light;
          Icon sign(IconData icon) =>
              tester.widget(find.descendant(of: find.byType(ViewSwitch), matching: find.byIcon(icon)));
          expect(sign(AppIcons.covers).color, list ? p.muted : p.primary);
          expect(sign(AppIcons.list).color, list ? p.primary : p.muted);
          final circle = find.descendant(
            of: find.byType(ViewSwitch),
            matching: find.byWidgetPredicate(
              (w) =>
                  w is DecoratedBox &&
                  w.decoration is BoxDecoration &&
                  (w.decoration as BoxDecoration).color == p.chosen,
            ),
          );
          expect(tester.getCenter(circle), tester.getCenter(find.byIcon(list ? AppIcons.list : AppIcons.covers)));
          expect(tester.getSemantics(find.byTooltip(t.showAsList)), isSemantics(isSelected: list, isButton: true));
        }
      }
    });
  });
}
