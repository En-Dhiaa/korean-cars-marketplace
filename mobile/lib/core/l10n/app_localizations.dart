import 'package:flutter/widgets.dart';

class AppL10n {
  final Locale locale;
  const AppL10n(this.locale);

  bool get isAr => locale.languageCode == 'ar';

  static AppL10n of(BuildContext context) =>
      Localizations.of<AppL10n>(context, AppL10n) ?? const AppL10n(Locale('ar'));

  String get appName => isAr ? 'كوريا أوتو' : 'KoreaAuto';
  String get tagline => isAr
      ? 'سيارات كورية موثوقة للاستيراد إلى اليمن'
      : 'Trusted Korean Used Cars Imported to Yemen';

  // Navigation
  String get navHome => isAr ? 'الرئيسية' : 'Home';
  String get navCars => isAr ? 'السيارات' : 'Browse';
  String get navFavorites => isAr ? 'المفضلة' : 'Favorites';
  String get navRequests => isAr ? 'طلباتي' : 'Requests';
  String get navProfile => isAr ? 'حسابي' : 'Profile';

  // Home sections
  String get searchHint => isAr ? 'ابحث عن هيونداي، كيا، موديل...' : 'Search Hyundai, Kia, model...';
  String get featuredCars => isAr ? 'سيارات مميزة' : 'Featured Cars';
  String get latestCars => isAr ? 'أحدث السيارات' : 'Latest Listings';
  String get mostViewed => isAr ? 'الأكثر مشاهدة' : 'Most Viewed';
  String get specialOffers => isAr ? 'عروض وأسعار مميزة' : 'Special Offers';
  String get browseByBrand => isAr ? 'تصفح حسب الماركة' : 'Browse by Brand';
  String get recentlyAdded => isAr ? 'المضافة حديثاً' : 'Recently Added';
  String get viewAll => isAr ? 'عرض جميع السيارات' : 'View All Cars';

  // Actions
  String get retry => isAr ? 'إعادة المحاولة' : 'Retry';
  String get filters => isAr ? 'تصفية متقدمة' : 'Filters';
  String get applyFilters => isAr ? 'تطبيق الفلاتر' : 'Apply Filters';
  String get reset => isAr ? 'إعادة ضبط' : 'Reset';
  String get sort => isAr ? 'الفرز حسب' : 'Sort by';
  String get compare => isAr ? 'مقارنة' : 'Compare';
  String get requestCar => isAr ? 'طلب استيراد السيارة' : 'Request Import';
  String get whatsapp => isAr ? 'واتساب' : 'WhatsApp';
  String get chatSupport => isAr ? 'محادثة الإدارة' : 'Chat Support';
  String get viewOriginal => isAr ? 'رابط الإعلان الأصلي' : 'Original Listing';
  String get shareOrSend => isAr ? 'إرسال' : 'Send';
  String get save => isAr ? 'حفظ' : 'Save';
  String get cancel => isAr ? 'إلغاء' : 'Cancel';

  // Auth
  String get login => isAr ? 'تسجيل الدخول' : 'Sign In';
  String get register => isAr ? 'إنشاء حساب' : 'Create Account';
  String get logout => isAr ? 'تسجيل الخروج' : 'Sign Out';
  String get forgotPassword => isAr ? 'نسيت كلمة المرور؟' : 'Forgot Password?';
  String get fullName => isAr ? 'الاسم الكامل' : 'Full Name';
  String get email => isAr ? 'البريد الإلكتروني' : 'Email Address';
  String get phone => isAr ? 'رقم الهاتف (واتساب)' : 'Phone (WhatsApp)';
  String get password => isAr ? 'كلمة المرور' : 'Password';
  String get loginRequired => isAr ? 'سجّل الدخول للمتابعة' : 'Sign in to continue';

