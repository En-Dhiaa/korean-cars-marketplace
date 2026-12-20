# API Research & Provider Verification Report — Koryana (كوريانا)

## 1. Selected Production Vehicle Data Provider
- **Provider:** **encar-api.com** (`https://www.encar-api.com/`)
- **Base URL:** `https://api.encar-api.com/api`
- **Image CDN:** `https://ci.encar.com`
- **Registered Account:** `dhiaa1221@gmail.com` (Free Tier — 100 requests/day resetting at midnight UTC, server-side 10-minute response caching permitted).
- **Authentication:** `x-api-key` HTTP header, stored **strictly** in **Supabase Edge Function Secrets** (`ENCAR_API_KEY`) — never embedded in Flutter, Git, or reports.

---

## 2. Verified Live Endpoints
1. `GET /count` -> Live vehicle count (`210,339` Korean listings).
2. `GET /cars` -> Filtered search, sorting (`priceAsc`, `priceDesc`), and pagination (`page`, `count`).
3. `GET /car?id={vehicleId}` -> Live vehicle availability check (`HTTP 404 SOLD_OR_REMOVED` when sold), full `Photos[]`, `details`, `options[]`, `inspection`, `history`, and `liens`.

See [`API_DIAGNOSTIC_REPORT.md`](API_DIAGNOSTIC_REPORT.md) and [`API_INTEGRATION_REPORT.md`](API_INTEGRATION_REPORT.md) for complete diagnostic and integration telemetry.
