// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'العقيدة';

  @override
  String get teacher => 'الشيخ محمد زين بن آدم الحبشي';

  @override
  String get lessons => 'الدروس';

  @override
  String lessonN(int n) {
    return 'الدرس $n';
  }

  @override
  String lessonsFromTo(int from, int to) {
    return 'الدروس $from–$to';
  }

  @override
  String pageN(int page) {
    return 'صفحة $page';
  }

  @override
  String completedCount(int done, int total) {
    return 'استمعت إلى $done من $total';
  }

  @override
  String minutes(int m) {
    return '$m دقيقة';
  }

  @override
  String get download => 'تحميل';

  @override
  String get downloaded => 'تم التحميل';

  @override
  String get deleteDownload => 'حذف';

  @override
  String deleteDownloadQuestion(String mb) {
    return 'حذف الصوت المحمّل ($mb م.ب)؟ يمكنك الاستماع عبر الإنترنت.';
  }

  @override
  String get downloadFailed => 'فشل التحميل. تحقق من الاتصال.';

  @override
  String get playbackFailed =>
      'تعذر تشغيل هذا الدرس. تحقق من الاتصال أو قم بتحميله.';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get repeatOff => 'بدون تكرار';

  @override
  String get repeatAll => 'تكرار الكل';

  @override
  String get repeatOne => 'تكرار الدرس';

  @override
  String get fullKitab => 'الكتاب كاملًا';

  @override
  String get modeAudio => 'صوت';

  @override
  String get modeKitab => 'كتاب';

  @override
  String get speed => 'السرعة';

  @override
  String get previousLesson => 'الدرس السابق';

  @override
  String get nextLesson => 'الدرس التالي';

  @override
  String get back10 => 'رجوع 10 ثوانٍ';

  @override
  String get forward10 => 'تقديم 10 ثوانٍ';

  @override
  String get settings => 'الإعدادات';

  @override
  String get language => 'اللغة';

  @override
  String get appearance => 'المظهر';

  @override
  String get themeSystem => 'تلقائي';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeSepia => 'كريمي';

  @override
  String get themeDark => 'داكن';

  @override
  String megabytes(String mb) {
    return '$mb م.ب';
  }

  @override
  String lessonsInKitab(int n) {
    return 'الدروس: $n';
  }

  @override
  String get paused => 'متوقف';

  @override
  String get downloads => 'التحميلات';

  @override
  String get downloadAll => 'تحميل الكل';

  @override
  String downloadSize(String got, String size) {
    return '$got من $size م.ب';
  }

  @override
  String get pauseDownload => 'إيقاف مؤقت';

  @override
  String get resumeDownload => 'استئناف';

  @override
  String get lessonExplains => 'الدرس الذي يشرح هذه الصفحة';

  @override
  String get notInAudio => 'هذه الصفحة لم تُقرأ في أي درس';

  @override
  String get stepByStep => 'خطوة بخطوة';

  @override
  String get stepByStepHelp => 'تُفتح الدروس بالترتيب';

  @override
  String get keepAwake => 'إبقاء الشاشة مضاءة';

  @override
  String get keepAwakeHelp => 'أثناء الدرس';

  @override
  String get order => 'الترتيب';

  @override
  String get orderByLessons => 'حسب عدد الدروس';

  @override
  String get orderDefault => 'الافتراضي';

  @override
  String get orderByLevel => 'حسب المستوى (من المبتدئ إلى المتقدم)';

  @override
  String get orderOwn => 'ترتيبي';

  @override
  String get showAsList => 'عرض كقائمة';

  @override
  String get showCovers => 'عرض الأغلفة';

  @override
  String get moveHint => 'اضغط مطوّلًا على الكتاب لتغيير مكانه';

  @override
  String get bookmarksHelp => 'لحفظ موضعك، اضغط هذه العلامة داخل الدرس';

  @override
  String get madeBy => 'من إعداد';

  @override
  String get dailyReminder => 'التذكير';

  @override
  String get notificationsOff =>
      'الإشعارات متوقفة لهذا التطبيق. فعّلها من إعدادات الهاتف.';

  @override
  String get reminderOff => 'إيقاف التذكير';

  @override
  String reminderTogether(String kitab) {
    return 'في الوقت نفسه: $kitab. سيصلك إشعار واحد.';
  }

  @override
  String get reminderTitle => 'حان وقت درسك';

  @override
  String reminderNext(int n) {
    return 'الدرس $n في انتظارك';
  }

  @override
  String finishFirst(int n) {
    return 'أكمل الدرس $n أولًا';
  }

  @override
  String get finishThisFirst => 'يُفتح الدرس التالي بعد إتمام هذا الدرس';

  @override
  String get everyDay => 'كل يوم';

  @override
  String get phoneStorage => 'الهاتف';

  @override
  String get memoryCard => 'بطاقة الذاكرة';

  @override
  String freeSpace(String gb) {
    return '$gb غ.ب متاحة';
  }

  @override
  String get stopDownload => 'إيقاف التنزيل';

  @override
  String nextUp(int n) {
    return 'التالي: الدرس $n';
  }

  @override
  String get bookmarks => 'العلامات';

  @override
  String get addBookmark => 'ضع علامة';

  @override
  String get bookmarkSaved => 'حُفظت العلامة';

  @override
  String get noBookmarks => 'لا توجد علامات';

  @override
  String get deleteBookmark => 'احذف العلامة';

  @override
  String get bookmarkDeleted => 'حُذفت العلامة';

  @override
  String get note => 'ملاحظة';

  @override
  String get writeNote => 'اكتب ملاحظة';

  @override
  String get noteHint => 'اكتب ما استفدته من هذا الموضع';

  @override
  String get goToPage => 'انتقل إلى صفحة';

  @override
  String get go => 'انتقل';

  @override
  String get orderChanged => 'تغيّر الترتيب';

  @override
  String get undo => 'تراجع';

  @override
  String kitabDownloadNote(String mb) {
    return 'يُحمَّل الكتاب مرة واحدة ($mb م.ب)، ثم يفتح دون إنترنت.';
  }

  @override
  String get downloadKitab => 'تحميل الكتاب';

  @override
  String get kitabDone => 'الحمد لله، أتممتَ الكتاب';

  @override
  String get otherKitab => 'اختر كتابًا آخر';

  @override
  String get lastLessonReached => 'وصلتَ إلى آخر درس في الكتاب';

  @override
  String lessonsLeft(String list) {
    return 'دروس لم تُكملها بعدُ: $list';
  }

  @override
  String finishLesson(int n) {
    return 'أكمل الدرس $n';
  }

  @override
  String get listSep => '، ';

  @override
  String continueLesson(int n) {
    return 'متابعة الدرس $n';
  }

  @override
  String startLesson(int n) {
    return 'ابدأ الدرس $n';
  }

  @override
  String minutesLeft(int m) {
    return 'بقي $m د';
  }

  @override
  String get heard => 'تم الاستماع';

  @override
  String gigabytes(String gb) {
    return '$gb غ.ب';
  }

  @override
  String get repeat => 'تكرار';

  @override
  String get bookmark => 'علامة';

  @override
  String get stopTimer => 'مؤقت';

  @override
  String get stopTimerHelp => 'متى يتوقف الصوت تلقائيًا';

  @override
  String get stopNever => 'بدون مؤقت';

  @override
  String get stopWithLesson => 'عند انتهاء هذا الدرس';

  @override
  String get stopAtEnd => 'في النهاية';

  @override
  String get search => 'بحث';

  @override
  String get searchHint => 'موضوع أو درس أو صفحة';

  @override
  String get searchNumbers => 'درس أو صفحة';

  @override
  String get nothingFound => 'لا نتائج.';

  @override
  String get searchHelp => 'جرّب رقم الدرس أو رقم الصفحة أو اسم الموضوع.';

  @override
  String get continueLearning => 'متابعة التعلم';

  @override
  String get nowPlaying => 'يُشغَّل الآن';

  @override
  String get otherStarted => 'كتب أخرى بدأتها';

  @override
  String get allKutub => 'كل الكتب';

  @override
  String get welcome => 'مرحبًا بك';

  @override
  String get welcomeHint => 'اضغط على الكتاب الذي تريد الاستماع إليه.';

  @override
  String get updateOffered => 'يتوفر إصدار جديد';

  @override
  String get updateNow => 'تحديث';

  @override
  String get updateDownloading => 'جارٍ تنزيل الإصدار الجديد';

  @override
  String get updateReady => 'الإصدار الجديد جاهز';

  @override
  String get updateRestart => 'إعادة التشغيل';

  @override
  String updateDaysLeft(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'بقي $n يومًا للتحديث',
      few: 'بقيت $n أيام للتحديث',
      two: 'بقي يومان للتحديث',
      one: 'بقي يوم واحد للتحديث',
    );
    return '$_temp0';
  }

  @override
  String get updateRequired => 'حدِّث التطبيق للمتابعة';

  @override
  String get updateKeeps => 'يبقى تقدمك ودروسك المنزَّلة كما هي.';

  @override
  String get whatsNew => 'ما الجديد؟';

  @override
  String get newSearch => 'ابحث في الكتب الطويلة بالموضوع أو الدرس أو الصفحة';

  @override
  String get newStarted => 'الكتب التي بدأتها تظهر في الصفحة الرئيسية';

  @override
  String get newUpdates => 'يخبرك التطبيق هنا عند صدور إصدار جديد';

  @override
  String get understood => 'حسنًا';
}
