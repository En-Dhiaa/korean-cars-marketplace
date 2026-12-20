# كوريانا | Koryana — Saudi Korean Cars Marketplace 🇸🇦

**Koryana (كوريانا) v2.1.0** is a standalone **Flutter** Korean car marketplace application built for **Saudi Arabia (`SA`, `SAR` ريال سعودي)** featuring **Direct ENCAR API Integration** and **Offline-First Local Phone Storage** — **no Supabase, no ASP.NET Core, and no custom backend server required**.

---

## Mobile App Architecture (`mobile/`)
- **Direct API Integration:** Connects straight over HTTPS to `https://api.encar-api.com/api` (`/cars`, `/car?id=...`, `/count`) with `x-api-key` injected at build time via `--dart-define=ENCAR_API_KEY=...` (never hardcoded in committed Git source files) and editable in **Profile -> Direct ENCAR API Settings**.
- **Quota-Safe 10-Minute Cache:** On-device caching (`SharedPreferences`), in-flight request deduplication, single retry on `HTTP 503`, `404 SOLD_OR_REMOVED` handling, and stale offline fallback when disconnected or at the `100/day` free limit.
- **100% Offline-First Phone Storage (Works Without Internet & Without Login):**
  - **Favorites** (full vehicle cards: title, SAR/KRW price, year, mileage, fuel, transmission, photos)
  - **Compare Cars** (up to 4 vehicles side-by-side)
  - **Search History & Saved Searches** (with local price-drop & saved-search alerts)
  - **Local Import Orders** (sent directly via pre-filled WhatsApp inquiry message)
- **Correct ENCAR Field Mapping (`EncarMapper`):**
  - `Price * 10,000` KRW → `SAR` (with live FX sync from `open.er-api.com`)
  - `FormYear` for model year vs `Year` (`YYYYMM`) for Korean first registration month
  - `en` / `de` blocks translated to clean Saudi Arabic
  - `Photos[]` sorted by `ordering`, deduplicated, prefixed with `https://ci.encar.com`

---

## Build Direct-API Release APK

```bash
cd mobile
flutter build apk --release --dart-define=ENCAR_API_KEY=<YOUR_ENCAR_API_KEY>
```

---

## Verification Status (`v2.1.0+3`)
- Live `encar-api.com` tests: **`HTTP 200`** on `/count` (`207,074` vehicles), `/cars`, and `/car?id=42893984`.
- `flutter analyze --no-fatal-infos`: **0 errors, 0 warnings**.
- `flutter test`: **16/16 passing** (including `EncarMapper` live schema test & offline `FavoritesRepository` persistence test).
- Security check: **0 plaintext `avg_free_` keys** in any committed repository file.
