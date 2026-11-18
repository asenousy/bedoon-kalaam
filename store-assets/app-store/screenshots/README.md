# App Store screenshots

The large iPhone image is 1320 × 2868 pixels, the medium iPhone image is 1206 × 2622 pixels, and the iPad image is 2064 × 2752 pixels. All deliverables are opaque RGB JPEGs with no alpha channel or promotional overlay.

| File | Screen | Capture method |
| --- | --- | --- |
| `iphone-02-gameplay.jpg` | Family-play movie prompt «علاء الدين» and round timer | Flutter widget render |
| `iphone-03-gameplay-medium.jpg` | Same family-play prompt at the required medium iPhone size | Flutter widget render |
| `ipad-02-gameplay.jpg` | Same family-play prompt on a 13-inch iPad canvas | Flutter widget render |

The gameplay images were rendered from the app's `HomeScreen` widget at native logical sizes (440 × 956 at 3× for large iPhone; 402 × 874 at 3× for medium iPhone; 1032 × 1376 at 2× for iPad), using the real catalog title «علاء الدين» and iOS Arabic/Material icon fonts. They were not cropped, stretched, or reconstructed from Android screenshots. The renderer used a minor profile and disabled platform ads to capture the UI deterministically. **These images are widget renders, not device captures.** Check the final app on physical devices for system bars, fonts, ads, and layout before submission.

**Recommended upload set:** `iphone-03-gameplay-medium.jpg` for the medium iPhone slot and `ipad-02-gameplay.jpg` for the 13-inch iPad slot. The large iPhone image can be used if App Store Connect asks for that size too. One gameplay screenshot per required size meets Apple's minimum and keeps the submitted set focused on the app in use. If age-gate screenshots are later added, add enough additional gameplay screenshots so a majority of each device-size set shows gameplay, per [Apple's screenshot review guidance](https://developer.apple.com/help/app-review/guideline-reference/2-3-3-screenshots/). See [accepted screenshot sizes](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/).
