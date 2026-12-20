import 'package:flutter/widgets.dart';

class AppL10n {
  final Locale locale;
  const AppL10n(this.locale);

  bool get isAr => locale.languageCode == 'ar';

  static AppL10n of(BuildContext context) =>
      Localizations.of<AppL10n>(context, AppL10n) ?? const AppL10n(Locale('ar'));

  String get appName => isAr ? 'كوريانا' : 'Koryana';
  String get tagline => isAr
      ? 'منصتك الفاخرة لاستيراد السيارات الكورية إلى المملكة العربية السعودية 🇸🇦'
      : 'Premium Korean Cars Marketplace & Import Platform for Saudi Arabia 🇸🇦';

  // Floating 5-Tab Navigation
  String get navHome => isAr ? 'الرئيسية' : 'Home';
  String get navCars => isAr ? 'استكشف' : 'Explore';
  String get navFavorites => isAr ? 'المفضلة' : 'Favorites';
  String get navRequests => isAr ? 'طلباتي' : 'Orders';
  String get navProfile => isAr ? 'حسابي' : 'Profile';

  // Home sections
  String get searchHint =>
      isAr ? 'ابحث عن هيونداي، كيا، جينيسيس، موديل...' : 'Search Hyundai, Kia, Genesis, model...';
  String get heroCars => isAr ? 'مختارات كوريانا النخبة' : 'Koryana Hero Selection';
  String get localShowroom => isAr ? 'المعرض السعودي المحلي 🇸🇦' : 'Local Saudi Showroom 🇸🇦';
  String get featuredCars => isAr ? 'سيارات مميزة' : 'Featured Cars';
  String get latestCars => isAr ? 'أحدث السيارات الكورية' : 'Latest Korean Listings';
  String get recommendedCars => isAr ? 'مقترحة لك' : 'Recommended Cars';
  String get mostViewed => isAr ? 'الأكثر مشاهدة' : 'Most Viewed';
  String get specialOffers => isAr ? 'عروض وتخفيضات الأسعار' : 'Special Offers & Price Drops';
  String get browseByBrand => isAr ? 'تصفح حسب الماركة' : 'Browse by Brand';
  String get recentlyAdded => isAr ? 'المضافة حديثاً' : 'Recently Added';
  String get viewAll => isAr ? 'استكشف جميع السيارات' : 'Explore All Cars';

  // Actions
  String get retry => isAr ? 'إعادة المحاولة' : 'Retry';
  String get filters => isAr ? 'الفلاتر المتقدمة' : 'Advanced Filters';
  String get applyFilters => isAr ? 'تطبيق الفلاتر' : 'Apply Filters';
  String get reset => isAr ? 'إعادة ضبط' : 'Reset';
  String get sort => isAr ? 'الفرز حسب' : 'Sort by';
  String get compare => isAr ? 'مقارنة السيارات' : 'Compare Cars';
  String get saveSearch => isAr ? 'حفظ البحث وتفعيل التنبيه' : 'Save Search & Alert';
  String get savedSearches => isAr ? 'عمليات البحث المحفوظة' : 'Saved Searches';
  String get requestCar => isAr ? 'طلب استيراد للسعودية' : 'Request Saudi Import';
  String get whatsapp => isAr ? 'واتساب' : 'WhatsApp';
  String get chatSupport => isAr ? 'محادثة مستشار الاستيراد' : 'Import Advisor Chat';
  String get viewOriginal => isAr ? 'الإعلان الأصلي في ENCAR' : 'Original ENCAR Listing';
  String get shareCar => isAr ? 'مشاركة السيارة' : 'Share Vehicle';
  String get shareOrSend => isAr ? 'إرسال الطلب' : 'Submit Order';
  String get save => isAr ? 'حفظ' : 'Save';
  String get cancel => isAr ? 'إلغاء' : 'Cancel';

  // Auth & Google Identity
  String get login => isAr ? 'تسجيل الدخول' : 'Sign In';
  String get continueWithGoogle =>
      isAr ? 'المتابعة باستخدام حساب Google' : 'Continue with Google';
  String get register => isAr ? 'إنشاء حساب جديد' : 'Create Account';
  String get logout => isAr ? 'تسجيل الخروج' : 'Sign Out';
  String get deleteAccount => isAr ? 'حذف الحساب نهائياً' : 'Delete Account';
  String get forgotPassword => isAr ? 'نسيت كلمة المرور؟' : 'Forgot Password?';
  String get fullName => isAr ? 'الاسم الكامل' : 'Full Name';
  String get email => isAr ? 'البريد الإلكتروني' : 'Email Address';
  String get phone => isAr ? 'رقم الجوال السعودي (05XXXXXXXX)' : 'Saudi Mobile (+9665XXXXXXXX)';
  String get password => isAr ? 'كلمة المرور' : 'Password';
  String get loginRequired => isAr ? 'سجّل الدخول للمتابعة وحفظ بياناتك' : 'Sign in to continue';

