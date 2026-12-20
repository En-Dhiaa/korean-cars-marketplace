# Google Authentication Setup Report — Koryana (كوريانا)

## 1. Implemented Google Identity Flow
Google Sign-In is implemented end-to-end across **Flutter Mobile**, **Flutter Web Admin**, and **Supabase Auth**:

1. **Flutter Mobile (`mobile/lib/features/auth/data/auth_repository.dart`):**
   - Uses official `google_sign_in` (`v7.2.0`) + `supabase_flutter` (`v2.18.5`).
   - Calls `GoogleSignIn.instance.initialize(serverClientId: AppConfig.googleWebClientId)` and `GoogleSignIn.instance.authenticate()` with **zero extra scopes** (no Gmail, no Drive, no Contacts).
   - Exchanges the verified Google ID Token with Supabase Auth via:
     `Supabase.instance.client.auth.signInWithIdToken(provider: OAuthProvider.google, idToken: idToken)`.
   - **Cancel Handling:** Catches `GoogleSignInExceptionCode.canceled` and `interrupted` silently without displaying any misleading error banner.
   - **Account Lifecycle:** Supports automatic profile creation on first login (`public.handle_new_user()` trigger on `auth.users`), instant sign-in on returning visits, `Logout`, and permanent `Delete Account` (`supabase/functions/delete-account`).

2. **Minimal Stored Profile Data (`public.profiles`):**
   - `google_subject_id` (Google `sub`)
   - `full_name` (Display Name)
   - `email`
   - `avatar_url` (Profile Picture)
   - `created_at` & `last_login_at`

---

## 2. Android Signing Fingerprints for Google Cloud / Firebase Console

Configure the following exact Android package and SHA fingerprints in **Google Cloud Console -> Credentials** and **Firebase Console -> Project Settings**:

- **Android Package Name:** `com.koreanmarketplace.koreaauto`
- **Release Keystore (`koryana-release.jks`, gitignored):**
  - **Release SHA-1:** `3F:EE:5C:3A:DF:F4:62:DB:4B:2B:0F:E5:2C:38:A6:4F:2D:41:98:3F`
  - **Release SHA-256:** `26:D4:DB:58:AC:6D:33:D6:D4:AF:1D:FF:5A:91:94:EC:61:62:9D:C4:3F:D3:8A:51:A5:59:B0:0A:C1:A2:91:BE`
- **Debug Keystore (for local development):**
  - **Debug SHA-1:** `68:95:56:9B:33:C1:1F:86:7E:FD:77:3C:D6:2D:D8:4D:D2:B4:35:F7`
  - **Debug SHA-256:** `9A:23:8B:64:F3:4F:6E:5B:04:B9:17:45:42:31:37:50:98:D8:0C:AA:66:C4:A8:9B:AC:0E:1F:5A:73:8D:E0:80`

---

## 3. Required Cloud Console Configuration Steps
1. Create an **Android OAuth 2.0 Client ID** in Google Cloud Console using package `com.koreanmarketplace.koreaauto` and the **Release SHA-1** above.
2. Create a **Web Application OAuth 2.0 Client ID** with Authorized Redirect URI:
   `https://<YOUR_PROJECT_REF>.supabase.co/auth/v1/callback`
3. Enable **Google Provider** in **Supabase Dashboard -> Authentication -> Providers -> Google** using the Web Client ID & Secret, and add the Android Client ID to **Authorized Client IDs**.
4. Pass `--dart-define=GOOGLE_WEB_CLIENT_ID=<WEB_CLIENT_ID>` when building the APK.

> **Verification Honesty Note:** Client & server token-exchange code is complete and compile-verified; live end-to-end sign-in testing on a physical Android device awaits linking the project owner's Google Cloud OAuth Client IDs and connecting an Android test device.
