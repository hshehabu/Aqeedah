// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Amharic (`am`).
class AppLocalizationsAm extends AppLocalizations {
  AppLocalizationsAm([String locale = 'am']) : super(locale);

  @override
  String get appTitle => 'العقيدة';

  @override
  String get teacher => 'ሸይኽ ሙሐመድ ዘይን ኣደም';

  @override
  String get lessons => 'ክፍሎች';

  @override
  String lessonN(int n) {
    return 'ክፍል $n';
  }

  @override
  String lessonsFromTo(int from, int to) {
    return 'ክፍል $from–$to';
  }

  @override
  String pageN(int page) {
    return 'ገጽ $page';
  }

  @override
  String completedCount(int done, int total) {
    return '$done/$total ተደምጧል';
  }

  @override
  String minutes(int m) {
    return '$m ደቂቃ';
  }

  @override
  String get download => 'አውርድ';

  @override
  String get downloaded => 'ወርዷል';

  @override
  String get deleteDownload => 'ሰርዝ';

  @override
  String deleteDownloadQuestion(String mb) {
    return 'የወረደውን ድምፅ ($mb ሜ.ባ) ይሰርዙ? አሁንም በኢንተርኔት ማዳመጥ ይችላሉ።';
  }

  @override
  String get downloadFailed => 'ማውረድ አልተሳካም። ግንኙነትዎን ያረጋግጡ።';

  @override
  String get playbackFailed => 'ይህን ክፍል ማጫወት አልተቻለም። ግንኙነትዎን ያረጋግጡ ወይም ያውርዱት።';

  @override
  String get retry => 'እንደገና ሞክር';

  @override
  String get repeatOff => 'መድገም ጠፍቷል';

  @override
  String get repeatAll => 'ሁሉንም ድገም';

  @override
  String get repeatOne => 'ይህን ክፍል ድገም';

  @override
  String get fullKitab => 'ሙሉ ኪታቡ';

  @override
  String get modeAudio => 'ድምፅ';

  @override
  String get modeKitab => 'ኪታብ';

  @override
  String get speed => 'ፍጥነት';

  @override
  String get previousLesson => 'ያለፈው ክፍል';

  @override
  String get nextLesson => 'ቀጣይ ክፍል';

  @override
  String get back10 => '10 ሰከንድ ወደኋላ';

  @override
  String get forward10 => '10 ሰከንድ ወደፊት';

  @override
  String get settings => 'ማስተካከያ';

  @override
  String get language => 'ቋንቋ';

  @override
  String get appearance => 'ገጽታ';

  @override
  String get themeSystem => 'ራስ-ሰር';

  @override
  String get themeLight => 'ነጭ';

  @override
  String get themeSepia => 'ክሬም';

  @override
  String get themeDark => 'ጥቁር';

  @override
  String megabytes(String mb) {
    return '$mb ሜ.ባ';
  }

  @override
  String lessonsInKitab(int n) {
    return '$n ክፍሎች';
  }

  @override
  String get paused => 'ቆሟል';

  @override
  String get downloads => 'የወረዱ';

  @override
  String get downloadAll => 'ሁሉንም አውርድ';

  @override
  String downloadSize(String got, String size) {
    return '$got/$size ሜ.ባ';
  }

  @override
  String get pauseDownload => 'ለጊዜው አቁም';

  @override
  String get resumeDownload => 'ቀጥል';

  @override
  String get lessonExplains => 'ይህን ገጽ የሚያብራራው ክፍል';

  @override
  String get notInAudio => 'ይህ ገጽ በየትኛውም ክፍል ውስጥ አልተቀራም';

  @override
  String get stepByStep => 'ደረጃ በደረጃ';

  @override
  String get stepByStepHelp => 'ክፍሎች በቅደም ተከተል ይከፈታሉ';

  @override
  String get keepAwake => 'ስክሪኑ እንዳይጠፋ';

  @override
  String get keepAwakeHelp => 'ደርስ ላይ እያሉ';

  @override
  String get order => 'ቅደም ተከተል';

  @override
  String get orderByLessons => 'በክፍሎች ብዛት';

  @override
  String get orderDefault => 'መደበኛ';

  @override
  String get orderByLevel => 'በደረጃ (ከጀማሪ እስከ ከፍተኛ)';

  @override
  String get orderOwn => 'የራሴ';

  @override
  String get showAsList => 'በዝርዝር አሳይ';

  @override
  String get showCovers => 'በሽፋን አሳይ';

  @override
  String get moveHint => 'ቦታ ለመቀየር ኪታቡን ተጭነው ይያዙ';

  @override
  String get bookmarksHelp => 'ያሉበትን ቦታ ለማስቀመጥ ክፍሉ ውስጥ ይህን ምልክት ይንኩ';

  @override
  String get madeBy => 'የተዘጋጀው በ';

  @override
  String get dailyReminder => 'ማስታወሻ';

  @override
  String get notificationsOff =>
      'ለዚህ መተግበሪያ ማሳወቂያ ተዘግቷል። በስልኩ ቅንብሮች ውስጥ ይክፈቱት።';

  @override
  String get reminderOff => 'ማስታወሻውን አጥፋ';

  @override
  String reminderTogether(String kitab) {
    return 'በዚሁ ሰዓት፦ $kitab። አንድ ማሳወቂያ ብቻ ይደርስዎታል።';
  }

  @override
  String get reminderTitle => 'የትምህርት ሰዓት ደርሷል';

  @override
  String reminderNext(int n) {
    return 'ክፍል $n ይጠብቅዎታል';
  }

  @override
  String finishFirst(int n) {
    return 'መጀመሪያ ክፍል $n ይጨርሱ';
  }

