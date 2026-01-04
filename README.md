# Welcome to your Expo app 👋

This is an [Expo](https://expo.dev) project created with [`create-expo-app`](https://www.npmjs.com/package/create-expo-app).

## Get started

1. Install dependencies

   ```bash
   npm install
   ```

2. Start the app

   ```bash
    npx expo start
   ```

In the output, you'll find options to open the app in a

- [development build](https://docs.expo.dev/develop/development-builds/introduction/)
- [Android emulator](https://docs.expo.dev/workflow/android-studio-emulator/)
- [iOS simulator](https://docs.expo.dev/workflow/ios-simulator/)
- [Expo Go](https://expo.dev/go), a limited sandbox for trying out app development with Expo

You can start developing by editing the files inside the **app** directory. This project uses [file-based routing](https://docs.expo.dev/router/introduction).

## Google AdMob

Google Mobile Ads are configured through [`react-native-google-mobile-ads`](https://invertase.io/oss/react-native-google-mobile-ads):

1. Replace the sample IDs inside `app.json`:
   - `plugins[].options.androidAppId` / `iosAppId` must match the AdMob App IDs from the AdMob console.
   - `extra.adMob.androidBannerId` / `iosBannerId` should contain the **banner ad unit IDs** that the React component will load at runtime.
2. After changing the IDs, run a dev client or a prebuild (`npx expo prebuild`) so the native manifests are regenerated, then open the project with `expo run:android`, `expo run:ios`, or an EAS build. (AdMob will not load inside Expo Go.)
3. During development the app automatically falls back to Google’s test ad unit IDs to keep you compliant with AdMob policies. Once you provide real IDs the production build will use them automatically.

## Get a fresh project

When you're ready, run:

```bash
npm run reset-project
```

This command will move the starter code to the **app-example** directory and create a blank **app** directory where you can start developing.

## Learn more

To learn more about developing your project with Expo, look at the following resources:

- [Expo documentation](https://docs.expo.dev/): Learn fundamentals, or go into advanced topics with our [guides](https://docs.expo.dev/guides).
- [Learn Expo tutorial](https://docs.expo.dev/tutorial/introduction/): Follow a step-by-step tutorial where you'll create a project that runs on Android, iOS, and the web.

## Join the community

Join our community of developers creating universal apps.

- [Expo on GitHub](https://github.com/expo/expo): View our open source platform and contribute.
- [Discord community](https://chat.expo.dev): Chat with Expo users and ask questions.
