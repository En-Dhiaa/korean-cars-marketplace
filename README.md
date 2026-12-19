# KoreaAuto | كوريا أوتو — Korean Cars Marketplace (Yemen)

منصة متكاملة لاستعراض السيارات الكورية المستعملة وطلب استيرادها إلى اليمن، مبنية ببنية **Clean Architecture** على ثلاث طبقات:

1. **تطبيق Android (Flutter / Dart):** `mobile/` — `BLoC/Cubit`, `GetIt`, `Equatable`, `Dio`, `GoRouter`, `Cached Network Image`, `Secure Storage`, `SignalR`, العربية RTL افتراضياً + الإنجليزية LTR، الوضع الليلي والنهاري، خط Cairo.
2. **الخادم الخلفي (ASP.NET Core 8 Web API):** `backend/` — `Clean Architecture`, `Entity Framework Core` (يدعم **PostgreSQL / Supabase** و**SQLite**), `JWT`, `RBAC` (`Customer`/`Staff`/`Admin`), `SignalR` للمحادثات المباشرة، `Rate Limiting`، طبقة مزود بيانات مستقلة `ICarDataProvider` (`EncarApiProvider` + `EncarDataProvider`)، كاش متعدد المستويات لحماية حصة الخطة المجانية (100 طلب/يوم).
3. **لوحة التحكم الإدارية (Next.js 14 Responsive):** `admin/` — العربية RTL والإنجليزية LTR، الوضع الليلي/النهاري، إحصائيات ورسوم بيانية، تنسيق السيارات المميزة/المقترحة/المخفية، إدارة الطلبات والمستخدمين والمحادثات الفورية وإعدادات التطبيق (واتساب، العملات، مزود API، الكاش).

---

## حالة مزود بيانات ENCAR (خطوة تفعيل واحدة)

انظر التقرير الكامل في **[API_RESEARCH_REPORT.md](./API_RESEARCH_REPORT.md)**.

- لا يقدّم `encar.com` واجهة API عامة رسمية.
- المزود الأساسي المختار: **`https://www.encar-api.com/`** (خطة مجانية **€0 للأبد**، **100 طلب/يوم**، بيانات حية من Encar، جميع الحقول والنقاط، فحص توفر لحظي `404 SOLD_OR_REMOVED`).
- المزود الاحتياطي المدمج: **`https://encardata.com/`** (خطة مجانية **500 طلب/يوم**، إعلانات أقدم من 7 أيام).
- **للتفعيل:** افتح `https://www.encar-api.com/#contact` (أو `/free`)، أدخل بريدك الإلكتروني واستلم مفتاح `avg_free_...`، ثم أضفه في الخادم الخلفي عبر متغير البيئة `CarProvider__EncarApiKey` أو في `backend/src/KoreaAuto.Api/appsettings.Local.json` أو من شاشة **إعدادات التطبيق** داخل لوحة التحكم الإدارية.
- **ممنوع:** لا تُضَمَّن أي مفاتيح API داخل تطبيق Android APK أو داخل GitHub.

---

## التشغيل السريع محلياً

### 1. الخادم الخلفي (`backend/`)
انسخ `.env.example` واضبط المتغيرات (على الأقل `Jwt__Secret` و`SeedAdmin__Email` و`SeedAdmin__Password`):

```powershell
cd backend
# للتشغيل المحلي بالاعتماد على الحزم المخزنة محلياً:
dotnet restore KoreaAuto.sln --source "$env:USERPROFILE\.nuget\packages" --ignore-failed-sources
dotnet run --project src/KoreaAuto.Api --urls http://0.0.0.0:5080
```
- واجهة Swagger (في بيئة التطوير): `http://localhost:5080/swagger`
- فحص الصحة: `http://localhost:5080/health`
- للتبديل إلى **PostgreSQL / Supabase**: اضبط `Database__Provider=PostgreSQL` و`ConnectionStrings__DefaultConnection`.

### 2. لوحة التحكم الإدارية (`admin/`)
```powershell
cd admin
copy .env.example .env.local
npm install
npm run dev
# http://localhost:3000
```

### 3. تطبيق Android (`mobile/`)
```powershell
cd mobile
flutter pub get
flutter build apk --release --dart-define=API_BASE_URL=https://YOUR_API_HOST
```
> داخل إعدادات التطبيق (**حسابي ← رابط الخادم API**) يمكن أيضاً تعديل رابط الخادم للاختبار على جهاز Android حقيقي.

---

## الأمان
- جميع مفاتيح API و`Jwt:Secret` وبيانات الاتصال تُدار على الخادم فقط ومستثناة عبر `.gitignore`.
- كلمات المرور تُشفَّر باستخدام `PasswordHasher` (PBKDF2).
- نقاط الإدارة محمية بصلاحيات `Admin`/`Staff` مع Rate Limiting وترويسات أمان HTTP.
- Android `networkSecurityConfig` يفرض HTTPS عالمياً ويسمح بالـ HTTP فقط للمحاكي المحلي (`10.0.2.2`, `localhost`, `127.0.0.1`).

---

## الاختبارات والتقارير
- [API_RESEARCH_REPORT.md](./API_RESEARCH_REPORT.md)
- [APK_BUILD_REPORT.md](./APK_BUILD_REPORT.md)
- [FINAL_QA_REPORT.md](./FINAL_QA_REPORT.md)
- [FINAL_DELIVERY_REPORT.md](./FINAL_DELIVERY_REPORT.md)
