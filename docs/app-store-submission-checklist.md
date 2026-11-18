# Bedoon Kalaam: App Store submission checklist

Working draft for iOS `com.asenousy.bedoonkalaam`, version `1.0.0` / build `10`. **Nothing below has been submitted to Apple.** Account settings and the final release archive must be verified in App Store Connect and Xcode.

## Account and build

- [x] Confirm an active Apple Developer Program membership and an App Store Connect iOS app record for bundle ID `com.asenousy.bedoonkalaam`. The account showed membership through 9 December 2026. The Xcode project currently names team `QKF759H3TS`; verify the signing team in Xcode before upload. **Account-specific.**
- [ ] Have the Account Holder review and accept the updated Apple Developer Program License Agreement in [the developer account](https://developer.apple.com/account/). App Store Connect says submission is blocked until then. Also check the separate Paid Apps Agreement for the purchase. **Legal agreements must be accepted by the Account Holder.**
- [ ] Resolve signing in Xcode, enable the In-App Purchase capability, archive the release build, and upload it to App Store Connect. At the time of this local audit, the Mac reported **zero valid code-signing identities**, so a signed upload is not yet ready. **Machine/account-specific.**
- [ ] Build without `USE_TEST_ADS=true` or `SCREENSHOT_MODE=true`. If using the reviewer demo, compile a private `REVIEW_ACCESS_CODE` into the release and put the actual code only in App Review notes, not source control.
- [ ] Verify a production-like build on an iPhone and an iPad: first-run age screen, family/full catalog, timer, ads, consent form, purchase, cancellation, pending purchase, and restore. Test the store purchase with a Sandbox Apple Account or TestFlight; the local unit tests do not verify App Store configuration.

## Store page and age rating

- [ ] Enter the Arabic and English copy from [the listing draft](app-store-listing-draft.md). The UI and title prompts are Arabic even when the store page is English.
- [ ] Verify the live [support page](https://asenousy.github.io/bedoon-kalaam/) and [privacy policy](https://asenousy.github.io/bedoon-kalaam/privacy-policy/) contain the current text before submission. The local policy is newer than the public Pages version last checked. **External-site verification.**
- [ ] Upload the prepared [medium iPhone and 13-inch iPad gameplay images](../store-assets/app-store/screenshots/README.md) after comparing them with the signed build. They are genuine Flutter widget renders at Apple's accepted sizes, but are not device captures. The 1320×2868 large iPhone image does not fill App Store Connect's separate medium iPhone slot. This project targets both phone and tablet; the existing `1080×2160` Google Play images do not meet Apple's iPhone dimensions. Apple requires at least one screenshot for each supported required display size, and the majority must show the app in use. [Screenshot sizes](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/) · [Review guideline 2.3.3](https://developer.apple.com/help/app-review/guideline-reference/2-3-3-screenshots/)
- [ ] Complete Apple's **current** age-rating questionnaire using all accessible content, including the full catalog available to adults. Declare advertising and the age gate accurately; review the actual title list for mature themes and references. The app is intended for Teen/13+, but Apple calculates the rating from the answers, and regional ratings may differ. If Apple calculates below 13+, its higher-rating override can set 13+; do not lower a calculated higher rating. Do not select “Made for Kids” unless intentionally committing to the Kids category rules. [Age-rating steps](https://developer.apple.com/help/app-store-connect/manage-app-information/set-an-app-age-rating/) · [Rating definitions](https://developer.apple.com/help/app-store-connect/reference/app-information/age-ratings-values-and-definitions/) **Final questionnaire outcome requires App Store Connect.**

## App Privacy: draft answers, pending SDK/account verification

Select **“Yes, we collect data from this app”**: AdMob/UMP may transmit data off the device. Apple requires including third-party SDK practices. The app itself stores the under-18 result and Remove Ads cache locally, does not store the birth month/year, and does not send title selections or rounds to its own server. Do not answer “No data collected” merely because gameplay works offline. [Apple disclosure guidance](https://developer.apple.com/help/app-store-connect/manage-app-information/manage-app-privacy/) · [Apple data-type definitions](https://developer.apple.com/app-store/app-privacy-details/) · [Google Mobile Ads iOS disclosure](https://developers.google.com/admob/ios/privacy/data-disclosure)

| Provisional Apple data type | Why it is in the draft | Purpose to verify in App Store Connect |
| --- | --- | --- |
| **Location → Coarse Location** | Google says its ads SDK may derive approximate location from IP. | Third-Party Advertising; possibly Analytics. |
| **Identifiers → Device ID** | Google says it may use an advertising or other app/developer-bounded device ID, even where this app does not request ATT/IDFA. | Third-Party Advertising and Analytics. |
| **Usage Data → Product Interaction** | Google lists launches, taps and other interactions. | Third-Party Advertising and Analytics. |
| **Usage Data → Advertising Data** | Google lists ads viewed. | Third-Party Advertising and Analytics. |
| **Diagnostics → Crash Data** | Google lists non-user-related crash logs. | App Functionality and/or Analytics. |
| **Diagnostics → Performance Data** | Google lists user-associated launch/hang/energy data. | Analytics; possibly Third-Party Advertising. |

- [ ] For **each** data type, verify actual collection, purpose, whether it is linked to a user/device, and whether it is used for tracking against the final SDK privacy report and live AdMob mediation/consent configuration. Google's list says **may collect**, so the table is a conservative starting point, not a completed label. Check whether UMP retains the under-18 yes/no signal sent in consent requests; if so, consider **Other Data Types**. Check for any extra mediation SDKs or diagnostics. **Account/build-specific.**
- [ ] Resolve the **tracking** answer before publishing the label. Code requests child-directed, non-personalized, G-rated ads and contains no iOS ATT request. Apple defines tracking to include some third-party SDK cross-app uses even if the app developer does not target ads. If any final data flow qualifies as tracking, either disable it or implement the required ATT flow before submission. [Apple tracking rules](https://developer.apple.com/app-store/user-privacy-and-data-use/) **AdMob/account-specific.**
- [ ] Publish the verified App Privacy answers and required privacy-policy URL in App Store Connect. Verify regional UMP messages and ad blocking/mediation settings in AdMob. **Account-specific.**

## Remove Ads in-app purchase

- [ ] The Account Holder must have an active Paid Apps Agreement, banking, and tax setup for In-App Purchases. [Apple agreements](https://developer.apple.com/help/app-store-connect/manage-agreements/sign-and-update-agreements/) **Account-specific; the Account Holder accepts legal terms.**
- [x] `remove_ads` exists in App Store Connect as a **non-consumable**, status Ready for Review, and is attached to the draft submission. Its Arabic display name is `إزالة الإعلان`, with description `إزالة جميع الإعلانات نهائيا`. The global price change saved on 18 November 2026 shows **AED 7.99 in the UAE** and Apple-comparable prices elsewhere (**US$1.99** in the United States at the time of the change). Apple may automatically adjust other storefronts for tax or exchange rates. [IAP fields](https://developer.apple.com/help/app-store-connect/reference/in-app-purchases-and-subscriptions/in-app-purchase-information/)
- [ ] Replace the existing App Review purchase screenshot: it shows **US$0.99**, while the saved US price is **US$1.99**. The new image should clearly show the purchase option and match its displayed storefront price. This screenshot is for review, not the public product page.
- [ ] Submit this first non-consumable **together with** the app version. [Apple submission rule](https://developer.apple.com/help/app-store-connect/manage-submissions-to-app-review/submit-an-in-app-purchase/) **App Store Connect-specific.**

## App Review and release

- [ ] Paste the [review notes draft](app-store-listing-draft.md#app-review-notes-draft), adding the actual reviewer code if compiled into the release. Reviewers need an adult profile to see `remove_ads`; the app has no login. Provide any additional account-specific contact details Apple requests.
- [ ] Confirm privacy answers, age rating, export-compliance response, app availability, and final metadata in App Store Connect. The plist currently declares `ITSAppUsesNonExemptEncryption=false`; confirm this remains accurate for the final archive. **Account/build-specific.**
- [ ] Submit the app version and `remove_ads` to App Review, then choose the desired release timing after approval. Apple does **not** impose Google Play's 12-tester/14-day closed-test gate; TestFlight remains useful for purchase and device QA. **External submission has not occurred.**
