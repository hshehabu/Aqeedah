import 'package:aqeedah/app/theme/app_theme.dart';
import 'package:aqeedah/core/storage/preferences_provider.dart';
import 'package:aqeedah/features/downloads/domain/entities/download_status.dart';
import 'package:aqeedah/features/downloads/presentation/downloads_providers.dart';
import 'package:aqeedah/features/lessons/presentation/pages/home_page.dart';
import 'package:aqeedah/features/lessons/presentation/pages/kitab_page.dart';
import 'package:aqeedah/features/lessons/presentation/providers/lessons_providers.dart';
import 'package:aqeedah/features/lessons/presentation/widgets/kitab_card.dart';
import 'package:aqeedah/features/lessons/presentation/widgets/kitab_row.dart';
import 'package:aqeedah/features/lessons/presentation/widgets/lesson_tile.dart';
import 'package:aqeedah/features/player/domain/entities/playback.dart';
import 'package:aqeedah/features/player/presentation/player_providers.dart';
import 'package:aqeedah/features/player/presentation/widgets/mini_player.dart';
import 'package:aqeedah/features/progress/domain/entities/listening_progress.dart';
import 'package:aqeedah/features/progress/presentation/progress_providers.dart';
import 'package:aqeedah/l10n/gen/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _NoPreferences implements SharedPreferencesWithCache {
  _NoPreferences({this.list = false});

  /// The kitabs of the home page in a list.
  final bool list;

  @override
  bool? getBool(String key) => key == 'settings.kitabList.v1' ? list : null;

  @override
  Object? noSuchMethod(Invocation invocation) => null;
}

class _Player extends PlayerController {
  _Player(this.playing);

  final bool playing;

  @override
  NowPlaying build() => NowPlaying(lesson: playing ? ref.watch(lessonsProvider).value?.first : null);
}

class _NoDownloads extends DownloadsController {
  @override
  Future<Map<int, DownloadStatus>> build() async => {};
}

class _Progress extends ProgressController {
  @override
  ListeningProgress build() => const ListeningProgress();
}

/// The last row of a list scrolled to its end must be fully visible: above the phone's
/// navigation buttons, and above the mini player when there is one.
void main() {
  for (final (phone, bar) in [('buttons', 48.0), ('gestures', 16.0), ('no bar', 0.0)]) {
    for (final playing in [false, true]) {
      testWidgets('last row is clear of the bottom: $phone${playing ? ', playing' : ''}', (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(360, 780);
        tester.view.padding = tester.view.viewPadding = FakeViewPadding(top: 24, bottom: bar);
        addTearDown(tester.view.reset);

        final hint = find.text(lookupAppLocalizations(const Locale('en')).moveHint);
        for (final (page, row, list) in [
          (const HomePage(), find.byType(KitabCard), false),
          (const HomePage(), hint, false),
          (const HomePage(), find.byType(KitabRow), true),
          (const HomePage(), hint, true),
          (const KitabPage(kitab: 1), find.byType(LessonTile), false),
        ]) {
          rootBundle.clear();
          await tester.pumpWidget(
            ProviderScope(
              key: UniqueKey(),
              overrides: [
                preferencesProvider.overrideWithValue(_NoPreferences(list: list)),
                playerProvider.overrideWith(() => _Player(playing)),
                downloadsProvider.overrideWith(_NoDownloads.new),
                progressProvider.overrideWith(_Progress.new),
                playbackStateProvider.overrideWith((ref) => const Stream.empty()),
                positionProvider.overrideWith((ref) => const Stream.empty()),
              ],
              child: MaterialApp(
                theme: AppTheme.light(),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: page,
              ),
            ),
          );
          for (var i = 0; i < 6; i++) {
            await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 120)));
            await tester.pump(const Duration(milliseconds: 200));
          }
          final scroll = tester.state<ScrollableState>(
            find.descendant(of: find.byType(CustomScrollView), matching: find.byType(Scrollable)).first,
          );
          for (var i = 0; i < 8; i++) {
            scroll.position.jumpTo(scroll.position.maxScrollExtent);
            await tester.pump();
          }
          final limit = playing ? tester.getTopLeft(find.byType(MiniPlayer)).dy : 780 - bar;
          expect(tester.getBottomLeft(row.last).dy, lessThanOrEqualTo(limit));
          expect(find.byType(MiniPlayer), playing ? findsOneWidget : findsNothing);
        }
      });
    }
  }
}
