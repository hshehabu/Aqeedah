import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aqeedah/core/storage/preferences_provider.dart';
import 'package:aqeedah/features/downloads/domain/entities/download_status.dart';
import 'package:aqeedah/features/downloads/presentation/downloads_providers.dart';
import 'package:aqeedah/features/lessons/domain/entities/kitab.dart';
import 'package:aqeedah/features/lessons/domain/entities/lesson.dart';
import 'package:aqeedah/features/lessons/presentation/providers/lessons_providers.dart';
import 'package:aqeedah/features/player/domain/entities/playback.dart';
import 'package:aqeedah/features/player/domain/repositories/audio_player_repository.dart';
import 'package:aqeedah/features/player/presentation/player_providers.dart';
import 'package:aqeedah/features/player/presentation/stop_timer.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'kitab_media.dart';

class _Prefs extends Fake implements SharedPreferencesWithCache {
  _Prefs(this.repeat);

  final String repeat;

  @override
  Object? noSuchMethod(Invocation i) => i.memberName.toString().contains('"set') ? Future<void>.value() : null;
  @override
  String? getString(String key) => key == 'settings.repeat.v1' ? repeat : (key == 'settings.mode.v1' ? 'audio' : null);
}

/// Plays without sound: what is asked of it comes back as its state, as from the real one.
class _Audio extends Fake implements AudioPlayerRepository {
  final states = StreamController<PlaybackState>.broadcast();
  final loaded = <String>[], volumes = <double>[];
  @override
  bool playing = false;
  @override
  Stream<PlaybackState> get stateStream => states.stream;
  @override
  Stream<Duration> get positionStream => const Stream.empty();
  @override
  Stream<Duration> get cutOffStream => const Stream.empty();
  @override
  Duration position = const Duration(minutes: 12);
  @override
  Duration? get duration => const Duration(minutes: 40);

  void say(PlaybackPhase phase) => states.add(PlaybackState(playing: playing, phase: phase));

  @override
  Future<void> load(AudioTrack track, {Duration start = Duration.zero}) async {
    say(PlaybackPhase.loading);
    loaded.add(track.id);
    say(PlaybackPhase.ready);
  }

  @override
  Future<void> play() async {
    playing = true;
    say(PlaybackPhase.ready);
  }

  @override
  Future<void> pause() async {
    if (!playing) return;
    playing = false;
    say(PlaybackPhase.ready);
  }

  @override
  Future<void> stop() async => pause();
  @override
  Future<void> seek(Duration to) async => say(PlaybackPhase.ready);
  @override
  Future<void> setSpeed(double speed) async {}
  @override
  Future<void> setVolume(double volume) async => volumes.add(volume);

  void end() => say(PlaybackPhase.completed);
}

class _NoDownloads extends DownloadsController {
  @override
  Future<Map<int, DownloadStatus>> build() async => {};
  @override
  Future<void> saveWhileListening(Lesson lesson, {bool started = false}) async {}
  @override
  void listeningPaused() {}
}

const _kitab = Kitab(number: 1, id: 'thalatha', title: 'x', pdfBytes: 920871);

