# APK Build Report — KoreaAuto | كوريا أوتو

> **تاريخ البناء:** 2026-12-19  
> **الحالة:** ✅ **نجح بناء Release APK بالكامل (Exit Code 0)**

---

## 1. بيانات الحزمة (Release Artifact)

| البند | القيمة الفعلية |
|---|---|
| اسم التطبيق | `كوريا أوتو` (`KoreaAuto`) |
| Android Application ID | `com.koreanmarketplace.koreaauto` |
| الإصدار | `1.0.0` (`versionCode = 1`) |
| `minSdk` / `targetSdk` | `23` / `flutter.targetSdkVersion` (Android SDK 36.0.0) |
| الملف الناتج | `Release/app-release.apk` |
| الحجم | `62,873,447` بايت (`59.96 MB`) |
| بصمة SHA-256 | `F780F9AF1DFB1A96E303A8A8D7EF14031A0017130AACDB10E1A12788F90E337D` |
| رمز الخادم الافتراضي | `--dart-define=API_BASE_URL=http://10.0.2.2:5080` (قابل للتغيير من داخل التطبيق: **حسابي ← رابط الخادم API**) |
| Flutter / Dart | Flutter `3.50.1` / Dart `3.14.0` |
| Gradle / JDK | `gradle-9.5.0-bin` / OpenJDK `21.0.13.1` |
| تقليص الخطوط (Tree-shaking) | `MaterialIcons`: انخفض بنسبة `99.4%` (`1,645,184` → `9,968` bytes)؛ `CupertinoIcons`: انخفض بنسبة `99.7%` |
| فحص الأمان داخل APK | ✅ **نظيف (0 مفاتيح API مضمّنة)** |

---

## 2. الأيقونة وشاشة البداية والأذونات

- **الأيقونة التكيفية (Adaptive Icon):** Vector XML احترافي باللون الأزرق الكحلي الداكن (`#0B132B` / `#1E3A8A`) وشعار سيارة ذهبي (`#F59E0B`) في `res/mipmap-anydpi-v26/ic_launcher.xml`.
- **شاشة البداية الأصلية (Native Launch Screen):** خلفية `#0B132B` مع الشعار الذهبي في المركز في `res/drawable/launch_background.xml`.
- **الأذونات المطلوبة فقط:**
  - `android.permission.INTERNET`
  - `android.permission.ACCESS_NETWORK_STATE`
- **Queries (Android 11+):** فتح روابط `https`، واتساب (`whatsapp`)، ومعالجة النصوص.
- **Network Security Config:** يفرض `HTTPS` عالمياً (`cleartextTrafficPermitted="false"`) ويسمح بـ `HTTP` فقط لمضيفات التطوير المحلية (`10.0.2.2`, `localhost`, `127.0.0.1`).

---

## 3. التوقيع (Signing) — ملاحظة هامة

- تم إعداد دعم التوقيع الإنتاجي عبر ملف `mobile/android/key.properties` (مستثنى من Git) داخل `build.gradle.kts`.
- نظراً لعدم توفر ملف Upload Keystore الخاص بصاحب المشروع، تم بناء هذا الإصدار بتوقيع **debug** ليصبح **قابلاً للتثبيت المباشر والاختبار**.
- **قبل النشر على Google Play:** أنشئ ملف keystore خاصاً بك وأضف `mobile/android/key.properties` ثم أعد تشغيل:
  ```powershell
  flutter build apk --release --dart-define=API_BASE_URL=https://YOUR_PRODUCTION_API
  ```

---

## 4. ملاحظات بيئة البناء والاختبار على الأجهزة

- كان القرص `C:` شبه ممتلئ (`1.79 GB` متاحة)، فتم توجيه `TEMP` و`TMP` ومجلد `mobile/build` عبر Junction إلى `D:\koreaauto-build-cache` (`67.65 GB` متاحة) دون حذف أي ملفات للمستخدم، مع الاستفادة من `gradle-9.5.0-bin` المخزن محلياً.
- **حالة التثبيت على جهاز/محاكي Android:** أظهر `adb devices` عدم وجود أي جهاز حقيقي متصل أو محاكي AVD مثبّت في هذه البيئة حالياً؛ لذلك تم توثيق عدم تنفيذ التثبيت الفعلي على جهاز Android، ويُنصح بتثبيت `Release/app-release.apk` مباشرة على هاتف Android واختباره مقابل الخادم الحي (`adb install Release/app-release.apk`).
