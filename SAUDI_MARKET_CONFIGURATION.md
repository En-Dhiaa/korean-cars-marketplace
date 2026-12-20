# Saudi Market Configuration Report — Koryana (كوريانا) 🇸🇦

## 1. Market & Brand Identity
- **Commercial Brand Name:** **كوريانا | Koryana**
- **Target Market:** **Kingdom of Saudi Arabia (`SA` — المملكة العربية السعودية 🇸🇦)** (stored dynamically in `public.app_settings` so future GCC/regional markets can be configured without code changes).
- **Default Currency:** **SAR (`ريال سعودي — ر.س`)** (with optional secondary display in `USD`, `EUR`, or `KRW`).
- **Default Language & Direction:** **Arabic (`ar`, RTL)** with full **English (`en`, LTR)** switching.
- **Legacy Cleanup:** **Zero** Yemen or `YER` references remain anywhere in UI screens, localization strings, currency dropdowns, calculators, WhatsApp templates, or database seeds.

---

## 2. Exchange Rate & Pricing Pipeline
- **Source Formula:** `ENCAR Price * 10,000 = Price in KRW` -> `Price in KRW * krw_to_sar_rate = Price in SAR`.
- **Documented Default Rate:** `1 KRW = 0.002790 SAR` (`open.er-api.com` mid-market KRW/SAR, timestamped in `exchange_rate_updated_at`).
- **Live Admin Control:** Admins can click **"Sync Live FX Rate"** (`action: "sync-fx"` in `encar-catalog`) or set a custom `KRW -> SAR` rate in **Flutter Web Admin -> Exchange Rate**, immediately updating all mobile listings without rebuilding the APK.

---

## 3. Configurable Saudi Import Landed Cost Calculator
Implemented in both `supabase/functions/encar-catalog/providers.ts` and `mobile/lib/core/widgets/price_formatter.dart`, governed live by `public.app_settings`:

| Cost Component | Setting Key | Default Value | Calculation Rule |
|---|---|---|---|
| Vehicle Price (Korea) | `krw_to_sar_rate` | Live `KRW * rate` | Converted from `Price * 10,000 KRW` |
| Sea Freight (Sedan) | `import_shipping_sedan_sar` | `4,500 SAR` | Applied to Sedan / Coupe / Hatchback |
| Sea Freight (SUV / Family) | `import_shipping_suv_sar` | `5,200 SAR` | Applied to SUV / RV / MPV / Van / Pickup |
| Customs Duty | `import_customs_duty_percent` | `5.0%` | `5%` of `CIF (Vehicle SAR + Freight SAR)` |
| Saudi Value Added Tax (VAT) | `import_vat_percent` | `15.0%` | `15%` of `(CIF + Customs Duty)` |
| Customs Clearance & Port | `import_clearance_fee_sar` | `1,800 SAR` | Editable in Admin Dashboard |
| SASO Conformity & Inspection | `import_additional_fees_sar` | `1,200 SAR` | Editable in Admin Dashboard |
| Koryana Service Margin | `import_service_fee_fixed_sar` | `1,500 SAR` | Toggleable via `import_service_margin_enabled` |

Every calculator card displays a clear legal disclaimer stating that figures are indicative estimates subject to current Saudi customs, VAT, and freight rules until confirmed by an official Koryana quote.

---

## 4. Saudi Delivery Cities & 10-Stage Import Tracking
- Supported Saudi delivery cities out of the box: **الرياض، جدة، الدمام، مكة المكرمة، المدينة المنورة، الخبر، أبها، تبوك، القصيم**.
- 10-stage order tracking pipeline: `new` -> `in_review` -> `vehicle_confirmed` -> `quoted` -> `customer_approved` -> `purchase_confirmed` -> `shipped_from_korea` -> `customs_clearance` -> `arrived_in_saudi` -> `delivered` (plus `cancelled`).
