# App Store Connect listing draft

Draft for the iOS app `com.asenousy.bedoonkalaam`. The app interface and title prompts are in Arabic. Use the final App Store Connect age rating from Apple's questionnaire; this draft does not set one.

Apple limits the localized app name and subtitle to 30 characters each, the description to 4,000 characters, and keywords to 100 bytes. Keywords are comma-separated. See [App information](https://developer.apple.com/help/app-store-connect/reference/app-information/app-and-compliance-information/) and [Platform version information](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information/).

## Arabic (ar)

**App name:** بدون كلام

**Subtitle:** لعبة تمثيل أفلام ومسلسلات

**Keywords:** تخمين,تمثيل,أفلام,مسلسلات,عائلة,أصدقاء

**Description:**

«بدون كلام» لعبة جماعية لتخمين عناوين الأفلام والمسلسلات بالعربية. يظهر عنوان على الشاشة؛ مثّله بالإشارات والحركات ليخمنه الآخرون قبل انتهاء الوقت.

اختر الأفلام أو المسلسلات أو كليهما، واضبط مدة الجولة. احصل على عنوان عشوائي، وابدأ العد التنازلي عندما تكونون جاهزين، أو تخطَّ العنوان للحصول على آخر.

تبدأ اللعبة مباشرةً بمجموعة العناوين المناسبة للعب العائلي. ويمكن للبالغين اختيار الكتالوج الكامل من الإعدادات عندما لا يشاركهم قاصرون أو يشاهدون الشاشة، بعد إدخال شهر وسنة ميلاد أصغر شخص في الجلسة.

العناوين محفوظة داخل التطبيق، ويمكن اللعب واستخدام المؤقت دون اتصال بالإنترنت. ينبهك التطبيق بالصوت، وبالاهتزاز إذا كان جهازك يدعمه، عند انتهاء الوقت.

يحتوي التطبيق على إعلانات. تتوفر عملية شراء اختيارية لمرة واحدة لإزالتها، ويمكن استعادة الشراء السابق.

## English (en)

**App name:** Bedoon Kalaam

**Subtitle:** Arabic movie & TV charades

**Keywords:** acting,guessing,party,family,film,series,friends

**Description:**

Bedoon Kalaam is a group charades game for guessing Arabic movie and TV titles. A title appears on screen; act it out without saying it while everyone else guesses before time runs out.

Choose movies, TV series, or both, and adjust the round timer. Draw a random title, start the countdown when you are ready, or skip to another title.

The game opens directly with the family-play title selection. Adults can choose the full catalog in Settings when no minors are playing or watching, after entering the birth month and year of the youngest person in the session.

Titles are included with the app, so gameplay and the timer work offline. The app plays a sound when time is up and vibrates if your device supports it.

The app contains ads. An optional one-time purchase removes them, and previous purchases can be restored. The interface and title prompts are in Arabic.

## Shared fields

- **Support URL:** https://asenousy.github.io/bedoon-kalaam/
- **Privacy Policy URL:** https://asenousy.github.io/bedoon-kalaam/privacy-policy/
- **Support email:** hanounasoft+bedoon-kalaam@hotmail.com
- **In-app purchase:** `remove_ads` (non-consumable). A global price change was saved in App Store Connect on 18 November 2026: AED 7.99 in the UAE, with Apple-comparable prices elsewhere (US$1.99 in the United States at the time of the change). Apple may later adjust non-base-country prices for tax or exchange rates. Submit it with the first app version as required.

Verify the public support and privacy pages contain the current policy before submitting the listing. The live pages may lag the local files in this repository.

## App Review notes draft

The app requires no account and opens directly into the family-play catalog; there is no birth-date screen at launch. Choose a category and timer, tap Ready to draw a title, and tap Ready again to start the countdown. For the optional Remove Ads purchase and Restore Purchases, open Settings (gear icon). Remove Ads is a one-time non-consumable with product ID `remove_ads`; App Store purchase controls apply. To enable the full catalog, choose its switch in Settings and enter the birth month and year of the youngest person in the session. This answer is not stored. Gameplay and the title catalog work offline, but ads and the purchase need network and store access.

For Apple's Guideline 2.1 request, attach an unedited recording of the submitted build running on a physical iPhone with the latest iOS. Begin at the Home Screen, launch the app, show a normal round, Settings, and the Remove Ads sandbox purchase and result. Add the device model and iOS version to the final Notes before resubmitting.

If the submitted build includes a `REVIEW_ACCESS_CODE`, add the actual code to these notes before submission. Open Settings, scroll to “رمز العرض التوضيحي” (Demo Code), enter the code, and tap “تفعيل وضع العرض” (Activate Demo). This previews the ad-free experience for the current session only; it does not make a purchase or change purchase ownership. Do not submit the placeholder or put the code in this repository.

Use the [prepared iPhone and iPad gameplay images](../store-assets/app-store/screenshots/README.md) for the public listing after checking them against the final signed build. The existing Google Play screenshots are not sized for App Store Connect, and the existing Remove Ads image is for in-app purchase review rather than the main listing. See [Apple's screenshot specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/) and [screenshot review guidance](https://developer.apple.com/help/app-review/guideline-reference/2-3-3-screenshots/).
