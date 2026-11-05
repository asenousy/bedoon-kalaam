# Bedoon Kalaam

Bedoon Kalaam is a Flutter party-game app for iOS and Android. It suggests
Arabic movie and television titles, runs a countdown timer, shows AdMob banner
and interstitial ads, and offers a one-time purchase to remove all ads.

## Local development

```bash
flutter pub get
flutter run
```

Run the project checks with:

```bash
flutter analyze lib test
flutter test
```

## Maintain the movie and TV catalog

The app bundles Arabic movie and series titles in `assets/data/movies.json` and
`assets/data/series.json`. The current lists were imported from a third-party
title database. Gameplay works offline and does not fetch titles from a service.

Edit the JSON arrays directly when adding or removing prompts. Check that each
entry is a real title in the correct category, is recognizable to players, and
does not duplicate an existing prompt. Review catalog changes in the app and run
the project checks before release.

## Before publishing

Complete every item in this section before uploading a production build.
Before publishing the imported catalog without source credit, confirm that the
data provider permits this use, or replace the catalog with independently
sourced titles. The current lack of credit is not evidence of permission.

### 1. Finalize the app identity and version

- Confirm the iOS bundle identifier in
  `ios/Runner.xcodeproj/project.pbxproj`. It is currently
  `com.asenousy.bedoonkalaam`.
- Confirm the Android application ID in `android/app/build.gradle.kts`. It is
  currently `com.asenousy.bedoonkalaam`.
- Create matching apps in App Store Connect and Google Play Console.
- Configure Apple signing, the distribution certificate, and provisioning
  profile in Xcode.
- Configure Android release signing and keep the upload keystore and its
  credentials backed up securely. Never commit keystore passwords.
- Update `version` in `pubspec.yaml`. Flutter maps `1.0.0+1` to the public
  version and build number/version code.

App identifiers should be treated as permanent after release.

Android release builds read signing credentials from the ignored
`android/key.properties` file:

```properties
storePassword=your-secure-store-password
keyPassword=your-secure-key-password
keyAlias=upload
storeFile=/absolute/path/to/bedoon-kalaam-upload.jks
```

The keystore and `key.properties` are intentionally ignored by Git. Back up
both securely; losing the upload key complicates future Play Store updates.

### 2. Verify the AdMob configuration

Production AdMob app IDs and banner/interstitial ad-unit IDs are configured
for both iOS and Android. Debug builds continue to use Google's sample ad
units so development activity cannot generate invalid production traffic.

- Confirm that a release build loads live ads, but do not click your own live
  ads. Use registered test devices while testing.

AdMob setup guide: https://developers.google.com/admob/flutter/quick-start

### 3. Create the Remove Ads purchase

Create the same product in both stores with this exact product ID:

```text
remove_ads
```

The product must be a **non-consumable, one-time purchase**.

For App Store Connect:

- Accept the Paid Apps agreement and complete banking and tax information.
- Create a non-consumable in-app purchase named `remove_ads`.
- Add its Arabic and English display name, description, price, and review
  screenshot.
- Enable the In-App Purchase capability for the Runner target in Xcode.
- Submit the first in-app purchase with the app version when required by App
  Store Connect.
- Test purchase, cancellation, pending purchase, and Restore Purchases using a
  Sandbox Apple Account or StoreKit testing.

For Google Play Console:

- Complete the payments profile and merchant setup.
- Create and activate a non-consumable one-time product named `remove_ads`.
- Add its localized name, description, and active purchase option/price.
- Upload the app to an internal testing track before testing Play Billing.
- Add license testers and test purchase, cancellation, pending payment, and
  ownership restoration.

Until the products exist and are available to the installed test build, the
app correctly displays **“غير متاح حالياً”** (currently unavailable) instead
of a price.

Apple setup:
https://developer.apple.com/help/app-store-connect/manage-in-app-purchases/create-consumable-or-non-consumable-in-app-purchases

Google Play setup:
https://developer.android.com/google/play/billing/one-time-products

### 4. Secure and verify purchases

The current implementation receives purchases from StoreKit/Google Play,
completes them, and caches the ad-free entitlement locally. Before a
large-scale production release, add server-side receipt/purchase-token
verification so modified clients cannot unlock the entitlement and refunds or
revocations can remove it correctly.

- Verify Apple transactions with App Store Server APIs.
- Verify Google purchase tokens with the Google Play Developer API.
- Grant ad-free access only after the store confirms a completed purchase.
- Acknowledge Google Play purchases within three days. The Flutter client
  completes purchases, but server acknowledgement is more reliable.
- Handle refunds, revocations, family/account changes, and delayed purchases.
- Never store App Store or Google Play private credentials in the app.

Google purchase lifecycle:
https://developer.android.com/google/play/billing/lifecycle/one-time

### 5. Complete privacy and advertising compliance

- Publish a privacy policy at a public URL.
- Complete Apple's App Privacy questionnaire and Google Play's Data Safety
  form based on the app and advertising SDK behavior.
- Review the Arabic App Tracking Transparency explanation in
  `ios/Runner/Info.plist` and confirm it accurately describes the use of IDFA.
- Add Google's User Messaging Platform consent flow where legally required,
  including EEA/UK consent and privacy-options access.
- Configure AdMob privacy and messaging settings for the regions where the app
  will be available.
- Verify child-directed treatment and age-rating settings. Do not mark the app
  as child-directed unless the app and ad configuration meet the applicable
  requirements.
- Confirm all required iOS `SKAdNetworkItems` remain current for the installed
  Google Mobile Ads SDK.

UMP guide: https://developers.google.com/admob/flutter/privacy

### 6. Prepare the store listings

- Final app name, subtitle/short description, full description, category, and
  keywords.
- App icon, phone screenshots, and any required tablet screenshots.
- Privacy-policy URL, support URL/email, and marketing URL if used.
- Content rating/age questionnaire and advertising declarations.
- App Review notes explaining how to find and test `remove_ads`.
- A working review account only if a future version introduces sign-in.
- Confirm all Arabic and English metadata is accurate and fits store limits.

### 7. Test production-like builds

At minimum, verify on a real iPhone and a real Android phone:

- Fresh install and first launch.
- ATT and consent flows.
- Banner placement on different screen sizes and orientations.
- Interstitial timing: it should be eligible before every third suggestion and
  should never block a suggestion when an ad is unavailable.
- Successful `remove_ads` purchase immediately hides banner and interstitial
  ads.
- Ad-free ownership survives app restart and reinstall through Restore
  Purchases.
- Purchase cancellation, pending payment, offline use, and store errors.
- Movie/series toggles, countdown, sound, vibration, email reporting, and
  Arabic right-to-left layout.

Run final checks:

```bash
flutter analyze lib test
flutter test
flutter build ipa --release
flutter build appbundle --release
```

Install the exact release artifacts on test devices before submission. Upload
the iOS build through App Store Connect/TestFlight and the Android App Bundle
through a Google Play internal testing track before promoting either build to
production.
