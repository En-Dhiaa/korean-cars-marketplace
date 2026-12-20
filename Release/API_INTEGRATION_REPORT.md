# API Integration Report — ENCAR Provider & Supabase Edge Functions

## 1. Architecture Overview
All vehicle catalog communication flows through a modular provider abstraction (`ICarDataProvider` -> `EncarApiProvider`) inside the **Supabase Edge Function** [`supabase/functions/encar-catalog/`](supabase/functions/encar-catalog/index.ts):

```
Flutter Mobile (Android/iOS) / Flutter Web Admin
   │  HTTPS (Public Supabase URL + RLS JWT)
   ▼
Supabase Edge Function: /functions/v1/encar-catalog
   ├── 10-Minute PostgreSQL Cache (public.api_cache_entries)
   ├── In-Flight Concurrent Request Deduplicator (Map<cacheKey, Promise>)
   ├── Quota Telemetry Logger (public.provider_quota_logs — X-RateLimit-Remaining)
   ├── Passive Smart Alerts Evaluator (Saved Searches + Favorite Price Drops)
   └── EncarApiProvider (x-api-key from Supabase Edge Function Secret)
          │
          ▼
   https://api.encar-api.com/api  +  https://ci.encar.com
```

---

## 2. Exact Field Mapping & Silent-Bug Protections
Every provider pitfall documented by `encar-api.com` is handled deterministically in [`providers.ts`](supabase/functions/encar-catalog/providers.ts):

1. **`Price` (Units of `10,000 KRW`):**
   - Never read raw `Price` directly.
   - `priceKrw = Math.round(rawPrice * 10_000)`.
   - Example: `Price: 2830` -> `28,300,000 KRW` -> `28,300,000 * 0.00279 = 78,957 SAR`.
2. **`FormYear` vs `Year` (`YYYYMM`):**
   - `FormYear` (`"2022"`) is always prioritized for the vehicle's manufacture/model year.
   - `Year` (`202108`) is parsed separately as `registrationMonth` (`"2021-08"`, Korean first registration month).
3. **`en` / `de` Translated Blocks + Arabic Automotive Dictionary:**
   - Reads `en.title`, `en.manufacturer`, `en.model`, `en.badge`, `en.badgeDetail`, `en.fuelType`, `en.transmission`, `en.color`, `en.seatColor`, `en.body`, `en.region` (falling back to `de.*`), then translates brands, fuels, transmissions, body types, and colors into clean Saudi Arabic (`هيونداي`, `كيا`, `جينيسيس`, `بنزين`, `هايبرد`, `ديزل`, `أوتوماتيك`, `دفع رباعي SUV`, etc.).
4. **`Photo` & `Photos[]` Normalization:**
   - Sorts `Photos[]` by `ordering`, prepends `https://ci.encar.com`, and deduplicates URLs.
   - When only the relative `Photo` prefix is returned, prepends `https://ci.encar.com` and appends `001.jpg`.
5. **Upstream Error & Retry Policy:**
   - `HTTP 503`: Retries **once only** after `800ms`.
   - `HTTP 404` (`SOLD_OR_REMOVED`): Evicts stale cache immediately and returns `404 SOLD_OR_REMOVED`.
   - `HTTP 429` (`RATE_LIMITED`): Serves cached response with `isStale: true` notice if available; otherwise returns a clear quota reset message.

---

## 3. Free-Tier Quota Protection (100 Requests/Day)
- **Zero background cron jobs** polling ENCAR every few minutes.
- **10-minute PostgreSQL server-side caching** (`api_cache_entries`) for identical `search`, `detail`, and `count` calls.
- **Single-call Home Feed**: `action: "home"` uses one cached batch search (`count=100`) to populate Hero, Featured, Latest, Special Offers, Recommended, Most Viewed, and Brand counts.
- **Passive Smart Alerts**: Saved Search matches and Favorite price-drop notifications piggyback on real visitor searches at zero additional API quota cost.
