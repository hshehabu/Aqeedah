import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aqeedah/core/storage/preferences_provider.dart';
import 'package:aqeedah/features/bookmarks/bookmarks.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Prefs implements SharedPreferencesWithCache {
  final lists = <String, List<String>>{};

  @override
  List<String>? getStringList(String key) => lists[key];

  @override
  Future<void> setStringList(String key, List<String> value) async => lists[key] = value;

  @override
  Object? noSuchMethod(Invocation invocation) => null;
}

void main() {
  test('bookmarks: newest first, the same minute once, kept after a restart, removed and put back', () {
    final prefs = _Prefs();
    ProviderContainer app() {
      final c = ProviderContainer(overrides: [preferencesProvider.overrideWithValue(prefs)]);
      addTearDown(c.dispose);
      return c;
    }

    final c = app();
    final marks = c.read(bookmarksProvider.notifier);
    const a = Bookmark(lesson: 12, at: Duration(minutes: 3), page: 40);
    const b = Bookmark(lesson: 30, at: Duration(minutes: 10), page: 77);
    marks.add(a);
    marks.add(b);
    marks.add(const Bookmark(lesson: 12, at: Duration(minutes: 3, seconds: 2), page: 41)); // the same moment
    expect(c.read(bookmarksProvider), [const Bookmark(lesson: 12, at: Duration(minutes: 3, seconds: 2), page: 41), b]);

    final again = app();
    expect(again.read(bookmarksProvider), hasLength(2));
    again.read(bookmarksProvider.notifier).remove(b);
    expect(app().read(bookmarksProvider), [const Bookmark(lesson: 12, at: Duration(minutes: 3, seconds: 2), page: 41)]);

    again.read(bookmarksProvider.notifier).restore(b, 1); // undo
    expect(app().read(bookmarksProvider).last, b);
  });

  test('a note stays with its bookmark: after a restart, when the same moment is marked again, and after an undo', () {
    final prefs = _Prefs()..lists['bookmarks.v1'] = ['{"l":6014,"s":700,"p":72}']; // from a version without notes
    ProviderContainer app() {
      final c = ProviderContainer(overrides: [preferencesProvider.overrideWithValue(prefs)]);
      addTearDown(c.dispose);
      return c;
    }

    const old = Bookmark(lesson: 6014, at: Duration(seconds: 700), page: 72);
    final c = app(), marks = c.read(bookmarksProvider.notifier);
    expect(c.read(bookmarksProvider), [old]);
    var b = marks.write(old, 'ك');
    b = marks.write(b, 'كلمة "التوحيد"');
    expect(app().read(bookmarksProvider), [old.withNote('كلمة "التوحيد"')]);

    // Marked again two seconds on: one bookmark, and the note is not lost.
    b = marks.add(const Bookmark(lesson: 6014, at: Duration(seconds: 702), page: 73));
    expect(b.note, 'كلمة "التوحيد"');
    expect(app().read(bookmarksProvider), [b]);
    expect(marks.add(const Bookmark(lesson: 6014, at: Duration(seconds: 900), page: 73)).note, isEmpty);

    marks.remove(b);
    marks.restore(b, 1);
    expect(app().read(bookmarksProvider).last.note, 'كلمة "التوحيد"');
    marks.write(b, '');
    expect(prefs.lists['bookmarks.v1']!.last, '{"l":6014,"s":702,"p":73}');
  });
}
