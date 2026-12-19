# API Research & Live Integration Report — Korean Cars Marketplace (KoreaAuto / كوريا أوتو)

> **تاريخ التحقق:** 2026-12-19  
> **الحالة:** ✅ **متصل ويعمل فعلياً ببيانات حية من `encar-api.com`!**  
> **المفتاح:** مُفعّل محلياً في `backend/src/KoreaAuto.Api/appsettings.Local.json` (مستثنى من Git عبر `.gitignore` — **غير موجود في GitHub ولا في APK**). القيمة المقنّعة للتوثيق فقط: `avg_free_••••4vC`.

---

## 1. فحص الموقع الرسمي ENCAR (`https://www.encar.com/`)

- **حالة الموقع:** `HTTP 200 OK` (`114,543` بايت).
- **API رسمي عام:** غير متاح. لا يوفر Encar.com بوابة مطورين عامة أو Self-Serve API.
- **خادم الصور CDN:** `https://ci.encar.com` — تم اختباره مباشرة وأرجع `HTTP 200 OK` (`image/webp`).
- **شروط الوصول:** يُحظر الكشط الآلي غير المصرح به (Web Scraping). لذا يعتمد المشروع على مزود API مستقل وموثق.

---

## 2. مقارنة مزودي API المستقلين

| المزود | الموقع | الخطة المجانية | الحدود | الحداثة | التوصية |
|---|---|---|---|---|---|
| **Encar API (المعتمد والنشط)** | https://www.encar-api.com/ | **€0 / مجانية** (صالحة 30 يوماً حتى `2027-01-18` قابلة للتجديد بالمراسلة) | **100 طلب/يوم** (تُعاد الساعة 00:00 UTC)، حتى **500 سيارة/طلب** | **مباشرة حية (Live)** | **✅ الخيار الرئيسي النشط** |
| **encardata.com (احتياطي مدمج)** | https://encardata.com/ | €0 / للأبد | 500 طلب/يوم، 10/دقيقة | إعلانات أقدم من 7 أيام فقط | ✅ مدمج كـ Adapter بديل `EncarDataProvider` |
| **MotorFeed** | https://motor-feed.com/ | Demo مجاني | 100 توكن/شهر | حية | خيار ثانوي |
| **Rinevo** | https://rinevoapi.com/ | تجربة 7 أيام فقط | 500 طلب/يوم | حية | غير مناسب كخطة مجانية دائمة |
| **encarapi.com** | https://encarapi.com/ | لا توجد مجانية | تجربة 5 أيام €9.99 | حية | مدفوع |
| **Apify Actors** | https://apify.com/ | رصيد تجريبي محدود | ~$5 لكل 1,000 سجل | حسب التشغيل | يعتمد على Scrapers مجتمعية |

---

## 3. بيانات الاشتراك الفعلي — **Encar API (`https://www.encar-api.com/`)**

- **Base URL:** `https://api.encar-api.com/api`
- **المصادقة:** ترويسة `x-api-key` (في الخادم الخلفي ASP.NET Core فقط).
- **الحد اليومي:** `100` طلب/يوم (`X-RateLimit-Limit: 100`) — تُعاد الساعة `00:00 UTC`.
- **تاريخ انتهاء المفتاح المجاني الحالي:** **`2027-01-18`** (30 يوماً — يُجدَّد مجاناً بمراسلة المزود عبر البريد أو واتساب الدعم قبل الانتهاء).
- **المتبقي بعد اختبارات التحقق الحية:** **`95 / 100` طلب**!
- **سياسة التخزين المؤقت المسموح بها:** إعادة استخدام الاستجابة المتطابقة على الخادم لمدة **حتى 10 دقائق** (تم ضبط `SearchCacheMinutes = 10` و`DetailCacheMinutes = 10` و`CountCacheMinutes = 10` في `DbSeeder.cs`). لا توجد مهام Cron أو Polling آلي تستهلك الحصة.

### نقاط النهاية المختبرة فعلياً
1. `GET /api/count` — عدد الإعلانات الكلي (`{"total": 210339}`).
2. `GET /api/cars?...` — البحث والتصفية والفرز والترقيم (`total`, `page`, `count`, `results[]`).
3. `GET /api/car?id={id}` — التفاصيل الكاملة + فحص التوفر الحي (`404 SOLD_OR_REMOVED` عند البيع).

---

## 4. نتائج اختبارات الاتصال الحية الحقيقية (2026-12-19)

