# Final Delivery Report — Koryana (كوريانا) v2.1.0 Direct API & Offline Edition

## 1. Architecture Delivered (Per Owner Request)
- **Direct ENCAR API Integration (Zero Supabase Required):**
  - Connects directly over HTTPS to `https://api.encar-api.com/api` (`/cars`, `/car?id={id}`, `/count`) and `https://ci.encar.com` images.
  - Built-in **10-minute on-device cache**, **stale offline fallback**, **in-flight deduplication**, **single retry on HTTP 503**, and **`X-RateLimit-Remaining` diagnostics screen**.
- **Offline-First Local Phone Storage (Zero Login Required):**
  - **Favorites**, **Compare List**, **Search History**, **Saved Searches**, **Local Import Orders**, **Alert Notifications**, **WhatsApp Number**, and **FX Rates** are saved directly inside the phone and work **even without internet**.
  - Opening a favorited car while offline cleanly renders the saved snapshot instead of an error screen.
- **Saudi Market Default (`SAR` 🇸🇦):**
  - Live `KRW -> SAR` conversion (`open.er-api.com`, fallback `0.00279`) + interactive **Saudi Import Landed Cost Calculator** (Freight + 5% Customs + 15% VAT + Clearance + SASO + Service Fee).
- **Custom Branding & Icons:**
  - Koryana Adaptive Launcher Icons (`mdpi`–`xxxhdpi` + `512px` master), monochrome notification icon, native splash screen, Arabic RTL & English LTR (`Cairo` typography), Dark & Light modes.

---

## 2. Live API Verification Evidence (`2026-12-20`)
- Active key (`dhiaa1221@gmail.com`, valid until `2027-01-18`) tested live:
  - `GET /api/count` → **`HTTP 200`**, `total: 207,074`, `X-RateLimit-Remaining: 99/100`.
  - `GET /api/cars?count=2` → **`HTTP 200`**, `total: 128,672`, `X-RateLimit-Remaining: 98/100`, verified live `Price`, `FormYear`, `Year`, `Photos[]`, `priceDrop`, `en`/`de` schema.
  - `GET /api/car?id=42893984` → **`HTTP 200`**, `X-RateLimit-Remaining: 97/100`, verified `details`, `inspection`, `history`, `liens`, `options[42]`, `available: true`.
- Security Note: For the app to fetch live cars immediately upon installing the APK without requiring any backend/Supabase server, `ENCAR_API_KEY` is injected at build time via `--dart-define=ENCAR_API_KEY=...` (**never committed in plaintext to GitHub**). Note that any key bundled directly into a client APK can theoretically be extracted via reverse engineering; suitable for personal/testing use on the 100/day free key. For wide public store distribution, move the key behind a server-side proxy.
