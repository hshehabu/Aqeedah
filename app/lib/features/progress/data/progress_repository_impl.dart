import 'package:shared_preferences/shared_preferences.dart';

import '../domain/entities/listening_progress.dart';
import '../domain/repositories/progress_repository.dart';

/// Stored as plain strings so any preferences inspector can read them:
///   progress.positions.v1 = "12:345,13:60"   (lesson:seconds, the one played last at the end)
///   progress.pages.v1     = "12:45,13:60"    (lesson:page)
///   progress.ways.v1      = "12:1,13:0"      (lesson:with the kitab or not)
///   progress.completed.v1 = ["12","13"]
///   progress.last.v1      = 13
class ProgressRepositoryImpl implements ProgressRepository {
  const ProgressRepositoryImpl(this._prefs);

  final SharedPreferencesWithCache _prefs;
  static const _kPositions = 'progress.positions.v1';
  static const _kPages = 'progress.pages.v1';
  static const _kWays = 'progress.ways.v1';
  static const _kCompleted = 'progress.completed.v1';
  static const _kLast = 'progress.last.v1';

  @override
  ListeningProgress load() {
    return ListeningProgress(
      positions: {for (final e in _pairs(_kPositions).entries) e.key: Duration(seconds: e.value)},
      pages: _pairs(_kPages),
      withKitab: {for (final e in _pairs(_kWays).entries) e.key: e.value == 1},
      completed: {...?_prefs.getStringList(_kCompleted)?.map(int.tryParse).whereType<int>()},
      lastLesson: _prefs.getInt(_kLast),
    );
  }

  Map<int, int> _pairs(String key) {
    final pairs = <int, int>{};
    for (final pair in (_prefs.getString(key) ?? '').split(',')) {
      final kv = pair.split(':');
      final lesson = kv.length == 2 ? int.tryParse(kv[0]) : null;
      final value = kv.length == 2 ? int.tryParse(kv[1]) : null;
      if (lesson != null && value != null) pairs[lesson] = value;
    }
    return pairs;
  }

  @override
  Future<void> save(ListeningProgress p) async {
    await _prefs.setString(
      _kPositions,
      [for (final e in p.positions.entries) '${e.key}:${e.value.inSeconds}'].join(','),
    );
    await _prefs.setString(_kPages, [for (final e in p.pages.entries) '${e.key}:${e.value}'].join(','));
    await _prefs.setString(_kWays, [for (final e in p.withKitab.entries) '${e.key}:${e.value ? 1 : 0}'].join(','));
    await _prefs.setStringList(_kCompleted, [for (final n in p.completed) '$n']);
    if (p.lastLesson != null) await _prefs.setInt(_kLast, p.lastLesson!);
  }
}