| # | الاختبار | HTTP | الحصة المتبقية | النتيجة الفعلية |
|---|---|---|---|---|
| 1 | `GET https://api.encar-api.com/api/count` | `200 OK` | `99/100` | `{"total": 210339}` سيارة حية |
| 2 | `GET /api/cars?manufacturer=Hyundai&count=3` | `200 OK` | `98/100` | `34,609` سيارة هيونداي (`Ioniq 5`, `Grand Starex`, `Sonata DN8`) |
| 3 | `GET /api/car?id=43147978` | `200 OK` | `97/100` | تفاصيل كاملة + صور + 41 ميزة مترجمة + فحص + سجل حوادث + VIN |
| 4 | عبر خادمنا: `GET /api/cars?manufacturer=Kia&fuel=hybrid&count=5&sort=priceAsc` | `200 OK` | `96/100` | `3,807` كيا هايبرد — **`fromCache: false`** |
| 5 | إعادة نفس الاستعلام عبر خادمنا | `200 OK` | **`96/100` (0 استهلاك!)** | **`fromCache: true`** |
| 6 | عبر خادمنا: `GET /api/cars/43147978` | `200 OK` | `95/100` | `Hyundai Ioniq 5 Long Range Exclusive`, `₩28,300,000` (`$20,376`), `36` صورة بدون تكرار، `41` خياراً، `5` مقاعد، `White`, `Busan`, `accidentFree: true`, رابط واتساب ديناميكي `https://wa.me/...` |
| 7 | `HEAD https://ci.encar.com/carpicture06/pic4266/42662220_001.jpg?...` | `200 OK` | — | `image/webp`, `20,764` bytes |

---

## 5. نماذج الاستجابات الحقيقية المختصرة (من الخادم الحي)

### استجابة `GET /api/cars?manufacturer=Kia&fuel=hybrid&count=5&sort=priceAsc` عبر خادم `KoreaAuto.Api`:
```json
{
  "total": 3807,
  "returned": 5,
  "fromCache": false,
  "remainingDailyQuota": 96,
  "results": [
    {
      "id": "42923753",
      "title": "Kia K5 Hybrid Luxury",
      "year": 2013,
      "priceKrw": 2350000,
      "priceUsd": 1692,
      "priceEur": 1574,
      "mileageKm": 169733,
      "fuelType": "Gasoline Hybrid",
      "region": "Daegu",
      "thumbnailUrl": "https://ci.encar.com/carpicture02/pic4292/42923753_001.jpg"
    },
    {
      "id": "41803012",
      "title": "Kia Forte 1.6 Hybrid LPI HEV Base",
      "year": 2011,
      "priceKrw": 2400000,
      "priceUsd": 1728,
      "priceEur": 1608,
      "mileageKm": 158000,
      "fuelType": "LPG Hybrid",
      "region": "Jeonbuk",
      "thumbnailUrl": "https://ci.encar.com/carpicture10/pic4180/41803012_001.jpg"
    }
  ]
}
```

### الحقول الفعلية المكتشفة في `/car?id=43147978` (والتي تم تحديث `EncarApiProvider.cs` لقراءتها بدقة):
- `en.title`, `en.manufacturer`, `en.modelGroup`, `en.model`, `en.badge`, `en.badgeDetail`, `en.fuelType`, `en.region`, `en.color`, `en.transmission`, `en.body`, `en.seatColor`, `en.sellType`.
- `Price`: بوحدة `10,000 KRW` (`2830` → `28,300,000 KRW`).
- `Year`: بصيغة `YYYYMM` (`202108`) و`FormYear`: `"2022"`.
- `Photos[]`: مصفوفة كائنات `{ "location": "/carpicture04/..." }` مع إزالة التكرار تلقائياً.
- `options[]` في الجذر: `{ "code", "name", "nameDe", "nameEn" }`.
- `inspection`: `{ "accident": false, "simpleRepair": false }`.
- `history`: `ownAccidents`, `ownAccidentCost`, `otherAccidents`, `otherAccidentCost`, `ownerChanges`, `totalLoss`, `floodTotalLoss`, `theft`, `usedAsRental`, `usedCommercially`, `firstRegistration`.
- `liens`: `seizures`, `pledges`.
- `details`: `seats`, `vin`, `engineCode`, `newPrice`, `warranty`, `seatColor`.
- `available: true`, `status: "available"`, `postedAt`.

---

## 6. القيود والملاحظات المهمة
1. **انتهاء المفتاح المجاني:** ينتهي بتاريخ `2027-01-18` (يجب تجديده مجاناً أو الترقية لخطة Pro €49/شهر بموافقة صاحب المشروع قبل زيادة الزيارات).
2. **حد 100 طلب/يوم:** يحمي النظام الحصة بكاش خادم لمدة 10 دقائق وعدم تنفيذ أي Cron/Polling آلي.
3. **إخفاء المفاتيح:** تم التحقق عبر `git check-ignore -v` أن `appsettings.Local.json` مستثنى من Git.
4. **تحويل العملات:** يتم حساب `USD`/`EUR`/`YER` تقريبياً انطلاقاً من `KRW` الحقيقي وفق أسعار صرف قابلة للتعديل من لوحة التحكم، مع تنويه واضح بأنها لا تشمل الشحن والجمارك.
5. **إشعارات الدفع (FCM):** تتطلب لاحقاً ربط مشروع Firebase؛ الإشعارات اللحظية داخل المحادثة تعمل حالياً عبر SignalR.
