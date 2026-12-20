# APK Build & Signing Configuration Report — Koryana (كوريانا)

## 1. Android Release Configuration
- **Application Name:** `كوريانا` (Arabic) / `Koryana` (English)
- **Application ID:** `com.koreanmarketplace.koreaauto`
- **Version:** `2.0.0+2` (`versionName = "2.0.0"`, `versionCode = 2`)
- **Minimum SDK:** `API 23` (Android 6.0+) with Java 17 & Core Library Desugaring (`2.1.4`).
- **Release Signing:** Dedicated production keystore (`koryana-release.jks`, gitignored via `key.properties`).
  - **Release SHA-1:** `3F:EE:5C:3A:DF:F4:62:DB:4B:2B:0F:E5:2C:38:A6:4F:2D:41:98:3F`
  - **Release SHA-256:** `26:D4:DB:58:AC:6D:33:D6:D4:AF:1D:FF:5A:91:94:EC:61:62:9D:C4:3F:D3:8A:51:A5:59:B0:0A:C1:A2:91:BE`
- **Adaptive Launcher & Notification Icons:**
  - Vector Adaptive Icons (`mipmap-anydpi-v26/ic_launcher.xml` & `ic_launcher_round.xml`).
  - High-contrast PNG mipmaps (`mdpi` 48x48 through `xxxhdpi` 192x192 + `512x512` master).
  - Monochrome notification vector icon (`drawable/ic_stat_notify.xml`).
- **Network Security:** `android:usesCleartextTraffic="false"` — all production traffic uses TLS/HTTPS to Supabase Cloud and `ci.encar.com`.

---

## 2. Production Build Command
```bash
cd mobile
flutter build apk --release \
  --dart-define=SUPABASE_URL=https://<YOUR_PROJECT_REF>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<YOUR_PUBLIC_SUPABASE_KEY> \
  --dart-define=GOOGLE_WEB_CLIENT_ID=<YOUR_GOOGLE_WEB_CLIENT_ID>
```
