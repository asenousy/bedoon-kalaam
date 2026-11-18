# Bedoon Kalaam: App Store release status

Status as of 18 November 2026: Apple accepted the upload of iOS `com.asenousy.bedoonkalaam`, version `1.0.0` (build `10`), and is processing the build. **The app and its first in-app purchase have not been submitted to App Review or published.**

## Ready

- [x] The Apple Developer account and App Store Connect app record use team `QKF759H3TS`. The Account Holder reported accepting the updated Apple Developer Program License Agreement. The membership is active through 9 December 2026.
- [x] A fresh release archive was exported as a 23 MB App Store IPA with Apple's cloud managed distribution signing and uploaded successfully. The archive identifies bundle ID `com.asenousy.bedoonkalaam` and build `10`.
- [x] The Arabic store listing, review contact and notes, 13+ age questionnaire, content-rights declaration, and automatic release after approval are saved. China mainland is excluded from app availability.
- [x] Required [medium iPhone and 13-inch iPad gameplay screenshots](../store-assets/app-store/screenshots/README.md) are uploaded. They are faithful Flutter widget renders at Apple's accepted dimensions; they are not device captures.
- [x] The [support page](https://asenousy.github.io/bedoon-kalaam/), [privacy policy](https://asenousy.github.io/bedoon-kalaam/privacy-policy/), and [data-deletion page](https://asenousy.github.io/bedoon-kalaam/data-deletion/) are live.
- [x] Apple's published App Privacy label lists seven data types: coarse location, device ID, product interaction, advertising data, and crash, performance, and other diagnostics. Device ID remains disclosed as collected and linked for third-party advertising; the app-specific answer for cross-app tracking is **No**. The app requests child-treated, non-personalized ads and disables publisher first-party ID. Google's generic SDK privacy manifest still lists Device ID tracking as a capability, so an Apple follow-up is possible. [Apple's tracking definition](https://developer.apple.com/app-store/app-privacy-details/) · [Google's child-treatment behavior](https://support.google.com/admob/answer/6219315)
- [x] `remove_ads` exists as a non-consumable, priced **AED 7.99 in the UAE** with Apple-calculated comparable prices elsewhere (currently **US$1.99** in the US). The updated, opaque [iPad review image](../store-assets/app-store/screenshots/ipad-iap-review-no-price.jpg) shows the purchase without the old US$0.99 price. Apple's scheduled 3 December 2026 automatic price changes affect Colombia and Türkiye, not the UAE.

## Remaining before review

1. **Verify the Paid Apps Agreement:** The Account Holder reported accepting the separate updated agreement, but App Store Connect still showed “outdated” on the next `remove_ads` save attempt. Refresh [App Store Connect Business](https://appstoreconnect.apple.com/business/) and confirm the Paid Apps Agreement is Active without “New Agreement Available”; allow for Apple to update its status. Banking and tax setup previously appeared active. [Apple agreements](https://developer.apple.com/help/app-store-connect/manage-agreements/sign-and-update-agreements/)
2. Wait for build `10` to finish Apple processing, then attach **build 10** to version `1.0.0`. Do not select older builds `5`–`9`.
3. In `remove_ads` Review Information, the opaque `ipad-iap-review-no-price.jpg` has been uploaded and is previewing correctly, but **Save is still blocked by the Paid Apps Agreement notice**. Save after the agreement status updates, then add the item back to the draft review submission. The item was temporarily removed from the draft to unlock its screenshot field; the product itself was not deleted. [Apple's IAP screenshot requirement](https://developer.apple.com/help/app-store-connect/reference/in-app-purchases-and-subscriptions/in-app-purchase-information/)
4. Verify the final build's export-compliance answer and review metadata, then add **the app version and `remove_ads` together** to App Review. The current release option is automatic availability after approval. [First IAP submission rule](https://developer.apple.com/help/app-store-connect/manage-submissions-to-app-review/submit-an-in-app-purchase/)

Codex's in-app browser access to `appstoreconnect.apple.com` was blocked by a saved permission during the final verification. The Account Holder must restore that access for assisted submission, or complete these App Store Connect steps directly.

## After approval

- Once the App Store listing is public, link that listing to the iOS app in AdMob and wait for AdMob's app review. Ad serving is currently limited while AdMob lists the app as requiring review.
- Apple may review the app before it becomes available; there is no Google Play 12-tester gate for this Apple submission.
