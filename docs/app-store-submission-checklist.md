# Bedoon Kalaam: App Store release status

Status as of 28 November 2026: iOS `com.asenousy.bedoonkalaam` version `1.0.0` build `12` and its `remove_ads` in-app purchase were **resubmitted to App Review** after Apple's Guideline 2.1 information request. [App Store Connect shows Waiting for Review for both items](https://appstoreconnect.apple.com/apps/6761558086/distribution/reviewsubmissions/details/5bb7f049-f6fa-4520-836d-9727bdff65ff). The requested physical-device recording and detailed App Review Notes are attached. Build `12` has one screened family-play catalog and no age prompt or adult mode. The global rating is **4+**; Brazil shows **12+** because the app contains advertising. **The app is not published yet.** Submission ID: `5bb7f049-f6fa-4520-836d-9727bdff65ff`.

## Ready

- [x] The Apple Developer account and App Store Connect app record use team `QKF759H3TS`. The Account Holder reported accepting the updated Apple Developer Program License Agreement. The membership is active through 9 December 2026.
- [x] Build `12` (`1.0.0+12`) passed all 59 Flutter tests, `flutter analyze --no-pub`, and `git diff --check`; its iOS archive was exported and uploaded successfully through Xcode on 28 November 2026. App Store Connect finished processing it, assigned it to the internal **Bedoon Kalam Testing** group, and saved it on app version `1.0.0`.
- [x] The Account Holder accepted the updated Paid Apps Agreement, and App Store Connect Business now shows it as **Active** without a new-agreement notice. Banking and tax setup appeared active.
- [x] The Arabic public description and App Review notes now describe build `12`, one family-play catalog, and no age prompt. The review contact, content-rights declaration, and automatic release after approval are saved. China mainland is excluded from app availability.
- [x] Apple's age-rating questionnaire now answers **No** for age assurance, shared location, and dating, **Yes** for advertising, and **None** for the mature content descriptors after the title-screening pass. App Store Connect calculated **4+** for the global rating, **12+** for Brazil, and all ages for Korea and Vietnam. [Apple's Brazil rating definitions](https://developer.apple.com/help/app-store-connect/reference/app-information/age-ratings-values-and-definitions/) place advertising in the 12+ regional tier. The app is not in the separate Kids Category.
- [x] Required [medium iPhone and 13-inch iPad gameplay screenshots](../store-assets/app-store/screenshots/README.md) are uploaded. They are faithful Flutter widget renders at Apple's accepted dimensions; they are not device captures. Check that they still match the submitted build.
- [x] The [support page](https://asenousy.github.io/bedoon-kalaam/), [privacy policy](https://asenousy.github.io/bedoon-kalaam/privacy-policy/), and [data-deletion page](https://asenousy.github.io/bedoon-kalaam/data-deletion/) returned HTTP 200 on 28 November 2026. The live policies describe one catalog, no age prompt, and the inappropriate-ad report action.
- [x] Apple's published App Privacy label lists seven data types: coarse location, device ID, product interaction, advertising data, and crash, performance, and other diagnostics. Device ID remains disclosed as collected and linked for third-party advertising; the app-specific answer for cross-app tracking is **No**. The app requests child-treated, non-personalized ads and disables publisher first-party ID. Google's generic SDK privacy manifest still lists Device ID tracking as a capability, so an Apple follow-up is possible. [Apple's tracking definition](https://developer.apple.com/app-store/app-privacy-details/) · [Google's child-treatment behavior](https://support.google.com/admob/answer/6219315)
- [x] `remove_ads` exists as a non-consumable, priced **AED 7.99 in the UAE** with Apple-calculated comparable prices elsewhere (US$1.99 in the US when last checked). The updated, opaque [iPad review image](../store-assets/app-store/screenshots/ipad-iap-review-no-price.jpg) shows the purchase without the old US$0.99 price.
- [x] The purchase review screenshot and notes are saved. The app and purchase were originally submitted together on 19 November 2026.
- [x] A physical iPhone running iOS `27.2.1` ran TestFlight build `12`. Launch, gameplay, Settings, and a successful `remove_ads` sandbox purchase were observed. A 51-second review video shows the purchase sheet and resulting green ad-free status; the private Apple ID authentication step is omitted and the account email is masked. The video is saved outside the repository in the Account Holder's Movies folder.

## Resubmission completed

1. TestFlight build `12` was installed and tested on the connected physical iPhone. The purchase completed successfully in Apple's sandbox; no real charge was made.
2. The video was attached to App Review Information. Notes cover the device and OS, purpose and audience, access, external services, regions, content rights, and the omitted private authentication segment.
3. **Update Review** and **Resubmit to App Review** were completed. On 28 November 2026, App Store Connect showed both the app and `remove_ads` as **Waiting for Review**.

If Apple later asks about the privacy label, explain the app-specific non-personalized, child-treated AdMob requests and the disabled publisher first-party ID. Google's generic SDK privacy manifest lists Device ID tracking as a capability, so Apple may ask for clarification. The release option remains automatic availability after approval.

## After approval

- Once the App Store listing is public, link that listing to the iOS app in AdMob and wait for AdMob's app review. Ad serving is currently limited while AdMob lists the app as requiring review.
- Confirm that the app and `remove_ads` become available in the App Store after Apple approval. There is no Google Play 12-tester gate for this Apple submission.
