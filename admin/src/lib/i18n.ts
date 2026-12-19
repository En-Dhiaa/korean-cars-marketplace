export type Lang = 'ar' | 'en';

export const STATUS_LABELS: Record<string, { ar: string; en: string; color: string }> = {
  New: { ar: 'جديد', en: 'New', color: 'bg-blue-100 text-blue-700 dark:bg-blue-900/40 dark:text-blue-300' },
  InReview: { ar: 'قيد المراجعة', en: 'In Review', color: 'bg-amber-100 text-amber-700 dark:bg-amber-900/40 dark:text-amber-300' },
  Contacted: { ar: 'تم التواصل', en: 'Contacted', color: 'bg-purple-100 text-purple-700 dark:bg-purple-900/40 dark:text-purple-300' },
  Quoted: { ar: 'عرض سعر مقدم', en: 'Quoted', color: 'bg-indigo-100 text-indigo-700 dark:bg-indigo-900/40 dark:text-indigo-300' },
  Completed: { ar: 'مكتمل', en: 'Completed', color: 'bg-emerald-100 text-emerald-700 dark:bg-emerald-900/40 dark:text-emerald-300' },
  Cancelled: { ar: 'ملغي', en: 'Cancelled', color: 'bg-rose-100 text-rose-700 dark:bg-rose-900/40 dark:text-rose-300' }
};

export const dict = {
  ar: {
    brand: 'كوريا أوتو',
    adminPanel: 'لوحة التحكم الإدارية',
    dashboard: 'الرئيسية',
    cars: 'إدارة السيارات',
    orders: 'إدارة الطلبات',
    users: 'المستخدمون',
    chat: 'المحادثات المباشرة',
    settings: 'إعدادات التطبيق',
    logout: 'تسجيل الخروج',
    login: 'تسجيل الدخول',
    email: 'البريد الإلكتروني',
    password: 'كلمة المرور',
    apiNotConfigured: 'مفتاح ENCAR API غير مُفعّل بعد على الخادم',
    apiConfigureHint: 'احصل على مفتاح مجاني من encar-api.com ثم أدخله في إعدادات التطبيق.',
    goSettings: 'الذهاب للإعدادات',
    loading: 'جاري التحميل...',
    save: 'حفظ التغييرات',
    saved: 'تم الحفظ بنجاح',
    search: 'بحث...',
    featured: 'مميزة',
    suggested: 'مقترحة',
    hidden: 'مخفية',
    noData: 'لا توجد بيانات بعد'
  },
  en: {
    brand: 'KoreaAuto',
    adminPanel: 'Admin Dashboard',
    dashboard: 'Dashboard',
    cars: 'Car Management',
    orders: 'Orders',
    users: 'Users',
    chat: 'Live Chat',
    settings: 'App Settings',
    logout: 'Sign Out',
    login: 'Sign In',
    email: 'Email Address',
    password: 'Password',
    apiNotConfigured: 'ENCAR API key is not configured on the server yet',
    apiConfigureHint: 'Obtain a free key from encar-api.com and add it under App Settings.',
    goSettings: 'Go to Settings',
    loading: 'Loading...',
    save: 'Save Changes',
    saved: 'Saved successfully',
    search: 'Search...',
    featured: 'Featured',
    suggested: 'Suggested',
    hidden: 'Hidden',
    noData: 'No data yet'
  }
};
