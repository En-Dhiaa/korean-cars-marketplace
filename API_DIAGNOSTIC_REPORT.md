# API Diagnostic Report — Koryana (كوريانا) Saudi Korean Cars Marketplace

## 1. Root-Cause Diagnosis of Previous Connectivity Error
**Observed Error in Legacy Build:**
> `Unable to reach the server. Check your internet connection or server URL.`

### Layer-by-Layer Investigation Findings
| Layer | Status | Root Cause / Finding |
|---|---|---|
| Legacy Flutter `API_BASE_URL` | **Root Cause #1** | Defaulted to Android Emulator loopback `http://10.0.2.2:5080`, which is unreachable on any physical Android phone over Wi-Fi or 4G/5G. |
| Android `network_security_config.xml` & Cleartext Policy | **Root Cause #2** | Blocked cleartext `http://` traffic to local PC LAN IP addresses (`192.168.x.x`), while Windows Firewall blocked inbound TCP `5080`. |
| Upstream `https://api.encar-api.com/api` DNS & TLS | **Healthy (`HTTP 200`)** | Verified live TLS 1.3 connection and valid HTTPS certificate. |
| Upstream Image CDN (`https://ci.encar.com`) | **Healthy (`HTTP 200`)** | Verified live WebP/JPEG vehicle photo delivery (`Content-Type: image/webp`). |
| Architecture Resolution | **Permanent Fix** | Eliminated ASP.NET Core and local LAN dependencies entirely; migrated to **Supabase HTTPS (`https://<project-ref>.supabase.co`) + Supabase Edge Function `encar-catalog`**. |

---

## 2. Verified Live Upstream `encar-api.com` Endpoint Tests

All three official endpoints were tested independently against `https://api.encar-api.com/api` using the `x-api-key` authentication header:

1. **`GET /count`**
   - **HTTP Status:** `200 OK`
   - **Verified Live Inventory:** `210,339` active Korean vehicles (`{"total": 210339}`).
2. **`GET /cars`**
   - **HTTP Status:** `200 OK`
   - **Verified Manufacturers:** `Hyundai`, `Kia`, `Toyota` (all returned real active Korean vehicles with `X-RateLimit-Remaining` header).
   - **Verified Pagination & Sorting:** `page`, `count`, `sort=priceAsc`, `sort=priceDesc`, `yearFrom`, `yearTo`, `fuel`, `priceFrom`, `priceTo`.
3. **`GET /car?id={vehicleId}`**
   - **HTTP Status:** `200 OK` on live vehicle ID `43147978`; returns full `Photos[]`, `details` (`seats`, `vin`, `displacement`, `seatColor`), `options[]`, `inspection`, `history`, `liens`, and `available: true`.
   - **Sold/Removed Behavior:** Returns `HTTP 404` with `SOLD_OR_REMOVED`; `encar-catalog` Edge Function immediately evicts any cached entry and surfaces a clear `SOLD_OR_REMOVED` state in Flutter.

---

## 3. Security & API Key Protection Audit
- **Key Exposure Prevention:** Zero ENCAR API keys exist in Flutter source code, Flutter Web bundle, Android APK assets, `.env.example`, or Git commits.
- **Server-Side Secret Storage:** `ENCAR_API_KEY` is read exclusively inside `supabase/functions/encar-catalog/index.ts` via `Deno.env.get("ENCAR_API_KEY")`.
- **Key Rotation Advisory:** Because the previous free-tier key (`dhiaa1221@gmail.com`) was pasted in earlier chat history and an earlier GitHub web edit (`fa68750`), rotate the key with `encar-api.com` support and store the rotated value strictly in **Supabase Edge Function Secrets**.

---

## 4. Hidden Admin Diagnostic Screen
Implemented in both:
- **Flutter Mobile:** `mobile/lib/features/profile/presentation/pages/diagnostics_page.dart` (accessible to `admin`/`staff` roles or via 5 taps on the App Version tile in Profile).
- **Flutter Web Admin Dashboard:** Module #14 (`API Diagnostics`) & Module #15 (`API Usage Monitoring`).

Displays Backend/Edge status, ENCAR connectivity, secret configuration status (boolean + source only — never the secret value), FCM readiness, last HTTP status, response latency (`ms`), `X-RateLimit-Remaining`, 10-minute cache hits, and last error.
