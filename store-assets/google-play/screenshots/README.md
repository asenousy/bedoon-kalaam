# Google Play phone screenshots

Both images are Flutter widget renders at a 360 × 720 logical-pixel phone size, exported as opaque 1080 × 2160 JPEGs. They are **not Android device captures** and have no promotional overlay or device frame.

- `01-gameplay.jpg`: the current family-play game screen with the real catalog title «علاء الدين», category, timer, and game controls.
- `02-time-up.jpg`: the current `HomeScreen` after its two-minute countdown ends, showing the time-up banner, the same real catalog title, and the skip control. It was rendered from the live widget tree with local Arabic, Roboto, and Material icon fonts; no purchase state or price was simulated.

Both images were visually checked for readable Arabic. Widget renders omit Android system bars and live ads. Check the screens on a physical Android device before production release and replace an image if its font rendering, layout, or ad presentation differs materially.
