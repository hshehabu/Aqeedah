// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'العقيدة';

  @override
  String get teacher => 'Sheikh Muhammed Zain Adam';

  @override
  String get lessons => 'Lessons';

  @override
  String lessonN(int n) {
    return 'Lesson $n';
  }

  @override
  String lessonsFromTo(int from, int to) {
    return 'Lessons $from–$to';
  }

  @override
  String pageN(int page) {
    return 'Page $page';
  }

  @override
  String completedCount(int done, int total) {
    return 'Listened to $done of $total';
  }

  @override
  String minutes(int m) {
    return '$m min';
  }

  @override
  String get download => 'Download';

  @override
  String get downloaded => 'Downloaded';

  @override
  String get deleteDownload => 'Delete';

  @override
  String deleteDownloadQuestion(String mb) {
    return 'Delete the downloaded audio ($mb MB)? You can still stream it.';
  }

  @override
  String get downloadFailed => 'Download failed. Check your connection.';

  @override
  String get playbackFailed =>
      'Could not play this lesson. Check your connection or download it.';

  @override
  String get retry => 'Retry';

  @override
  String get repeatOff => 'Repeat off';

  @override
  String get repeatAll => 'Repeat all';

  @override
  String get repeatOne => 'Repeat this lesson';

  @override
  String get fullKitab => 'Full kitab';

  @override
  String get modeAudio => 'Audio';

  @override
  String get modeKitab => 'Kitab';

  @override
  String get speed => 'Speed';

  @override
  String get previousLesson => 'Previous lesson';

  @override
  String get nextLesson => 'Next lesson';

  @override
  String get back10 => 'Back 10 seconds';

  @override
  String get forward10 => 'Forward 10 seconds';

  @override
  String get settings => 'Settings';

  @override
  String get language => 'Language';

  @override
  String get appearance => 'Appearance';

  @override
  String get themeSystem => 'Auto';

  @override
  String get themeLight => 'Light';

  @override
  String get themeSepia => 'Cream';

  @override
  String get themeDark => 'Dark';

  @override
  String megabytes(String mb) {
    return '$mb MB';
  }

  @override
  String lessonsInKitab(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n lessons',
      one: '1 lesson',
    );
    return '$_temp0';
  }

  @override
  String get paused => 'Paused';

  @override
  String get downloads => 'Downloads';

  @override
  String get downloadAll => 'Download all';

  @override
  String downloadSize(String got, String size) {
    return '$got of $size MB';
  }

  @override
  String get pauseDownload => 'Pause';

  @override
  String get resumeDownload => 'Resume';

  @override
  String get lessonExplains => 'The lesson that explains this page';

  @override
  String get notInAudio => 'This page isn\'t read in any lesson';

  @override
  String get stepByStep => 'Step by step';

  @override
  String get stepByStepHelp => 'Lessons open in order';

  @override
  String get keepAwake => 'Keep the screen on';

  @override
  String get keepAwakeHelp => 'While you are in a lesson';

  @override
  String get order => 'Order';

  @override
  String get orderByLessons => 'Number of lessons';

  @override
  String get orderDefault => 'Default';

  @override
  String get orderByLevel => 'Level (beginner to advanced)';

  @override
  String get orderOwn => 'My order';

  @override
  String get showAsList => 'Show as a list';

  @override
  String get showCovers => 'Show the covers';

  @override
  String get moveHint => 'Press and hold a kitab to move it';

  @override
  String get bookmarksHelp =>
      'To keep your place, tap this sign inside a lesson.';

  @override
  String get madeBy => 'Prepared by';

  @override
  String get dailyReminder => 'Reminder';

  @override
  String get notificationsOff =>
      'Notifications are off for this app. Turn them on in the phone\'s settings.';

  @override
  String get reminderOff => 'Turn off this reminder';

  @override
  String reminderTogether(String kitab) {
    return '$kitab is at the same time: one notification comes for both.';
  }

  @override
  String get reminderTitle => 'Time for your lesson';

  @override
  String reminderNext(int n) {
    return 'Lesson $n is waiting for you';
  }

  @override
  String finishFirst(int n) {
    return 'Finish lesson $n first';
  }

  @override
  String get finishThisFirst =>
      'The next lesson opens when you finish this one';

  @override
  String get everyDay => 'Every day';

  @override
  String get phoneStorage => 'Phone';

  @override
  String get memoryCard => 'Memory card';

  @override
  String freeSpace(String gb) {
    return '$gb GB free';
  }

  @override
  String get stopDownload => 'Stop download';

  @override
  String nextUp(int n) {
    return 'Next: lesson $n';
  }

  @override
  String get bookmarks => 'Bookmarks';

  @override
  String get addBookmark => 'Bookmark';

  @override
  String get bookmarkSaved => 'Bookmark saved';

  @override
  String get noBookmarks => 'No bookmarks';

  @override
  String get deleteBookmark => 'Delete bookmark';

  @override
  String get bookmarkDeleted => 'Bookmark deleted';

  @override
  String get note => 'Note';

  @override
  String get writeNote => 'Write a note';

  @override
  String get noteHint => 'What did you learn here?';

  @override
  String get goToPage => 'Go to page';

  @override
  String get go => 'Go';

  @override
  String get orderChanged => 'Order changed';

  @override
  String get undo => 'Undo';

  @override
  String kitabDownloadNote(String mb) {
    return 'This kitab is downloaded once ($mb MB), then it opens without internet.';
  }

  @override
  String get downloadKitab => 'Download the kitab';

  @override
  String get kitabDone => 'Alhamdulillah, you finished the kitab';

  @override
  String get otherKitab => 'Choose another kitab';

  @override
  String get lastLessonReached => 'You reached the last lesson';

  @override
  String lessonsLeft(String list) {
    return 'Not finished yet: lessons $list';
  }

  @override
  String finishLesson(int n) {
    return 'Finish lesson $n';
  }

  @override
  String get listSep => ', ';

  @override
  String continueLesson(int n) {
    return 'Continue lesson $n';
  }

  @override
  String startLesson(int n) {
    return 'Start lesson $n';
  }

  @override
  String minutesLeft(int m) {
    return '$m min left';
  }

  @override
  String get heard => 'Listened';

  @override
  String gigabytes(String gb) {
    return '$gb GB';
  }

  @override
  String get repeat => 'Repeat';

  @override
  String get bookmark => 'Bookmark';

  @override
  String get stopTimer => 'Timer';

  @override
  String get stopTimerHelp => 'When the sound stops by itself';

  @override
  String get stopNever => 'Off';

  @override
  String get stopWithLesson => 'When this lesson ends';

  @override
  String get stopAtEnd => 'At the end';

  @override
  String get search => 'Search';

  @override
  String get searchHint => 'Topic, lesson or page';

  @override
  String get searchNumbers => 'Lesson or page';

  @override
  String get nothingFound => 'Nothing found.';

  @override
  String get searchHelp =>
      'Try a lesson number, a page number, or the name of the topic in Arabic.';

  @override
  String get continueLearning => 'Continue learning';

  @override
  String get nowPlaying => 'Now playing';

  @override
  String get otherStarted => 'Others you started';

  @override
  String get allKutub => 'All kitabs';

  @override
  String get welcome => 'Welcome';

  @override
  String get welcomeHint => 'Tap the kitab you want to listen to.';

  @override
  String get updateOffered => 'A new version is ready';

  @override
  String get updateNow => 'Update';

  @override
  String get updateDownloading => 'Downloading the new version';

  @override
  String get updateReady => 'The new version is downloaded';

  @override
  String get updateRestart => 'Restart';

  @override
  String updateDaysLeft(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n days left to update',
      one: '1 day left to update',
    );
    return '$_temp0';
  }

  @override
  String get updateRequired => 'Update the app to continue';

  @override
  String get updateKeeps => 'Your progress and downloaded lessons stay.';

  @override
  String get whatsNew => 'What\'s new';

  @override
  String get newSearch => 'Search the long kitabs by topic, lesson or page';

  @override
  String get newStarted => 'The kitabs you started are on the home page';

  @override
  String get newUpdates => 'You are told here when a new version is out';

  @override
  String get understood => 'OK';
}