  // States
  String get emptyCars =>
      isAr ? 'لا توجد سيارات مطابقة للفلاتر المحددة حالياً' : 'No vehicles match your filters';
  String get emptyFavorites =>
      isAr ? 'قائمة المفضلة فارغة — احفظ سياراتك لمقارنتها ومتابعة أسعارها' : 'No favorite cars saved yet';
  String get emptyRequests =>
      isAr ? 'لا توجد طلبات استيراد حتى الآن' : 'You have no import orders yet';
  String get apiNotConfiguredTitle =>
      isAr ? 'الاتصال السحابي بانتظار التفعيل' : 'Cloud Connection Pending';
  String get apiNotConfiguredBody => isAr
      ? 'تأكد من ضبط رابط مشروع Supabase ومفتاح ENCAR_API_KEY في Supabase Edge Function Secrets لتحميل الإعلانات الكورية الحية مباشرة دون أي بيانات وهمية.'
      : 'Ensure your Supabase project URL and ENCAR_API_KEY Edge Function Secret are configured to load live Korean inventory (zero mock data).';
  String get soldOrRemoved => isAr
      ? 'تم بيع هذه السيارة أو إزالتها من السوق الكوري (SOLD_OR_REMOVED)'
      : 'This vehicle has been sold or removed from ENCAR (SOLD_OR_REMOVED)';

  // Specs & Saudi Pricing
  String get year => isAr ? 'سنة الصنع' : 'Model Year';
  String get firstRegistration => isAr ? 'تاريخ التسجيل الكوري' : 'Korean Registration';
  String get mileage => isAr ? 'الممشى' : 'Mileage';
  String get fuel => isAr ? 'الوقود' : 'Fuel';
  String get transmission => isAr ? 'ناقل الحركة' : 'Transmission';
  String get engine => isAr ? 'سعة المحرك' : 'Engine';
  String get color => isAr ? 'اللون الخارجي' : 'Exterior Color';
  String get interiorColor => isAr ? 'اللون الداخلي' : 'Interior Color';
  String get drivetrain => isAr ? 'نظام الدفع' : 'Drivetrain';
  String get bodyType => isAr ? 'فئة الهيكل' : 'Body Type';
  String get seats => isAr ? 'عدد المقاعد' : 'Seats';
  String get region => isAr ? 'الموقع في كوريا' : 'Location (Korea)';
  String get listingId => isAr ? 'رقم الإعلان' : 'Listing ID';
  String get inspectionReport =>
      isAr ? 'تقرير الفحص الفني وسجل التأمين الكوري' : 'Inspection & Korean Insurance History';
  String get importCalculatorTitle =>
      isAr ? 'حاسبة تكلفة الاستيراد التقديرية إلى السعودية 🇸🇦' : 'Saudi Import Landed Cost Calculator 🇸🇦';
  String get approxNote => isAr
      ? 'السعر بالريال السعودي محسوب وفق سعر الصرف الموثق وقابل للتحديث.'
      : 'SAR price converted using the documented KRW/SAR exchange rate.';

  // Settings
  String get settings => isAr ? 'الإعدادات' : 'Settings';
  String get language => isAr ? 'اللغة' : 'Language';
  String get darkMode => isAr ? 'المظهر الداكن الفاخر' : 'Luxury Dark Mode';
  String get currency => isAr ? 'عملة العرض' : 'Display Currency';
  String get notifications => isAr ? 'مركز الإشعارات والتنبيهات' : 'Notifications & Smart Alerts';
  String get privacyPolicy => isAr ? 'سياسة الخصوصية' : 'Privacy Policy';
  String get termsOfUse => isAr ? 'شروط الاستخدام والاستيراد' : 'Terms of Use & Import';
  String get aboutApp => isAr ? 'حول منصة كوريانا' : 'About Koryana';
  String get serverUrl => isAr ? 'إعداد اتصال Supabase السحابي' : 'Supabase Cloud Endpoint';
  String get diagnosticsTitle => isAr ? 'لوحة تشخيص النظام والـ API' : 'System & API Diagnostics';

  static const List<(String code, String ar, String en)> saudiOrderStages = [
    ('new', 'طلب جديد', 'New Order'),
    ('in_review', 'مراجعة الطلب', 'In Review'),
    ('vehicle_confirmed', 'تأكيد السيارة في كوريا', 'Vehicle Confirmed'),
    ('quoted', 'إصدار عرض السعر بالريال', 'Price Quoted (SAR)'),
    ('customer_approved', 'موافقة العميل', 'Customer Approved'),
    ('purchase_confirmed', 'تأكيد الشراء', 'Purchase Confirmed'),
    ('shipped_from_korea', 'الشحن من كوريا', 'Shipped from Korea'),
    ('customs_clearance', 'التخليص الجمركي', 'Customs Clearance'),
    ('arrived_in_saudi', 'الوصول إلى السعودية', 'Arrived in Saudi Arabia'),
    ('delivered', 'تم التسليم', 'Delivered'),
    ('cancelled', 'ملغي', 'Cancelled'),
  ];

  String statusLabel(String status) {
    final lower = status.trim().toLowerCase();
    for (final st in saudiOrderStages) {
      if (st.$1 == lower) return isAr ? st.$2 : st.$3;
    }
    return status;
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
