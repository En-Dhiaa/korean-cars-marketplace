# Supabase Cloud Deployment Guide — Koryana (كوريانا)

This project uses a **100% Flutter + Supabase** cloud architecture (zero ASP.NET Core, zero Next.js):
- **Database & Security:** Supabase PostgreSQL 15+ with strict Row Level Security (RLS) on every `public` table and `storage.objects`.
- **Authentication:** Supabase Auth (Email/Password + Native Google OAuth / Google ID Token).
- **Realtime:** Supabase Realtime (`chat_conversations`, `chat_messages`, `car_requests`, `order_tracking_events`, `user_notifications`).
- **Storage:** Supabase Storage (`showroom-photos`, `chat-attachments`, `order-documents`).
- **Serverless Edge Functions:**
  - `encar-catalog` (`supabase/functions/encar-catalog/`): Secure ENCAR API proxy, 10-minute PostgreSQL caching, in-flight request deduplication, single HTTP 503 retry, HTTP 404 `SOLD_OR_REMOVED` eviction, `Price * 10,000 KRW -> SAR` conversion, `FormYear` parsing, Saudi Import Cost Calculator, passive Saved Search & Price-Drop alerts, live FX sync, and Admin API Diagnostics.
  - `push-dispatch` (`supabase/functions/push-dispatch/`): Privileged Firebase Cloud Messaging (FCM HTTP v1 RS256) push notification dispatcher + opt-in promotion broadcasts.
  - `delete-account` (`supabase/functions/delete-account/`): Authenticated account and personal storage cleanup.

---

## 1. Apply Database Migration

Run [20261219000001_koryana_saudi_schema.sql](supabase/migrations/20261219000001_koryana_saudi_schema.sql) in the Supabase SQL Editor or via CLI:

```bash
supabase link --project-ref <YOUR_PROJECT_REF>
supabase db push
```

To promote an existing registered account to `admin` in `public.user_roles`:

```sql
insert into public.user_roles (user_id, role)
select id, 'admin'
from auth.users
where lower(email) = 'admin@koryana.sa'
on conflict (user_id) do update set role = 'admin', updated_at = now();
```

---

## 2. Configure Edge Function Secrets (Server-Side Only)

**Never** place `ENCAR_API_KEY`, `SUPABASE_SERVICE_ROLE_KEY`, or `FIREBASE_SERVICE_ACCOUNT_JSON` inside Flutter source code, `.env` client assets, or APK builds. Store them strictly in Supabase Edge Function Secrets:

```bash
supabase secrets set ENCAR_API_KEY="<YOUR_ROTATED_ENCAR_API_KEY>"
supabase secrets set FIREBASE_SERVICE_ACCOUNT_JSON='<MINIFIED_FIREBASE_SERVICE_ACCOUNT_JSON>'
```

---

## 3. Deploy Edge Functions

```bash
supabase functions deploy encar-catalog --no-verify-jwt
supabase functions deploy push-dispatch
supabase functions deploy delete-account
```

> Note: `encar-catalog` sets `verify_jwt = false` at the gateway so guests can browse vehicles (`home`, `search`, `detail`, `count`, `calculate-import`), while privileged actions (`diagnostics`, `test-connection`, `clear-cache`, `sync-fx`) verify the caller's Supabase JWT and `admin`/`staff` role in `public.user_roles` internally.

---

## 4. Configure Google OAuth in Supabase Auth

1. In **Google Cloud Console -> APIs & Services -> Credentials**:
   - Create an **Android OAuth Client ID** for package `com.koreanmarketplace.koreaauto` with the Release & Debug SHA-1 fingerprints documented in `GOOGLE_AUTH_SETUP_REPORT.md`.
   - Create a **Web Application OAuth Client ID** with redirect URI:
     `https://<YOUR_PROJECT_REF>.supabase.co/auth/v1/callback`
2. In **Supabase Dashboard -> Authentication -> Providers -> Google**:
   - Enable Google Provider.
   - Paste the **Web Client ID** and **Client Secret**.
   - Add your Android Client ID under **Authorized Client IDs** (for native `signInWithIdToken`).

---

## 5. Build Flutter Mobile APK & Flutter Web Admin

Pass only the public `SUPABASE_URL`, public `SUPABASE_ANON_KEY`, and public `GOOGLE_WEB_CLIENT_ID` via `--dart-define`:

```bash
# Flutter Mobile Release APK
cd mobile
flutter build apk --release \
  --dart-define=SUPABASE_URL=https://<YOUR_PROJECT_REF>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<YOUR_PUBLIC_ANON_KEY> \
  --dart-define=GOOGLE_WEB_CLIENT_ID=<YOUR_GOOGLE_WEB_CLIENT_ID>

# Flutter Web Admin Dashboard
cd ../admin_web
flutter build web --release \
  --dart-define=SUPABASE_URL=https://<YOUR_PROJECT_REF>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<YOUR_PUBLIC_ANON_KEY>
```