  // States
  String get emptyCars => isAr ? 'لا توجد سيارات مطابقة للبحث حالياً' : 'No cars match your filters right now';
  String get emptyFavorites => isAr ? 'قائمة المفضلة فارغة' : 'No favorite cars saved yet';
  String get emptyRequests => isAr ? 'لم تقم بطلب أي سيارة بعد' : 'You have not requested any cars yet';
  String get apiNotConfiguredTitle => isAr
      ? 'مزود بيانات ENCAR قيد التفعيل'
      : 'ENCAR API Provider Not Configured';
  String get apiNotConfiguredBody => isAr
      ? 'لم يتم ربط مفتاح API المجاني من encar-api.com على الخادم بعد. لا نعرض بيانات وهمية بدلاً من الإعلانات الحقيقية. فعّل المفتاح في لوحة التحكم الإدارية وستظهر السيارات الحية مباشرة.'
      : 'The server does not have an ENCAR API key configured yet. Real listings are never replaced with mock data. Add a free key in Admin Settings to load live Korean inventory.';
  String get soldOrRemoved => isAr
      ? 'تم بيع هذه السيارة أو إزالتها من المصدر الأصلي'
      : 'This vehicle has been sold or removed from the original listing';

  // Specs
  String get year => isAr ? 'سنة الصنع' : 'Year';
  String get mileage => isAr ? 'المسافة' : 'Mileage';
  String get fuel => isAr ? 'الوقود' : 'Fuel';
  String get transmission => isAr ? 'ناقل الحركة' : 'Transmission';
  String get engine => isAr ? 'المحرك' : 'Engine';
  String get color => isAr ? 'اللون' : 'Color';
  String get drivetrain => isAr ? 'الدفع' : 'Drivetrain';
  String get bodyType => isAr ? 'نوع السيارة' : 'Body Type';
  String get seats => isAr ? 'المقاعد' : 'Seats';
  String get region => isAr ? 'المنطقة في كوريا' : 'Location (Korea)';
  String get listingId => isAr ? 'رقم الإعلان' : 'Listing ID';
  String get inspectionReport => isAr ? 'تقرير الفحص والتأمين' : 'Inspection & Insurance';
  String get approxNote => isAr
      ? 'السعر المحوّل تقريبي ولا يشمل الشحن أو الجمارك حتى يصدر عرض السعر من الإدارة.'
      : 'Converted price is approximate and excludes shipping/customs until confirmed by admin quote.';

  // Settings
  String get settings => isAr ? 'الإعدادات' : 'Settings';
  String get language => isAr ? 'اللغة' : 'Language';
  String get darkMode => isAr ? 'الوضع الليلي' : 'Dark Mode';
  String get currency => isAr ? 'عملة العرض' : 'Display Currency';
  String get notifications => isAr ? 'الإشعارات' : 'Notifications';
  String get privacyPolicy => isAr ? 'سياسة الخصوصية' : 'Privacy Policy';
  String get termsOfUse => isAr ? 'شروط الاستخدام' : 'Terms of Use';
  String get aboutApp => isAr ? 'حول التطبيق' : 'About App';
  String get serverUrl => isAr ? 'رابط الخادم API' : 'Backend Server URL';

  String statusLabel(String status) {
    switch (status) {
      case 'New':
        return isAr ? 'جديد' : 'New';
      case 'InReview':
        return isAr ? 'قيد المراجعة' : 'In Review';
      case 'Contacted':
        return isAr ? 'تم التواصل' : 'Contacted';
      case 'Quoted':
        return isAr ? 'عرض سعر مقدم' : 'Quoted';
      case 'Completed':
        return isAr ? 'مكتمل' : 'Completed';
      case 'Cancelled':
        return isAr ? 'ملغي' : 'Cancelled';
      default:
        return status;
    }
  }
}

class AppL10nDelegate extends LocalizationsDelegate<AppL10n> {
  const AppL10nDelegate();

  @override
  bool isSupported(Locale locale) => ['ar', 'en'].contains(locale.languageCode);

  @override
  Future<AppL10n> load(Locale locale) async => AppL10n(locale);

  @override
  bool shouldReload(covariant LocalizationsDelegate<AppL10n> old) => false;
}
