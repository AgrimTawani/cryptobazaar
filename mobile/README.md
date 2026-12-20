# CryptoBazaar Android app (Flutter)

Native Android client for CryptoBazaar. It has no backend of its own: it calls
the Next.js API routes deployed on Vercel (`https://cryptobazaar.co.in`) and
signs in with the same Clerk production instance as the website.

## What's in this build

| Screen | API routes |
| --- | --- |
| Sign in (Google via Clerk, system browser + deep link) | Clerk Frontend API |
| Live listings: asset/chain/F2F filters, sort, 10s polling, guest browsing | `GET /api/orders` |
| Order room: details, seller reviews, buyer payment details, live chat | `GET /api/orders/:id`, `GET/POST /api/orders/:id/chat` |
| My trades: active + history | `GET /api/orders?mine=true`, `GET /api/dashboard/orders` |
| Account: verification steps, stats, linked details, sign out | `POST /api/users/sync`, `GET /api/onboarding/status`, `GET /api/dashboard/stats` |

Not native yet (opens the website): escrow actions that need a wallet
signature (lock, mark paid, confirm, cancel, dispute), creating a sell order,
the KYC / bank statement / questionnaire / wallet onboarding steps, and
editing payment details.

## Auth

Signed-in requests send the Clerk session JWT as `Authorization: Bearer <jwt>`.
`clerkMiddleware` / `auth()` accept header tokens, so no backend change is
needed.

**One-time Clerk Dashboard setup (production instance):**
1. *Configure → Native applications*: enable the Native API.
2. Add `in.cryptobazaar.app://sso-callback` to the allowlisted redirect URLs.

## Config

All values are public and live in `lib/config.dart` (override with
`--dart-define=API_BASE_URL=...` etc.). Server secrets stay on Vercel.

## Build

```bash
export PATH=~/development/flutter/bin:$PATH ANDROID_HOME=~/Android/Sdk
flutter pub get
flutter test
flutter build apk --release   # → build/app/outputs/flutter-apk/app-release.apk
```

Release signing reads `android/key.properties` (git-ignored). The keystore
lives at `~/.android-keystores/cryptobazaar-release.jks` with a backup of the
properties file next to it. Back both up — Play Store updates must be signed
with the same key. Without `key.properties` the build falls back to debug keys.

The release lint check (`lintVital*`) needs Gradle to run on JDK 21+; on an
older JDK `android/build.gradle.kts` skips it so the build still succeeds.

## Releasing an update

Phones running the app check GitHub for a newer `mobile-v*` release on launch
(and from Account → Check for updates) and offer the APK. Android installs it
over the old version because it is signed with the same key.

1. Bump `version:` in `pubspec.yaml` (raise the `+build` number too) and
   `AppConfig.appVersion` in `lib/config.dart`; a test checks they match.
2. `flutter build apk --release --split-per-abi --target-platform android-arm64`
   (versionCode becomes 2000 + build number) and the universal build with the
   same code, `flutter build apk --release --build-number 2000+N`, so either
   APK can always update the other.
3. `gh release create mobile-vX.Y.Z <arm64 apk> <universal apk>` — the
   update check prefers the asset whose name contains `arm64`.

Fonts (Manrope, Bebas Neue, SIL OFL) are bundled in `assets/fonts` so the UI
never depends on downloading them.