void main() {
  setUpAll(useKitabs);
  final lessons = [
    for (var n = 1; n < 3; n++)
      Lesson(
        kitab: _kitab,
        number: n,
        audioFile: '$n.mp4',
        duration: const Duration(minutes: 40),
        sizeBytes: 100,
        startPage: n,
      ),
  ];

  late _Audio audio;
  late ProviderContainer c;
  StopAfter now() => c.read(stopTimerProvider);
  StopTimer timer() => c.read(stopTimerProvider.notifier);
  PlayerController player() => c.read(playerProvider.notifier);

  /// Lesson 1 plays.
  Future<void> playing(WidgetTester tester, [String repeat = 'off']) async {
    audio = _Audio();
    c = ProviderContainer(
      overrides: [
        preferencesProvider.overrideWithValue(_Prefs(repeat)),
        lessonsProvider.overrideWith((ref) async => lessons),
        audioPlayerRepositoryProvider.overrideWithValue(audio),
        downloadsProvider.overrideWith(_NoDownloads.new),
      ],
    );
    addTearDown(c.dispose);
    await c.read(lessonsProvider.future);
    now();
    await player().open(lessons.first);
    await tester.pump();
    expect(audio.playing, isTrue);
  }

  void minutes(int m) => timer().choose(StopAfter.minutes(m, Duration(minutes: m)));

  testWidgets('counts while a lesson plays, waits while it is paused, then grows quiet and pauses', (tester) async {
    await playing(tester);
    minutes(15);
    expect(now().minutesLeft, 15);
    await tester.pump(const Duration(minutes: 5));
    expect(now().minutesLeft, 10);
    await player().togglePlay();
    await tester.pump(const Duration(minutes: 20));
    expect(now().minutesLeft, 10);
    await player().togglePlay();
    await tester.pump(const Duration(minutes: 9, seconds: 58));
    expect(audio.volumes, isEmpty);
    await tester.pump(const Duration(seconds: 5));
    expect(audio.playing, isTrue);
    expect(audio.volumes, isNotEmpty);
    for (var i = 1; i < audio.volumes.length; i++) {
      expect(audio.volumes[i], lessThan(audio.volumes[i - 1]));
    }
    await tester.pump(const Duration(seconds: 3));
    expect(audio.playing, isFalse);
    expect(audio.volumes.last, 1); // the next time it is as loud as before
    expect(now().on, isFalse);
    expect(c.read(playerProvider).lesson, lessons.first); // paused, not put away
  });

  testWidgets('goes on over the end of a lesson into the next one', (tester) async {
    await playing(tester, 'all');
    minutes(15);
    await tester.pump(const Duration(minutes: 5));
    audio.end();
    await tester.pump(const Duration(seconds: 1));
    expect(audio.loaded, hasLength(2));
    await tester.pump(const Duration(minutes: 9));
    expect(audio.playing, isTrue);
    await tester.pump(const Duration(minutes: 1, seconds: 10));
    expect(audio.playing, isFalse);
  });

  for (final repeat in ['off', 'one', 'all']) {
    testWidgets('with the lesson: stops at its end, repeat $repeat', (tester) async {
      await playing(tester, repeat);
      timer().choose(const StopAfter.lesson());
      await tester.pump(const Duration(minutes: 30));
      expect(audio.playing, isTrue);
      audio.end();
      await tester.pump(const Duration(seconds: 1));
      expect(audio.playing, isFalse);
      expect(audio.loaded, hasLength(1));
      expect(now().on, isFalse);
    });
  }

  testWidgets('a new choice or a pause while it grows quiet brings the sound back', (tester) async {
    await playing(tester);
    minutes(15);
    await tester.pump(const Duration(minutes: 15, seconds: 2));
    expect(audio.volumes.last, lessThan(1));
    minutes(30);
    expect(audio.volumes.last, 1);
    await tester.pump(const Duration(seconds: 10));
    expect(audio.playing, isTrue);
    expect(now().minutesLeft, 30);

    await tester.pump(const Duration(minutes: 29, seconds: 52));
    expect(audio.volumes.last, lessThan(1));
    await player().togglePlay();
    await tester.pump();
    expect(audio.volumes.last, 1);
    await player().togglePlay();
    await tester.pump(const Duration(minutes: 5));
    expect(audio.playing, isTrue);
    expect(now().on, isFalse);
  });

  testWidgets('the end of the lesson while it grows quiet: nothing follows', (tester) async {
    await playing(tester, 'all');
    minutes(15);
    await tester.pump(const Duration(minutes: 15, seconds: 2));
    audio.end();
    await tester.pump(const Duration(seconds: 10));
    expect(audio.playing, isFalse);
    expect(audio.loaded, hasLength(1));
    expect(audio.volumes.last, 1);
  });

  testWidgets('it goes with the player when that is put away', (tester) async {
    await playing(tester);
    minutes(15);
    await player().close();
    expect(now().on, isFalse);
    await tester.pump(const Duration(minutes: 1));
  });
}
