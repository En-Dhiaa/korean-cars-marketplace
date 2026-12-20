# Firebase Cloud Messaging (FCM) Notifications Report — Koryana (كوريانا)

## 1. Architecture & Components
Push notifications are implemented using **Firebase Cloud Messaging (FCM HTTP v1)** paired with **Supabase Edge Functions** and **PostgreSQL RLS**:

1. **Android Native Manifest & Resources (`mobile/android/app/src/main/`):**
   - Permissions: `POST_NOTIFICATIONS` (Android 13+), `RECEIVE_BOOT_COMPLETED`, `VIBRATE`, `INTERNET`.
   - Custom monochrome notification status-bar icon: `@drawable/ic_stat_notify`.
   - Default FCM channel metadata: `koryana_orders` + Deep-link intent `FLUTTER_NOTIFICATION_CLICK`.
   - Gradle (`mobile/android/app/build.gradle.kts`) automatically applies `com.google.gms.google-services` as soon as `mobile/android/app/google-services.json` is present and enables `coreLibraryDesugaring`.

2. **Flutter Mobile Service (`mobile/lib/core/services/fcm_push_service.dart`):**
   - Requests Android 13+ notification permission.
   - Registers 4 Android Notification Channels:
     - `koryana_orders`: Order & 10-stage shipping updates (High importance)
     - `koryana_chat`: Advisor chat replies (High importance)
     - `koryana_alerts`: Saved search matches & favorite price drops
     - `koryana_promos`: Opt-in promotions
   - Persists & refreshes device tokens in `public.user_device_tokens` and removes them on logout.
   - Routes notification taps (foreground, background, and terminated cold-start `getInitialMessage()`) directly to `/car/:id`, `/requests`, `/chat/:id`, or `/showroom`.

3. **Privileged Server Dispatcher (`supabase/functions/push-dispatch/index.ts`):**
   - Signs RS256 OAuth2 JWT assertions using WebCrypto and `FIREBASE_SERVICE_ACCOUNT_JSON` stored exclusively in **Supabase Edge Function Secrets**.
   - Dispatches real FCM HTTP v1 payloads (`https://fcm.googleapis.com/v1/projects/{project_id}/messages:send`).
   - Automatically prunes `UNREGISTERED` device tokens and records `fcm_delivered = true` in `public.user_notifications` **only** when FCM responds `200 OK`.
   - Enforces user preferences (`public.notification_preferences`), keeping `Promotions` strictly opt-in (`default false`).

---

## 2. Quota-Safe Smart Car Alerts
- Saved Search (`NewCars`) and Favorite (`PriceDrop`) alerts are evaluated passively inside `encar-catalog` whenever live search responses return from `encar-api.com`, deduplicated via `saved_searches.alerted_car_ids` — consuming **0 extra API calls** from the 100/day ENCAR allowance.

---

## 3. Activation & Device Verification Status
- **Code & Schema Status:** 100% implemented and compile-verified across Flutter Mobile, Flutter Web Admin (Module #11), and Supabase Edge Functions.
- **Pending Owner Credentials for Live OS Delivery Test:** Place `google-services.json` in `mobile/android/app/google-services.json` and set `FIREBASE_SERVICE_ACCOUNT_JSON` in Supabase Edge Function Secrets, then test foreground/background/terminated delivery on a connected Android device.
