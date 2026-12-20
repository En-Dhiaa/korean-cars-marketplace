# UI/UX & Branding Report — Koryana (كوريانا)

## 1. Brand Identity & Custom App Icon
- **Brand Name:** **كوريانا | Koryana** (`com.koreanmarketplace.koreaauto`)
- **Color Palette:**
  - Deep Navy (`#071024`) & Midnight Surface (`#0E1B38`)
  - Saudi Emerald Accent (`#00B894` / `#00D2A0`)
  - Metallic Silver (`#94A3B8` / `#CBD5E1`)
  - Luxury Gold Highlight (`#F59E0B`)
- **App Icon Architecture (Zero Default Flutter Icons):**
  - Custom high-contrast vector Adaptive Icon (`drawable/ic_launcher_background.xml` + `drawable/ic_launcher_foreground.xml` + `mipmap-anydpi-v26/ic_launcher.xml` & `ic_launcher_round.xml`).
  - Anti-aliased PNG mipmap assets across `mdpi` (`48x48`), `hdpi` (`72x72`), `xhdpi` (`96x96`), `xxhdpi` (`144x144`), `xxxhdpi` (`192x192`), plus `512x512` master icon (`mobile/assets/branding/koryana_icon_512.png`).
  - Monochrome notification status-bar vector icon (`drawable/ic_stat_notify.xml`).
  - Native Android launch splash screen (`drawable/launch_background.xml` & `drawable-v21/launch_background.xml`) and localized Android labels (`values-ar/strings.xml` = `كوريانا`, `values/strings.xml` = `Koryana`).

---

## 2. Mobile UI/UX Redesign Highlights
- **Floating Animated 5-Tab Bottom Navigation (`Home`, `Explore`, `Favorites`, `Orders`, `Profile`):**
  - Built on `GoRouter` `StatefulShellRoute.indexedStack` so every tab preserves scroll offset and loaded state without redundant network fetches on tab switches.
  - Smooth animated active pill indicator, scale & icon transitions, and tactile `HapticFeedback.selectionClick()`.
- **Saudi-First Home Experience:**
  - Live `10,000 KRW -> SAR` rate indicator pill, Hero Vehicle Carousel, Manufacturer Chips, clearly badged **Local Saudi Showroom 🇸🇦**, Featured Cars, Price Drops & Special Offers, Recommended Cars, Most Viewed, and Latest Korean Listings.
- **Complete Vehicle Details & Saudi Import Cost Calculator:**
  - Pinch-to-zoom HD photo gallery (`PhotoViewGallery`), native share (`SharePlus`), primary SAR price + original KRW + FX timestamp, interactive Sedan/SUV Saudi Import Calculator (Freight + 5% Customs + 15% VAT + Clearance + SASO + Service Margin), Korean Inspection & Insurance History, dynamic Saudi WhatsApp inquiry, and Realtime Advisor Chat.
- **Full Arabic RTL & English LTR + Dark & Light Themes:**
  - Powered by `Cairo` typography (`GoogleFonts.cairo()`), verified at `1.3x` accessibility text scaling and `360px` compact widths with zero layout overflow.

---

## 3. Flutter Web Admin Dashboard (`admin_web/`)
- Responsive desktop sidebar shell (`>= 1024px`) with adaptive drawer on tablet/mobile viewports, RTL/LTR toggle, Dark/Light mode toggle, and all 16 operational modules backed directly by Supabase Auth, RLS, Storage, Realtime, and Edge Functions.
