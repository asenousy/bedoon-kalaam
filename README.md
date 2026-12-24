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

GitHub Actions test builds and manual test-store uploads are described in
[docs/github-actions.md](docs/github-actions.md).

## Maintain the movie and TV catalog

The app bundles the project owner's Arabic movie and series title lists in
`assets/data/movies.json` and `assets/data/series.json`. The catalog was
compiled independently and works offline. Some prompts still need editorial
review.

Edit the JSON arrays directly when adding or removing prompts. Check that each
entry is a real title in the correct category, is recognizable to players, and
does not duplicate an existing prompt. Review catalog changes in the app and run
the project checks before release.

## Before publishing

Complete every item in this section before uploading a production build.

### 1. Finalize the app identity and version

- Confirm the iOS bundle identifier in
  `ios/Runner.xcodeproj/project.pbxproj`. It is currently
  `com.asenousy.bedoonkalaam`.
- Confirm the Android application ID in `android/app/build.gradle.kts`. It is
  currently `com.asenousy.bedoonkalaam.game`.
- Create matching apps in App Store Connect and Google Play Console.
- Configure Apple signing, the distribution certificate, and provisioning
  profile in Xcode.
- Configure Android release signing. Keep the upload keystore and its password
  available for future updates. Never commit keystore passwords.
- Confirm `version` in `pubspec.yaml` for each submission. Flutter maps
  `1.0.0+N` to public version 1.0.0 and build number/version code `N`.

App identifiers should be treated as permanent after release.

Android release builds read signing credentials from the ignored
`android/key.properties` file:

```properties
storePassword=your-secure-store-password
keyPassword=your-secure-key-password
keyAlias=upload
storeFile=/absolute/path/to/bedoon-kalaam-upload.jks
```

The keystore and `key.properties` are intentionally ignored by Git. The upload
key can be reset through Play Console after Play App Signing enrollment, but
losing it interrupts updates until that reset is complete.

### 2. Verify the AdMob configuration

Production AdMob app IDs and banner/interstitial ad-unit IDs are configured
for both iOS and Android. Debug and profile builds always use Google's sample
ad units. Release builds use production units by default; no source-code toggle
is needed. To test a release build with sample ads, add:

```bash
flutter run --release --dart-define=USE_TEST_ADS=true
```

Omit `USE_TEST_ADS` (or set it to `false`) for store submission. The override
cannot enable production ads in debug/profile builds.

- Confirm that a release build loads live ads, but do not click your own live
  ads. Use registered test devices while testing.
- Verify `https://asenousy.github.io/app-ads.txt` contains the publisher line
  supplied by the AdMob account for this app. The developer website is
  `https://asenousy.github.io/bedoon-kalaam/`; the root file belongs to the
  separate `asenousy.github.io` repository.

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

### 4. Verify purchase and restore behavior

The app uses Flutter's official `in_app_purchase` plugin with Apple's StoreKit
and Google Play Billing for the one-time `remove_ads` purchase. It needs no app
accounts, hosted service, signing-key setup, or additional purchase provider.

On iOS, a small native bridge reads StoreKit 2's `currentEntitlements` and grants
access only for a `.verified` transaction for `remove_ads`. On Android, the app
queries Play Billing through `queryPastPurchases` and accepts only purchases in
the purchased state. Pending payments do not grant access. Successful purchases
are finished only after ad-free access has been granted.

Ownership is refreshed on launch and when the app resumes. A successful store
snapshot that reports the product as unowned removes ad-free access. Network or
store errors preserve previously cached ownership for offline use; they do not
grant a new purchase. The existing `owns_remove_ads` preference remains supported
so current buyers retain their offline access after upgrading.

The Restore Purchases action synchronizes with the store; on iOS it explicitly
calls `AppStore.sync()`. After reinstalling or changing devices, restore using
the store account that bought the upgrade. Refund and account changes are reflected
when the store synchronizes ownership and the app successfully refreshes it;
updates are not delivered by realtime webhooks.