  @override
  String get finishThisFirst => 'ቀጣዩ ክፍል የሚከፈተው ይህን ሲጨርሱ ነው';

  @override
  String get everyDay => 'በየቀኑ';

  @override
  String get phoneStorage => 'ስልክ';

  @override
  String get memoryCard => 'ሚሞሪ ካርድ';

  @override
  String freeSpace(String gb) {
    return '$gb ጊባ ነጻ';
  }

  @override
  String get stopDownload => 'ማውረዱን አቁም';

  @override
  String nextUp(int n) {
    return 'ቀጣይ፦ ክፍል $n';
  }

  @override
  String get bookmarks => 'ዕልባቶች';

  @override
  String get addBookmark => 'ዕልባት አድርግ';

  @override
  String get bookmarkSaved => 'ዕልባት ተቀምጧል';

  @override
  String get noBookmarks => 'ዕልባት የለም';

  @override
  String get deleteBookmark => 'ዕልባቱን ሰርዝ';

  @override
  String get bookmarkDeleted => 'ዕልባቱ ተሰርዟል';

  @override
  String get note => 'ማስታወሻ';

  @override
  String get writeNote => 'ማስታወሻ ጻፍ';

  @override
  String get noteHint => 'ከዚህ ቦታ የተማሩትን እዚህ ይጻፉ';

  @override
  String get goToPage => 'ወደ ገጽ ሂድ';

  @override
  String get go => 'ሂድ';

  @override
  String get orderChanged => 'ቅደም ተከተሉ ተቀይሯል';

  @override
  String get undo => 'መልስ';

  @override
  String kitabDownloadNote(String mb) {
    return 'ኪታቡ አንድ ጊዜ ይወርዳል ($mb ሜ.ባ)፤ ከዚያ ያለ ኢንተርኔት ይከፈታል።';
  }

  @override
  String get downloadKitab => 'ኪታቡን አውርድ';

  @override
  String get kitabDone => 'አልሐምዱ ሊላህ፣ ኪታቡን አጠናቀዋል';

  @override
  String get otherKitab => 'ሌላ ኪታብ ይምረጡ';

  @override
  String get lastLessonReached => 'የኪታቡ የመጨረሻ ክፍል ላይ ደርሰዋል';

  @override
  String lessonsLeft(String list) {
    return 'ገና ያልጨረሷቸው ክፍሎች፦ $list';
  }

  @override
  String finishLesson(int n) {
    return 'ክፍል $nን ይጨርሱ';
  }

  @override
  String get listSep => '፣ ';

  @override
  String continueLesson(int n) {
    return 'ከክፍል $n ይቀጥሉ';
  }

  @override
  String startLesson(int n) {
    return 'ከክፍል $n ይጀምሩ';
  }

  @override
  String minutesLeft(int m) {
    return '$m ደቂቃ ይቀራል';
  }

  @override
  String get heard => 'ተደምጧል';

  @override
  String gigabytes(String gb) {
    return '$gb ጊ.ባ';
  }

  @override
  String get repeat => 'ድገም';

  @override
  String get bookmark => 'ምልክት';

  @override
  String get stopTimer => 'ማቆሚያ';

  @override
  String get stopTimerHelp => 'ድምፁ በራሱ የሚቆምበት ጊዜ';

  @override
  String get stopNever => 'ጠፍቷል';

  @override
  String get stopWithLesson => 'ይህ ክፍል ሲያልቅ';

  @override
  String get stopAtEnd => 'ሲያልቅ';

  @override
  String get search => 'ፈልግ';

  @override
  String get searchHint => 'ርዕስ፣ ክፍል ወይም ገጽ ይፈልጉ';

  @override
  String get searchNumbers => 'ክፍል ወይም ገጽ ይፈልጉ';

  @override
  String get nothingFound => 'ምንም አልተገኘም።';

  @override
  String get searchHelp => 'የክፍል ቁጥር፣ የገጽ ቁጥር ወይም የርዕሱን ስም በዐረብኛ ይሞክሩ።';

  @override
  String get continueLearning => 'ትምህርትዎን ይቀጥሉ';

  @override
  String get nowPlaying => 'አሁን እየተጫወተ ነው';

  @override
  String get otherStarted => 'ሌሎች የጀመሯቸው';

  @override
  String get allKutub => 'ሁሉም ኪታቦች';

  @override
  String get welcome => 'እንኳን ደህና መጡ';

  @override
  String get welcomeHint => 'ማዳመጥ የሚፈልጉትን ኪታብ ይንኩ።';

  @override
  String get updateOffered => 'አዲስ እትም ወጥቷል';

  @override
  String get updateNow => 'አዘምን';

  @override
  String get updateDownloading => 'አዲሱ እትም እየወረደ ነው';

  @override
  String get updateReady => 'አዲሱ እትም ዝግጁ ነው';

  @override
  String get updateRestart => 'እንደገና ክፈት';

  @override
  String updateDaysLeft(int n) {
    return 'ለማዘመን $n ቀን ቀርቷል';
  }

  @override
  String get updateRequired => 'ለመቀጠል መተግበሪያውን ያዘምኑ';

  @override
  String get updateKeeps => 'የደረሱበት ቦታና የወረዱት ክፍሎች አይጠፉም።';

  @override
  String get whatsNew => 'ምን አዲስ ነገር አለ?';

  @override
  String get newSearch => 'በረጅም ኪታቦች ውስጥ በርዕስ፣ በክፍል ወይም በገጽ ይፈልጉ';

  @override
  String get newStarted => 'የጀመሯቸው ኪታቦች በመነሻ ገጹ ላይ ይታያሉ';

  @override
  String get newUpdates => 'አዲስ እትም ሲወጣ እዚሁ ይነገርዎታል';

  @override
  String get understood => 'እሺ';
}
