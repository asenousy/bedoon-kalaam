# GitHub Actions builds and test deployments

`Test builds` runs on pushes and pull requests. It checks the Flutter project,
builds an Android debug AAB on Ubuntu, and builds an unsigned iOS simulator app
on GitHub's standard `xcode-27` runner. The artifacts are retained for seven
days. These builds have no store credentials and are not store releases.

The two test deployment workflows are **manual only** and run only from `main`:

- `Deploy to Play internal testing` builds with the existing Play upload key and
  uploads only to the `internal` testing track.
- `Upload to TestFlight` signs an IPA and uploads it to App Store Connect for
  TestFlight processing. It does not submit an App Store version for review.
  A TestFlight group with automatic distribution enabled may make a processed
  build available to its testers automatically.

## GitHub environment setup

In the repository's **Settings → Environments**, create `play-internal` and
`testflight`. Restrict both to the `main` branch. Set a required reviewer for
each environment if you want a second approval before its secrets are released.
Keep the repository's `main` branch protected against unreviewed workflow edits.

Add the following **environment secrets**, not files in the repository:

| Environment | Secret | Value |
| --- | --- | --- |
| `play-internal` | `ANDROID_UPLOAD_KEYSTORE_BASE64` | Base64 of the existing Play upload `.jks` |
| `play-internal` | `ANDROID_UPLOAD_STORE_PASSWORD` | Keystore password |
| `play-internal` | `ANDROID_UPLOAD_KEY_PASSWORD` | Key password |
| `play-internal` | `ANDROID_UPLOAD_KEY_ALIAS` | Key alias |
| `play-internal` | `REVIEW_ACCESS_CODE` | Existing reviewer code used for release builds |
| `play-internal` | `GOOGLE_PLAY_SERVICE_ACCOUNT_JSON` | Service account JSON, scoped in Play Console to this app and testing-track releases only |
| `testflight` | `IOS_DISTRIBUTION_P12_BASE64` | Base64 of an Apple Distribution `.p12` with its private key |
| `testflight` | `IOS_DISTRIBUTION_P12_PASSWORD` | Password set when exporting the `.p12` |
| `testflight` | `IOS_APP_STORE_PROFILE_BASE64` | Base64 of the App Store provisioning profile for `com.asenousy.bedoonkalaam` and team `QKF759H3TS` |
| `testflight` | `ASC_API_KEY_ID` | App Store Connect API key ID |
| `testflight` | `ASC_API_ISSUER_ID` | App Store Connect API issuer ID |
| `testflight` | `ASC_API_KEY_P8_BASE64` | Base64 of the API key `.p8` |

Base64 is an encoding for GitHub secret entry, **not encryption**. GitHub stores
the values as encrypted Actions secrets. On macOS, copy a file's encoded value
directly into the clipboard with `base64 -i /path/to/file | pbcopy`; paste it
into the matching GitHub secret. Do this only for files you trust. Do not paste
secrets into issues, chat, logs, or pull requests.

Create the Google Play service account in a Google Cloud project, enable the
Google Play Android Developer API, and invite the service account in the Play
Console account that owns this app. Grant it `View app information (read-only)`
and `Release apps to testing tracks` for Bedoon Kalaam only. Do not grant
account-wide or production release permissions. Create a team App Store Connect
API key with the Developer role for build uploads. Team keys can access all apps
on that Apple team, so keep the key in the `testflight` environment and
restrict access to that environment. The iOS certificate and profile must
match the app and team.

## Running a deployment

Run a deployment workflow from GitHub's **Actions** tab, select `main`, and
enter a fresh positive `build_number` higher than the highest number already
uploaded for that platform. Reusing an uploaded number will fail.
The workflow uses the version name in `pubspec.yaml` and overrides only the
build number. Review the resulting release in Play Console or TestFlight.
If Apple has already approved that version, increase the version name in
`pubspec.yaml` before uploading another TestFlight build.

Neither test workflow can select a production Play track or submit an App Store
version. See the separate production workflow below.

## Production submission

Before running **Store production release**, create two separate GitHub
environments under **Settings → Environments**: `app-store-production` and
`play-production`. Restrict both to `main`. Add these **environment secrets**:

| Environment | Secrets | Access |
| --- | --- | --- |
| `app-store-production` | `ASC_API_KEY_ID`, `ASC_API_ISSUER_ID`, `ASC_API_KEY_P8_BASE64` | A new App Store Connect team API key with the App Manager role. The existing Developer key remains in `testflight` for uploads. Apple does not allow changing a team key's role after creation. |
| `play-production` | `GOOGLE_PLAY_SERVICE_ACCOUNT_JSON` | JSON key for a separate service account granted **View app information (read-only)** and **Release to production, exclude devices, and use Play App Signing** for Bedoon Kalaam in Play Console. Keep the testing-only service account in `play-internal`. |

Do not copy production credentials into the test environments or commit them.
Apple team keys can access other apps on that team; store the App Manager key
only in the restricted production environment. A repository push cannot trigger
production; the workflow requires a manual dispatch and an exact confirmation
string. Anyone able to dispatch the workflow on `main` can request a release,
so protect `main` and review changes to workflows and release scripts before
merging. Add required environment reviewers if your GitHub plan supports them.

In Actions choose **Store production release** and run it from `main` once per
store.

1. Select `ios` or `android`, enter the version and uploaded build number, and
   leave confirmation blank. Check the result before submitting. Apple checks
   are read-only. Play opens and discards an edit. Avoid overlapping Play edits
   with the same service account, including internal uploads, since starting a
   new edit can invalidate an earlier one. Checks do not prove write permission;
   the old test-only keys passed checks but received HTTP 403 on submission.
2. For submission, enter release notes (up to 500 characters) and type
   `RELEASE ios 1.0.7 23` or `RELEASE android 1.0.7 23` with the corresponding
   values. A push never triggers production. Release notes are visible in
   workflow inputs. Never enter credentials there.
3. Verify review and publication status in each store. For iOS the workflow
   creates a version with automatic release after approval or keeps the existing
   draft's release settings. It fills empty What's New fields in all locales
   with the supplied text and submits that version alone. Prepare translations,
   privacy disclosures, export compliance and review information in App Store
   Connect first. If a submission fails, inspect the draft and any pending
   review submission before retrying. Apple may retain partial edits.
4. Android promotes only the specified completed internal version code to a
   **full production rollout**. The version string labels the release. Play
   identifies the binary by code. Notes use the default store language.
   Check Publishing overview for review or managed publishing steps.

A 403 from either store means its production credential is missing the
corresponding permission or the store has another access restriction. Review
the production environment secret and its store-side role; changing the
GitHub workflow's `contents: read` permission will not grant store access.
