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
  String pageN(int page) {
    return 'صفحة $page';
  }

  @override
  String get continueListening => 'متابعة الاستماع';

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
  String get systemLanguage => 'لغة الهاتف';

  @override
  String get appearance => 'المظهر';

  @override
  String get themeSystem => 'تلقائي';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeSepia => 'ورقي';

  @override
  String get themeDark => 'داكن';

  @override
  String megabytes(String mb) {
    return '$mb م.ب';
  }

  @override
  String storageUsed(String mb) {
    return 'التحميلات: $mb م.ب';
  }

  @override
  String lessonsInKitab(int n) {
    return 'الدروس: $n';
  }

  @override
  String get nowPlaying => 'قيد الاستماع';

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
  String get stepByStep => 'خطوة بخطوة';

  @override
  String get stepByStepHelp => 'تُفتح الدروس بالترتيب';

  @override
  String get dailyReminder => 'التذكير';

  @override
  String get notificationsOff =>
      'الإشعارات متوقفة لهذا التطبيق. فعّلها من إعدادات الهاتف.';

  @override
  String get reminderTitle => 'حان وقت درسك';

  @override
  String reminderNext(int n) {
    return 'الدرس $n في انتظارك';
  }

  @override
  String get upNext => 'الدرس التالي';

  @override
  String lockedTitle(int n) {
    return 'الدرس $n لم يُفتح بعد';
  }

  @override
  String get lockedBody => 'خطوة بخطوة مفعّلة: تُفتح الدروس بالترتيب.';

  @override
  String continueLessonN(int n) {
    return 'تابع الدرس $n';
  }

  @override
  String get finishThisFirst => 'يُفتح الدرس التالي بعد إتمام هذا الدرس';

  @override
  String get everyDay => 'كل يوم';

  @override
  String get changeInSettings => 'التغيير من الإعدادات';

  @override
  String get phoneStorage => 'الهاتف';

  @override
  String get memoryCard => 'بطاقة الذاكرة';

  @override
  String freeSpace(String gb) {
    return '$gb غ.ب متاحة';
  }
}
