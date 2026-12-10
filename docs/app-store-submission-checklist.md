# Bedoon Kalaam: App Store release status

Status as of 6 December 2026: [iOS version `1.0.1` is public](https://apps.apple.com/app/id6761558086), its App Store page shows **Developer Website**, and its [`app-ads.txt`](https://asenousy.github.io/app-ads.txt) contains the required publisher line. AdMob has verified the iOS app and now shows **Ready / Ad serving enabled**. Its iOS app overview reports **590 requests, 19 impressions, and an 8.47% match rate** for the last seven days, versus zero impressions in the previous seven days. Estimated earnings for that period are about **AED 0.02**. Ads are serving in aggregate; delivery on the previously affected device still needs checking.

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

## Next steps for AdMob serving

- [x] Link the [public App Store listing](https://apps.apple.com/app/id6761558086) to the existing iOS AdMob app, ID `4104516055`. The app-store ID `6761558086` is now shown in AdMob.
- [x] Confirm that [`app-ads.txt`](https://asenousy.github.io/app-ads.txt) contains `google.com, pub-2772217612632726, DIRECT, f08c47fec0942fa0` and is served at the hostname root.
- [x] Build `13` (`1.0.1+13`) passed all 59 Flutter tests and `flutter analyze --no-pub`, was signed and uploaded, then attached to Apple version `1.0.1`. The Marketing URL, Arabic What's New text, and App Review notes were saved. [Version `1.0.1` is live](https://apps.apple.com/app/id6761558086).
- [x] Confirm the public App Store page shows **Developer Website**, and run AdMob **Verify app → Check for updates** on 4 December. The immediate recheck still says the developer website is missing, although the link is visible on Apple's public page.
- [x] Recheck AdMob on 5 December. App verification succeeded, and AdMob started its readiness review.
- [x] Confirm the iOS app approval status reached **Ready / Ad serving enabled** on 6 December. The AdMob app overview reports 19 impressions in the last seven days.
- [ ] Test ad delivery on the previously affected device without an active Remove Ads entitlement. If it still shows no ads, use a registered test device and Ad Inspector to distinguish no request from no fill. Do not click live ads during testing.

## Installed-app search update

- [x] Version `1.0.2+14` localizes the installed iOS name to **Bedoon Kalaam** on English-language devices and **بدون كلام** on Arabic-language devices. The signed archive contains both `InfoPlist.strings` resources; the iOS simulator build succeeded.
- [x] Build `14` was uploaded on 6 December 2026 and assigned to the **Bedoon Kalam Testing** TestFlight group.
- [x] On a physical English-language iPhone, TestFlight build `14` was installed and searching for the exact text `Bedoon Kalaam` found the installed app.
- [x] App Store version `1.0.2` was created with build `14`, updated release notes and App Review Information, and submitted to Apple on 6 December 2026 at 4:35 PM Dubai time. App Store Connect shows **Waiting for Review** (submission `09808112-4413-4441-bf83-3bfde167ba69`). The version is set to release automatically to all users after approval.

## Compact banner update

- [x] Version `1.0.3+15` removes the extra app-rendered `إعلان` caption above the standard AdMob banner to save vertical space. The banner size and ad behavior are unchanged. The interstitial still becomes eligible after three timed rounds reach zero and is shown when the next title is requested, if an ad is loaded; the Account Holder confirmed it works in the current public app.
- [x] Signed build `15` was uploaded and processed by App Store Connect as **Ready to Submit**. Version `1.0.3` has build `15`, updated Arabic release notes, and updated App Review notes.
- [x] Version `1.0.3` was submitted on 10 December 2026 at 11:24 PM Dubai time. App Store Connect shows **Waiting for Review** (submission `a8ce4733-fe8a-405c-b4b9-c90ee54fb7e8`). The update is set to release automatically to all users after approval.