This client-only approach has weaker tamper protection than server verification,
particularly for Android and the local ownership cache. Test purchase, restore,
pending payment, cancellation, refund, account changes, offline use, and failed
transaction completion in the real store sandboxes on both platforms before
release. Unit tests cannot establish that the store products are configured or
that live store synchronization behaves correctly.

Google purchase lifecycle:
https://developer.android.com/google/play/billing/lifecycle/one-time

### 5. Complete privacy and advertising compliance

- Review the bilingual policy in `docs/privacy-policy.md`, including the
  support mailbox and data-retention statements. It is always available from
  the app's Settings screen. Mirror the same policy into the separate
  `asenousy.github.io` Pages repository and verify its public URL at
  `https://asenousy.github.io/bedoon-kalaam/privacy-policy/` before entering
  that URL in both store listings.
- Complete Apple's App Privacy questionnaire and Google Play's Data Safety
  form based on the app and advertising SDK behavior. Review Google's published
  [Android data categories](https://developers.google.com/admob/android/privacy/play-data-disclosure)
  and [iOS data categories](https://developers.google.com/admob/ios/privacy/data-disclosure),
  including approximate location from IP, identifiers, app/ad interactions,
  and diagnostics. The final answers depend on the live AdMob configuration.
- Verify the final Android manifest does not request advertising-ID or
  AdServices profiling permissions. The app does not ask for iOS tracking
  permission.
- The app checks Google's User Messaging Platform requirements and shows
  Privacy Options when required. It requests under-age-of-consent treatment
  because age is unknown; Google may suppress a consent form in that mode.
  Configure AdMob privacy settings and test the flow in affected regions.
- Configure AdMob privacy and messaging settings for the regions where the app
  will be available.
- Verify every banner and interstitial request remains child-directed,
  non-personalized, and limited to G-rated ad content. Keep the AdMob account's
  mediation and blocking controls consistent with those ad restrictions.
- Review every bundled title for family play before declaring target age groups
  in Play Console. The Play target audience is ages 13 and up. Keep the
  listing and privacy policy aligned with that declaration; complete the
  Play Families requirements before selecting younger age groups.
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
- Direct first launch into the single family-play catalog. Confirm there is
  no age prompt or adult catalog setting in any game flow.
- Under-age-of-consent ad treatment and regional Privacy Options behavior.
- Banner placement on different screen sizes and orientations.
- Interstitial timing: it should be eligible only after every third completed
  round, when requesting the next title. Skipping during a round must not show
  an ad or let the countdown run behind one. All ads must retain the
  child-directed, non-personalized, G-rated request configuration.
- Successful `remove_ads` purchase immediately hides banner and interstitial
  ads.
- An existing buyer on a new device or reinstall should not see ads while the
  first ownership check is pending.
- Ad-free ownership survives app restart and reinstall through Restore
  Purchases.
- Purchase cancellation, pending payment, offline use, and store errors.
- Movie/series toggles, countdown, sound, vibration, email reporting, and
  Arabic right-to-left layout.

Build store artifacts without `USE_TEST_ADS=true` or
`SCREENSHOT_MODE=true`; the latter disables ads and purchasing for screenshots.
The Settings screen accepts a private reviewer code to preview the ad-free
experience for one app session without changing purchase ownership. Supply the
20–32 character uppercase alphanumeric code as `REVIEW_ACCESS_CODE` when
building a store release; Android release builds fail if it is missing. Keep
the code out of version control and give it to reviewers in Play Console's
app access instructions.
Run final checks:

```bash
flutter analyze lib test
flutter test
flutter build ipa --release
flutter build appbundle --release --dart-define=REVIEW_ACCESS_CODE="$REVIEW_ACCESS_CODE"
```

Install the exact release artifacts on test devices before submission. Upload
the iOS build through App Store Connect/TestFlight and the Android App Bundle
through a Google Play internal testing track before promoting either build to
production.
