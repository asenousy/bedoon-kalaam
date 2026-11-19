# Bedoon Kalaam: App Store release status

Status as of 19 November 2026, 9:53 AM GST: Apple accepted the [combined submission](https://appstoreconnect.apple.com/apps/6761558086/distribution/reviewsubmissions/details/5bb7f049-f6fa-4520-836d-9727bdff65ff) of iOS `com.asenousy.bedoonkalaam` version `1.0.0` (build `10`) and its first `remove_ads` in-app purchase. **Both items are Waiting for Review; the app is not yet published.** Submission ID: `5bb7f049-f6fa-4520-836d-9727bdff65ff`.

## Ready

- [x] The Apple Developer account and App Store Connect app record use team `QKF759H3TS`. The Account Holder reported accepting the updated Apple Developer Program License Agreement. The membership is active through 9 December 2026.
- [x] A fresh release archive was exported as a 23 MB App Store IPA with Apple's cloud managed distribution signing and uploaded successfully. The archive identifies bundle ID `com.asenousy.bedoonkalaam` and build `10`.
- [x] The Account Holder accepted the updated Paid Apps Agreement, and App Store Connect Business now shows it as **Active** without a new-agreement notice. Banking and tax setup appeared active.
- [x] The Arabic store listing, review contact and notes, 13+ age questionnaire, content-rights declaration, and automatic release after approval are saved. China mainland is excluded from app availability.
- [x] Required [medium iPhone and 13-inch iPad gameplay screenshots](../store-assets/app-store/screenshots/README.md) are uploaded. They are faithful Flutter widget renders at Apple's accepted dimensions; they are not device captures.
- [x] The [support page](https://asenousy.github.io/bedoon-kalaam/), [privacy policy](https://asenousy.github.io/bedoon-kalaam/privacy-policy/), and [data-deletion page](https://asenousy.github.io/bedoon-kalaam/data-deletion/) are live.
- [x] Apple's published App Privacy label lists seven data types: coarse location, device ID, product interaction, advertising data, and crash, performance, and other diagnostics. Device ID remains disclosed as collected and linked for third-party advertising; the app-specific answer for cross-app tracking is **No**. The app requests child-treated, non-personalized ads and disables publisher first-party ID. Google's generic SDK privacy manifest still lists Device ID tracking as a capability, so an Apple follow-up is possible. [Apple's tracking definition](https://developer.apple.com/app-store/app-privacy-details/) · [Google's child-treatment behavior](https://support.google.com/admob/answer/6219315)
- [x] `remove_ads` exists as a non-consumable, priced **AED 7.99 in the UAE** with Apple-calculated comparable prices elsewhere (currently **US$1.99** in the US). The updated, opaque [iPad review image](../store-assets/app-store/screenshots/ipad-iap-review-no-price.jpg) shows the purchase without the old US$0.99 price. Apple's scheduled 3 December 2026 automatic price changes affect Colombia and Türkiye, not the UAE.
- [x] The purchase review screenshot and notes are saved. Build `10` is attached to app version `1.0.0`. App Store Connect shows the app version and `remove_ads` together as **Waiting for Review**.

## While Apple reviews

- Watch the [review submission](https://appstoreconnect.apple.com/apps/6761558086/distribution/reviewsubmissions/details/5bb7f049-f6fa-4520-836d-9727bdff65ff) and the account email for Apple's decision or requests. The release option is automatic availability after approval.
- If Apple asks about the privacy label, explain the app-specific non-personalized, child-treated AdMob requests and the disabled publisher first-party ID. Google's generic SDK privacy manifest lists Device ID tracking as a capability, so Apple may ask for clarification.

## After approval

- Once the App Store listing is public, link that listing to the iOS app in AdMob and wait for AdMob's app review. Ad serving is currently limited while AdMob lists the app as requiring review.
- Confirm that the app and `remove_ads` become available in the App Store after Apple approval. There is no Google Play 12-tester gate for this Apple submission.
