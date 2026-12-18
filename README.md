# AERO iOS (`aero-ios`)

Native Swift + SwiftUI client for the **AERO Travel Planner** (`AERO // TRAVEL OS`), sharing the Spring Boot backend at `https://aero-backend-muy9.onrender.com/`.

## Implemented Screens & Flows

- **`0. First-Time Login` (`LoginView`):** Topographic contour backdrop, `SYNCED • OFFLINE READY` status pill, Light/Dark preview toggle, signature gradient hero card (`AERO // TRAVEL OS`, `"Plan in 30s. Travel offline."`), 3 data-driven value pillars, dismissible error banner, and thumb-zone CTAs (**Continue with Google** & **Explore Kyoto Demo (No Sign-In)**).
- **`0c. Skeleton Handoff` (`SkeletonHandoffView`):** Reduce-motion-aware shimmer skeleton placeholders matching boarding-pass and stop card geometry during Google ID token exchange with `aero-backend`.
- **`Kyoto Demo Preview` (`KyotoDemoPreviewView`):** Read-only offline Kyoto preview featuring `PerforatedTicketShape` Haruka rail pass (`KIX → KYT`, `#JR-9482`) and Arashiyama Bamboo Sanctuary stop card.
- **`8. Traveler Profile & Settings` (`ProfileView`):**
  - Header with `← Trips` back pill, `TRAVELER PASSPORT` eyebrow, and tappable `✓ SYNCED` badge verifying `GET /api/trips` and hydrating Trips & Cities metrics.
  - Signature gradient `AeroPassportHeroCard` with user monogram, name, email, provider badge, and `TRIPS` / `CITIES` / `CACHED` counters.
  - **Privacy & Share Guard** (`DEFAULT SAFE` / `CUSTOM` badge) with toggles for *Strip EXIF GPS on Shares*, *Mask PNRs for Viewers*, and *Biometric QR Pass Lock* (protected by `LocalAuthentication` Face ID / Touch ID + device passcode fallback).
  - **Offline & Preferences** showing measured sandbox cache size, *Auto-Cache Maps on Wi-Fi*, `System` / `Dark` / `Light` segmented theme switcher, and `Units: km`/`mi` + `Currency: USD`/`JPY`/`EUR`/`GBP` selectors.
  - Isolated bottom thumb-zone **Sign Out of AERO** action.

## Architecture & Extensibility

- **Design Tokens (`Aero/Core/Theme/`):** `AeroPalette` (**Midnight Horizon** OLED Dark / **Solar Alabaster** Light), `AeroSpacing` (8pt grid, `>= 44pt`/`48pt` touch targets), `AeroShapes`, Dynamic-Type `AeroTypography`, and `AeroThemeContainer`.
- **Reusable Component Kit (`Aero/UI/Components/`):** `AeroScreenShell`, `AeroStatusTopBar`, `AeroNavigationHeader`, `AeroHeroCard`, `AeroPassportHeroCard`, `AeroTicketCard` (`PerforatedTicketShape`), `AeroFeatureRowCard`, `AeroGlassCard`, `AeroSettingSectionCard`, `AeroTogglePreferenceRow`, `AeroSegmentedSelector`, `AeroCompactPreferencePill`, `AeroGradientButton`, `AeroSecondaryButton`, `AeroIconPillButton`, `AeroDestructiveOutlinedButton`, `AeroStatusPill`, `AeroTelemetryTag`, `AeroSectionHeader`, `AeroKeyValueRow`, and `AeroTicketSkeletonCard`/`AeroRowSkeletonCard`.
- **Protocol-Oriented & Strategy Pattern (`Aero/Domain/`, `Aero/Data/`, `Aero/DI/`):**
  - `AuthProviderStrategy` (`RemoteGoogleAuthStrategy`, `RemoteAppleAuthStrategy`, `RemoteDevAuthStrategy`, `GuestDemoAuthStrategy`) coordinated by `RemoteAuthRepository` (`actor`).
  - `ProfileConfigCatalog` and `LoginPillarCatalog` drive settings rows and onboarding cards declaratively.
  - `AeroAppContainer` wires dependencies cleanly for production and `XCTest` fakes.

## iOS Security Practices

- **Keychain Encrypted Session (`KeychainSessionStore`):** Persists the 7-day AERO JWT in Data Protection Keychain with `kSecAttrAccessibleWhenUnlockedThisDeviceOnly` (never backed up to iCloud/Finder or migrated across devices), wipes corrupt payloads, preserves locked Keychain items (`errSecInteractionNotAllowed`), and purges orphaned Keychain items on fresh install/reinstall.
- **Strict Secret Separation:** `UserDefaultsPreferencesRepository` stores only non-sensitive UX settings; `PrivacyInfo.xcprivacy` declares `CA92.1` and `NSPrivacyTracking = false`.
- **Ephemeral Hardened Networking (`AeroNetworkClient`):** Uses `URLSessionConfiguration.ephemeral` with `urlCache = nil` and cookies disabled so JWTs and API responses never hit `Cache.db`; enforces TLS 1.2+, HTTPS-only for non-local hosts (`AppEnvironment` + ATS), optional SPKI public-key pinning (`pinnedPublicKeyHashesByHost`), strips `Authorization` on cross-host redirects, blocks HTTPS->HTTP downgrades, and purges session state automatically on `401`.
- **Biometrics, Logging & App Switcher Privacy:** `LocalBiometricAuthenticator` (`NSFaceIDUsageDescription`), `os.Logger` private redaction (`AeroLogger`), and `PrivacySnapshotOverlayModifier` shielding sensitive profile screens in the App Switcher.

## Opening & Running in Xcode (macOS)

1. Open `Aero.xcodeproj` in Xcode 15+ (or Xcode 16+).
2. Xcode resolves the Swift Package dependency `GoogleSignIn-iOS` (`https://github.com/google/GoogleSignIn-iOS`) automatically.
3. **Google Sign-In for iOS (`Config.xcconfig`):**
   - Already configured for Bundle ID `com.aero.travel` (`GOOGLE_IOS_CLIENT_ID = 454321562817-r9aqb47nrqo8sbgtu7k9u9nvv3bdjukq.apps.googleusercontent.com`, `GOOGLE_IOS_REVERSED_CLIENT_ID = com.googleusercontent.apps.454321562817-r9aqb47nrqo8sbgtu7k9u9nvv3bdjukq`, and `GOOGLE_WEB_CLIENT_ID` as `GIDServerClientID`).
   - Confirm the iOS OAuth 2.0 Client ID in Google Cloud Console project `454321562817` uses Bundle ID `com.aero.travel`.
4. Run unit tests (`Cmd + U`) or `xcodebuild test -project Aero.xcodeproj -scheme Aero -destination 'platform=iOS Simulator,name=iPhone 16'`.

## Building from Windows via GitHub Actions

- Every push to `main` (or manual **Run workflow** trigger) runs [ios-build.yml](file:///d:/travel-planner/aero-ios/.github/workflows/ios-build.yml) on `macos-latest`:
  1. Resolves `GoogleSignIn-iOS` via Swift Package Manager.
  2. Executes `AeroTests` (`XCTest`) on an available iOS Simulator.
  3. Builds `Release` (`generic/platform=iOS`) and uploads `Aero-unsigned-ipa` (`Aero-unsigned.ipa`).
- On Windows, download `Aero-unsigned.ipa` from the GitHub Actions run artifacts and install it onto your USB-connected iPhone using **Sideloadly** or **AltStore** (signed with your Apple ID; enable **Settings -> Privacy & Security -> Developer Mode** on your iPhone).
