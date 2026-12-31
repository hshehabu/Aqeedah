import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../domain/entities/playback.dart';
import '../domain/repositories/audio_player_repository.dart';
import 'player_providers.dart';

/// When the sound stops by itself: never, after some minutes, or when the lesson ends.
@immutable
class StopAfter {
  const StopAfter.off() : minutes = null, left = Duration.zero, lesson = false;
  const StopAfter.minutes(int this.minutes, this.left) : lesson = false;
  const StopAfter.lesson() : minutes = null, left = Duration.zero, lesson = true;

  /// What was chosen, and how much of it is left.
  final int? minutes;
  final Duration left;

  /// When the lesson that plays ends.
  final bool lesson;

  bool get on => minutes != null || lesson;

  /// Never 0 while there is sound.
  int get minutesLeft => (left.inSeconds / 60).ceil().clamp(1, 1 << 16);
}

final stopTimerProvider = NotifierProvider<StopTimer, StopAfter>(StopTimer.new);

/// Counts only while a lesson is heard, also with the screen off and in the rest of the app. Then the sound
/// grows quiet and pauses, which keeps the place. It is not remembered when the app is closed.
class StopTimer extends Notifier<StopAfter> {
  Timer? _clock, _fade;
  bool _heard = false;

  /// Since when it waits for the sound to go on.
  DateTime? _waitsSince;

  AudioPlayerRepository get _audio => ref.read(audioPlayerRepositoryProvider);

  @override
  StopAfter build() {
    final states = ref.watch(audioPlayerRepositoryProvider).stateStream.listen((s) {
      final heard = s.playing && s.phase == PlaybackPhase.ready;
      // Paused while it grew quiet: that was the end of it.
      if (_fade != null && !s.playing) _stop();
      if (heard == _heard) return;
      _heard = heard;
      heard ? _run() : _wait();
    });
    ref.onDispose(() {
      states.cancel();
      _clock?.cancel();
      _fade?.cancel();
    });
    return const StopAfter.off();
  }

  void choose(StopAfter after) {
    _clock?.cancel();
    if (_fade != null) {
      _fade!.cancel();
      _fade = null;
      _audio.setVolume(1);
    }
    _waitsSince = null;
    state = after;
    if (_heard) _run();
  }

  void _wait() {
    _clock?.cancel();
    if (state.on) _waitsSince = DateTime.now();
  }

  void _run() {
    // One of last night does not cut off the lesson of this morning.
    final since = _waitsSince;
    _waitsSince = null;
    if (since != null && DateTime.now().difference(since) > AudioConfig.timerWaits) state = const StopAfter.off();
    final minutes = state.minutes;
    if (minutes == null || _fade != null) return;
    final left = state.left;
    _clock?.cancel();
    _clock = Timer.periodic(const Duration(seconds: 1), (clock) {
      // Its ticks count the seconds that were missed, too.
      final rest = left - Duration(seconds: clock.tick);
      state = StopAfter.minutes(minutes, rest > Duration.zero ? rest : Duration.zero);
      if (rest > Duration.zero) return;
      clock.cancel();
      _growQuiet();
    });
  }

  void _growQuiet() {
    const step = Duration(milliseconds: 200);
    final steps = AudioConfig.quietIn.inMilliseconds ~/ step.inMilliseconds;
    _fade = Timer.periodic(step, (fade) {
      final volume = 1 - fade.tick / steps;
      volume > 0 ? _audio.setVolume(volume * volume) : _stop();
    });
  }

  Future<void> _stop() async {
    _clock?.cancel();
    _fade?.cancel();
    _fade = null;
    state = const StopAfter.off();
    await _audio.pause();
    await _audio.setVolume(1); // for the next time
  }

  /// The lesson played to its end. True: the sound stops here, whatever is to be repeated.
  bool stopsHere() {
    if (!state.lesson && _fade == null) return false;
    unawaited(_stop());
    return true;
  }
}
