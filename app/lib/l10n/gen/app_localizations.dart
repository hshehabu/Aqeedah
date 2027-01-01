import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_am.dart';
import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('am'),
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'العقيدة'**
  String get appTitle;

  /// No description provided for @teacher.
  ///
  /// In en, this message translates to:
  /// **'Sheikh Muhammed Zain Adam'**
  String get teacher;

  /// No description provided for @lessons.
  ///
  /// In en, this message translates to:
  /// **'Lessons'**
  String get lessons;

  /// No description provided for @lessonN.
  ///
  /// In en, this message translates to:
  /// **'Lesson {n}'**
  String lessonN(int n);

  /// No description provided for @lessonsFromTo.
  ///
  /// In en, this message translates to:
  /// **'Lessons {from}–{to}'**
  String lessonsFromTo(int from, int to);

  /// No description provided for @pageN.
  ///
  /// In en, this message translates to:
  /// **'Page {page}'**
  String pageN(int page);

  /// No description provided for @completedCount.
  ///
  /// In en, this message translates to:
  /// **'Listened to {done} of {total}'**
  String completedCount(int done, int total);

  /// No description provided for @minutes.
  ///
  /// In en, this message translates to:
  /// **'{m} min'**
  String minutes(int m);

  /// No description provided for @download.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get download;

  /// No description provided for @downloaded.
  ///
  /// In en, this message translates to:
  /// **'Downloaded'**
  String get downloaded;

  /// No description provided for @deleteDownload.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteDownload;

  /// No description provided for @deleteDownloadQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete the downloaded audio ({mb} MB)? You can still stream it.'**
  String deleteDownloadQuestion(String mb);

  /// No description provided for @downloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Download failed. Check your connection.'**
  String get downloadFailed;

  /// No description provided for @playbackFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not play this lesson. Check your connection or download it.'**
  String get playbackFailed;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @repeatOff.
  ///
  /// In en, this message translates to:
  /// **'Repeat off'**
  String get repeatOff;

  /// No description provided for @repeatAll.
  ///
  /// In en, this message translates to:
  /// **'Repeat all'**
  String get repeatAll;

  /// No description provided for @repeatOne.
  ///
  /// In en, this message translates to:
  /// **'Repeat this lesson'**
  String get repeatOne;

  /// No description provided for @fullKitab.
  ///
  /// In en, this message translates to:
  /// **'Full kitab'**
  String get fullKitab;

  /// No description provided for @modeAudio.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get modeAudio;

  /// No description provided for @modeKitab.
  ///
  /// In en, this message translates to:
  /// **'Kitab'**
  String get modeKitab;

  /// No description provided for @speed.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get speed;

  /// No description provided for @previousLesson.
  ///
  /// In en, this message translates to:
  /// **'Previous lesson'**
  String get previousLesson;

  /// No description provided for @nextLesson.
  ///
  /// In en, this message translates to:
  /// **'Next lesson'**
  String get nextLesson;

  /// No description provided for @back10.
  ///
  /// In en, this message translates to:
  /// **'Back 10 seconds'**
  String get back10;

  /// No description provided for @forward10.
  ///
  /// In en, this message translates to:
  /// **'Forward 10 seconds'**
  String get forward10;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeSepia.
  ///
  /// In en, this message translates to:
  /// **'Cream'**
  String get themeSepia;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @megabytes.
  ///
  /// In en, this message translates to:
  /// **'{mb} MB'**
  String megabytes(String mb);

  /// No description provided for @lessonsInKitab.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 lesson} other{{n} lessons}}'**
  String lessonsInKitab(int n);

  /// No description provided for @paused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get paused;

  /// No description provided for @downloads.
  ///
  /// In en, this message translates to:
  /// **'Downloads'**
  String get downloads;

  /// No description provided for @downloadAll.
  ///
  /// In en, this message translates to:
  /// **'Download all'**
  String get downloadAll;

  /// No description provided for @downloadSize.
  ///
  /// In en, this message translates to:
  /// **'{got} of {size} MB'**
  String downloadSize(String got, String size);

  /// No description provided for @pauseDownload.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pauseDownload;

  /// No description provided for @resumeDownload.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resumeDownload;

  /// No description provided for @lessonExplains.
  ///
  /// In en, this message translates to:
  /// **'The lesson that explains this page'**
  String get lessonExplains;

  /// No description provided for @notInAudio.
  ///
  /// In en, this message translates to:
  /// **'This page isn\'t read in any lesson'**
  String get notInAudio;

  /// No description provided for @stepByStep.
  ///
  /// In en, this message translates to:
  /// **'Step by step'**
  String get stepByStep;

  /// No description provided for @stepByStepHelp.
  ///
  /// In en, this message translates to:
  /// **'Lessons open in order'**
  String get stepByStepHelp;

  /// No description provided for @keepAwake.
  ///
  /// In en, this message translates to:
  /// **'Keep the screen on'**
  String get keepAwake;

  /// No description provided for @keepAwakeHelp.
  ///
  /// In en, this message translates to:
  /// **'While you are in a lesson'**
  String get keepAwakeHelp;

  /// No description provided for @order.
  ///
  /// In en, this message translates to:
  /// **'Order'**
  String get order;

  /// No description provided for @orderByLessons.
  ///
  /// In en, this message translates to:
  /// **'Number of lessons'**
  String get orderByLessons;

  /// No description provided for @orderDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get orderDefault;

  /// No description provided for @orderByLevel.
  ///
  /// In en, this message translates to:
  /// **'Level (beginner to advanced)'**
  String get orderByLevel;

  /// No description provided for @orderOwn.
  ///
  /// In en, this message translates to:
  /// **'My order'**
  String get orderOwn;

  /// No description provided for @showAsList.
  ///
  /// In en, this message translates to:
  /// **'Show as a list'**
  String get showAsList;

  /// No description provided for @showCovers.
  ///
  /// In en, this message translates to:
  /// **'Show the covers'**
  String get showCovers;

  /// No description provided for @moveHint.
  ///
  /// In en, this message translates to:
  /// **'Press and hold a kitab to move it'**
  String get moveHint;

  /// No description provided for @bookmarksHelp.
  ///
  /// In en, this message translates to:
  /// **'To keep your place, tap this sign inside a lesson.'**
  String get bookmarksHelp;

  /// No description provided for @madeBy.
  ///
  /// In en, this message translates to:
  /// **'Prepared by'**
  String get madeBy;

  /// No description provided for @dailyReminder.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get dailyReminder;

  /// No description provided for @notificationsOff.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off for this app. Turn them on in the phone\'s settings.'**
  String get notificationsOff;

  /// No description provided for @reminderOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off this reminder'**
  String get reminderOff;

  /// No description provided for @reminderTogether.
  ///
  /// In en, this message translates to:
  /// **'{kitab} is at the same time: one notification comes for both.'**
  String reminderTogether(String kitab);

  /// No description provided for @reminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Time for your lesson'**
  String get reminderTitle;

  /// No description provided for @reminderNext.
  ///
  /// In en, this message translates to:
  /// **'Lesson {n} is waiting for you'**
  String reminderNext(int n);

  /// No description provided for @finishFirst.
  ///
  /// In en, this message translates to:
  /// **'Finish lesson {n} first'**
  String finishFirst(int n);

  /// No description provided for @finishThisFirst.
  ///
  /// In en, this message translates to:
  /// **'The next lesson opens when you finish this one'**
  String get finishThisFirst;

  /// No description provided for @everyDay.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get everyDay;

  /// No description provided for @phoneStorage.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get phoneStorage;

  /// No description provided for @memoryCard.
  ///
  /// In en, this message translates to:
  /// **'Memory card'**
  String get memoryCard;

  /// No description provided for @freeSpace.
  ///
  /// In en, this message translates to:
  /// **'{gb} GB free'**
  String freeSpace(String gb);

  /// No description provided for @stopDownload.
  ///
  /// In en, this message translates to:
  /// **'Stop download'**
  String get stopDownload;

  /// No description provided for @nextUp.
  ///
  /// In en, this message translates to:
  /// **'Next: lesson {n}'**
  String nextUp(int n);

  /// No description provided for @bookmarks.
  ///
  /// In en, this message translates to:
  /// **'Bookmarks'**
  String get bookmarks;

  /// No description provided for @addBookmark.
  ///
  /// In en, this message translates to:
  /// **'Bookmark'**
  String get addBookmark;

  /// No description provided for @bookmarkSaved.
  ///
  /// In en, this message translates to:
  /// **'Bookmark saved'**
  String get bookmarkSaved;

  /// No description provided for @noBookmarks.
  ///
  /// In en, this message translates to:
  /// **'No bookmarks'**
  String get noBookmarks;

  /// No description provided for @deleteBookmark.
  ///
  /// In en, this message translates to:
  /// **'Delete bookmark'**
  String get deleteBookmark;

  /// No description provided for @bookmarkDeleted.
  ///
  /// In en, this message translates to:
  /// **'Bookmark deleted'**
  String get bookmarkDeleted;

  /// No description provided for @note.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get note;

  /// No description provided for @writeNote.
  ///
  /// In en, this message translates to:
  /// **'Write a note'**
  String get writeNote;

  /// No description provided for @noteHint.
  ///
  /// In en, this message translates to:
  /// **'What did you learn here?'**
  String get noteHint;

  /// No description provided for @goToPage.
  ///
  /// In en, this message translates to:
  /// **'Go to page'**
  String get goToPage;

  /// No description provided for @go.
  ///
  /// In en, this message translates to:
  /// **'Go'**
  String get go;

  /// No description provided for @orderChanged.
  ///
  /// In en, this message translates to:
  /// **'Order changed'**
  String get orderChanged;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @kitabDownloadNote.
  ///
  /// In en, this message translates to:
  /// **'This kitab is downloaded once ({mb} MB), then it opens without internet.'**
  String kitabDownloadNote(String mb);

  /// No description provided for @downloadKitab.
  ///
  /// In en, this message translates to:
  /// **'Download the kitab'**
  String get downloadKitab;

  /// No description provided for @kitabDone.
  ///
  /// In en, this message translates to:
  /// **'Alhamdulillah, you finished the kitab'**
  String get kitabDone;

  /// No description provided for @otherKitab.
  ///
  /// In en, this message translates to:
  /// **'Choose another kitab'**
  String get otherKitab;

  /// No description provided for @lastLessonReached.
  ///
  /// In en, this message translates to:
  /// **'You reached the last lesson'**
  String get lastLessonReached;

  /// No description provided for @lessonsLeft.
  ///
  /// In en, this message translates to:
  /// **'Not finished yet: lessons {list}'**
  String lessonsLeft(String list);

  /// No description provided for @finishLesson.
  ///
  /// In en, this message translates to:
  /// **'Finish lesson {n}'**
  String finishLesson(int n);

  /// No description provided for @listSep.
  ///
  /// In en, this message translates to:
  /// **', '**
  String get listSep;

  /// No description provided for @continueLesson.
  ///
  /// In en, this message translates to:
  /// **'Continue lesson {n}'**
  String continueLesson(int n);

  /// No description provided for @startLesson.
  ///
  /// In en, this message translates to:
  /// **'Start lesson {n}'**
  String startLesson(int n);

  /// No description provided for @minutesLeft.
  ///
  /// In en, this message translates to:
  /// **'{m} min left'**
  String minutesLeft(int m);

  /// No description provided for @heard.
  ///
  /// In en, this message translates to:
  /// **'Listened'**
  String get heard;

  /// No description provided for @gigabytes.
  ///
  /// In en, this message translates to:
  /// **'{gb} GB'**
  String gigabytes(String gb);

  /// No description provided for @repeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get repeat;

  /// No description provided for @bookmark.
  ///
  /// In en, this message translates to:
  /// **'Bookmark'**
  String get bookmark;

  /// No description provided for @stopTimer.
  ///
  /// In en, this message translates to:
  /// **'Timer'**
  String get stopTimer;

  /// No description provided for @stopTimerHelp.
  ///
  /// In en, this message translates to:
  /// **'When the sound stops by itself'**
  String get stopTimerHelp;

  /// No description provided for @stopNever.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get stopNever;

  /// No description provided for @stopWithLesson.
  ///
  /// In en, this message translates to:
  /// **'When this lesson ends'**
  String get stopWithLesson;

  /// No description provided for @stopAtEnd.
  ///
  /// In en, this message translates to:
  /// **'At the end'**
  String get stopAtEnd;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Topic, lesson or page'**
  String get searchHint;

  /// No description provided for @searchNumbers.
  ///
  /// In en, this message translates to:
  /// **'Lesson or page'**
  String get searchNumbers;

  /// No description provided for @nothingFound.
  ///
  /// In en, this message translates to:
  /// **'Nothing found.'**
  String get nothingFound;

  /// No description provided for @searchHelp.
  ///
  /// In en, this message translates to:
  /// **'Try a lesson number, a page number, or the name of the topic in Arabic.'**
  String get searchHelp;

  /// No description provided for @continueLearning.
  ///
  /// In en, this message translates to:
  /// **'Continue learning'**
  String get continueLearning;

  /// No description provided for @nowPlaying.
  ///
  /// In en, this message translates to:
  /// **'Now playing'**
  String get nowPlaying;

  /// No description provided for @otherStarted.
  ///
  /// In en, this message translates to:
  /// **'Others you started'**
  String get otherStarted;

  /// No description provided for @allKutub.
  ///
  /// In en, this message translates to:
  /// **'All kitabs'**
  String get allKutub;

  /// No description provided for @welcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome'**
  String get welcome;

  /// No description provided for @welcomeHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the kitab you want to listen to.'**
  String get welcomeHint;

  /// No description provided for @updateOffered.
  ///
  /// In en, this message translates to:
  /// **'A new version is ready'**
  String get updateOffered;

  /// No description provided for @updateNow.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get updateNow;

  /// No description provided for @updateDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading the new version'**
  String get updateDownloading;

  /// No description provided for @updateReady.
  ///
  /// In en, this message translates to:
  /// **'The new version is downloaded'**
  String get updateReady;

  /// No description provided for @updateRestart.
  ///
  /// In en, this message translates to:
  /// **'Restart'**
  String get updateRestart;

  /// No description provided for @updateDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 day left to update} other{{n} days left to update}}'**
  String updateDaysLeft(int n);

  /// No description provided for @updateRequired.
  ///
  /// In en, this message translates to:
  /// **'Update the app to continue'**
  String get updateRequired;

  /// No description provided for @updateKeeps.
  ///
  /// In en, this message translates to:
  /// **'Your progress and downloaded lessons stay.'**
  String get updateKeeps;

  /// No description provided for @whatsNew.
  ///
  /// In en, this message translates to:
  /// **'What\'s new'**
  String get whatsNew;

  /// No description provided for @newSearch.
  ///
  /// In en, this message translates to:
  /// **'Search the long kitabs by topic, lesson or page'**
  String get newSearch;

  /// No description provided for @newStarted.
  ///
  /// In en, this message translates to:
  /// **'The kitabs you started are on the home page'**
  String get newStarted;

  /// No description provided for @newUpdates.
  ///
  /// In en, this message translates to:
  /// **'You are told here when a new version is out'**
  String get newUpdates;

  /// No description provided for @understood.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get understood;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['am', 'ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'am':
      return AppLocalizationsAm();
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
