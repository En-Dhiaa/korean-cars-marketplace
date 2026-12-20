# Performance Optimization Report — Koryana (كوريانا)

## 1. Network, Quota & Edge Caching Optimizations
1. **10-Minute PostgreSQL Edge Cache (`public.api_cache_entries`):**
   - Identical `search`, `detail`, and `count` queries are cached server-side inside Supabase PostgreSQL for up to 10 minutes (per `encar-api.com` guidelines), cutting repeat response times and preserving the 100 requests/day free quota.
2. **In-Flight Request Deduplication:**
   - `inFlightSearches` and `inFlightDetails` maps inside `supabase/functions/encar-catalog/index.ts` coalesce concurrent identical requests into a single upstream HTTP call.
3. **Single-Batch Home Feed:**
   - Home screen populates Hero, Featured, Special Offers, Recommended, Most Viewed, Latest, and Brand counts from a single cached upstream batch query instead of firing 6 separate requests.
4. **Zero Tab Re-Fetch Overhead:**
   - `StatefulShellRoute.indexedStack` combined with singleton `HomeCubit` and `CarsListCubit` preserves loaded vehicle lists and scroll positions across all 5 tabs.

---

## 2. Image Memory & Rendering Performance
1. **Bounded Decoded Bitmap Memory (`CachedNetworkImage`):**
   - Listing cards set `memCacheWidth: 720` and `maxWidthDiskCache: 1000` so high-resolution `ci.encar.com` photos never decode at excessive full-camera dimensions in scrolling lists.
   - Detail gallery pages set `memCacheWidth: 1200` and `maxWidthDiskCache: 1600`, reserving full zoom resolution for the dedicated `PhotoViewGallery`.
2. **Lazy Sliver / ListView Builders & Pagination:**
   - `CarsListingPage` uses `ListView.separated` with lazy item construction and infinite-scroll pagination (`24` vehicles per page, triggered `300px` before scroll end) with `loadingMore` guard preventing duplicate page fetches.
3. **Minimal Widget Rebuilds & Tree-Shaken Web/Mobile Icons:**
   - Immutable `Equatable` states across all BLoC/Cubits prevent redundant widget rebuilds.
   - `flutter build web --release` achieved **99.3% MaterialIcons tree-shaking** (`1,645 KB -> 11.2 KB`) and passed WebAssembly (`--wasm`) dry-run checks cleanly.
4. **PostgreSQL Index Coverage:**
   - Every foreign key, RLS lookup column (`user_id`, `customer_id`, `conversation_id`, `car_request_id`), and sort column (`created_at desc`, `last_message_at desc`, `view_count desc`) is indexed in `20261219000001_koryana_saudi_schema.sql`, and RLS policies wrap `(select auth.uid())` for PostgreSQL `initPlan` caching.
