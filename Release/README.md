# كوريانا | Koryana — Saudi Korean Cars Marketplace 🇸🇦

**Koryana (كوريانا)** is a full-stack **Flutter + Supabase** Korean vehicle marketplace and import platform built for the **Kingdom of Saudi Arabia (`SA`, `SAR` ريال سعودي)**.

---

## Architecture (100% Flutter + Supabase Cloud)

- **`mobile/` — Flutter Mobile Application (Android & iOS-compatible)**
  - Clean Architecture (`Presentation`, `Application / BLoC-Cubit`, `Domain`, `Data / Repositories`), `GetIt`, `Equatable`, `GoRouter` (`StatefulShellRoute.indexedStack`), `CachedNetworkImage`, `FlutterSecureStorage`, `supabase_flutter`, `google_sign_in`, `firebase_messaging`, `flutter_local_notifications`, `share_plus`.
  - Arabic (`RTL`, default) & English (`LTR`) with `Cairo` typography, Dark & Light luxury automotive themes, and custom Adaptive App Icon.
  - Saudi Riyal (`SAR`) pricing, interactive **Saudi Import Landed Cost Calculator** (Sea Freight + 5% Customs + 15% Saudi VAT + Clearance + SASO + Service Fee), **Local Saudi Showroom 🇸🇦**, Saved Searches & Smart Alerts, Compare Cars, 10-Stage Import Order Tracking, dynamic Saudi WhatsApp inquiry, and Supabase Realtime Advisor Chat.
- **`admin_web/` — Flutter Web Admin Dashboard**
  - Responsive desktop/web administration console with real Supabase Auth & Row Level Security (`admin` / `staff` roles) covering all 16 modules: Dashboard Analytics, Users, ENCAR Vehicles, Featured Curations, Local Saudi Showroom CRUD, Saved Searches, Favorites Analytics, Orders, 10-Stage Import Tracking, Realtime Customer Chat, Push Notifications Broadcast, Saudi Import Rules, Exchange Rate Management (with live `open.er-api.com` sync), API Diagnostics, API Usage Monitoring, and App Settings.
- **`supabase/` — Supabase Cloud Infrastructure**
  - [`supabase/migrations/20261219000001_koryana_saudi_schema.sql`](supabase/migrations/20261219000001_koryana_saudi_schema.sql): PostgreSQL 15+ schema, strict RLS on every table, Storage buckets (`showroom-photos`, `chat-attachments`, `order-documents`), Realtime publications, and atomic triggers/RPCs.
  - [`supabase/functions/encar-catalog/`](supabase/functions/encar-catalog/index.ts): Server-side ENCAR API integration (`ENCAR_API_KEY` stored strictly in Supabase Edge Function Secrets), 10-minute PostgreSQL caching, in-flight deduplication, single HTTP 503 retry, `404 SOLD_OR_REMOVED` eviction, `Price * 10,000 KRW -> SAR` conversion, `FormYear` parsing, passive smart alerts, and Admin Diagnostics.
  - [`supabase/functions/push-dispatch/`](supabase/functions/push-dispatch/index.ts): Firebase Cloud Messaging (FCM HTTP v1 RS256) push notification dispatcher.
  - [`supabase/functions/delete-account/`](supabase/functions/delete-account/index.ts): Authenticated account & storage cleanup.

> **Zero ASP.NET Core & Zero Next.js:** Legacy custom backend and Next.js folders have been completely retired and removed in favor of Flutter + Supabase.

---

## Quick Start & Cloud Deployment

See [`SUPABASE_DEPLOYMENT.md`](SUPABASE_DEPLOYMENT.md) and [`.env.example`](.env.example) for step-by-step Supabase migration, Edge Function secret configuration, Google OAuth setup, and `--dart-define` build commands.

---

## Engineering Reports

1. [`API_DIAGNOSTIC_REPORT.md`](API_DIAGNOSTIC_REPORT.md)
2. [`API_INTEGRATION_REPORT.md`](API_INTEGRATION_REPORT.md)
3. [`GOOGLE_AUTH_SETUP_REPORT.md`](GOOGLE_AUTH_SETUP_REPORT.md)
4. [`FIREBASE_NOTIFICATIONS_REPORT.md`](FIREBASE_NOTIFICATIONS_REPORT.md)
5. [`SAUDI_MARKET_CONFIGURATION.md`](SAUDI_MARKET_CONFIGURATION.md)
6. [`UI_UX_REPORT.md`](UI_UX_REPORT.md)
7. [`PERFORMANCE_REPORT.md`](PERFORMANCE_REPORT.md)
8. [`FINAL_QA_REPORT.md`](FINAL_QA_REPORT.md)
9. [`FINAL_DELIVERY_REPORT.md`](FINAL_DELIVERY_REPORT.md)
