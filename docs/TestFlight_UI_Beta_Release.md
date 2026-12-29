# DayPilot UI beta: build and upload to TestFlight

This guide covers the existing Flutter app in `daypilot_flutter/`. Use the manual **Flutter release** workflow in `.github/workflows/flutter_release.yml`. The separate SwiftUI project is not part of this release.

## Current status

The workflow is prepared for review. It has not yet signed, uploaded, or processed this UI beta with Apple's services. GitHub/App Store Connect sign-in, repository signing secrets, and an available build number still need verification. A passing unsigned iOS build does not prove that distribution signing works.

The workflow can export a signed IPA, or optionally validate and upload it to App Store Connect for TestFlight processing. It does not submit an App Store review, assign beta groups, invite testers, or create a public testing link. Upload success must be followed by checking Apple's processing status.

## App identity to preserve

| Setting | Value |
| --- | --- |
| Main bundle | `com.dekuworks.daypilot` |
| Widget bundle | `com.dekuworks.daypilot.widgets` |
| Apple team | `KR52VK4ZKR` |
| Main App Store profile | `DayPilot App Store` |
| Widget App Store profile | `DayPilot Widgets App Store` |
| Shared App Group | `group.com.dekuworks.daypilot` |
| Authentication URL scheme | `com.daypilot.daypilot` |
| App Store Connect record in repository docs | DayPilot Daily, app ID `6798407960`; confirm in the signed-in account |

The auth scheme intentionally differs from the app bundle ID. Do not rename it during release preparation.

## Required repository secrets

Configure these in GitHub **Settings → Secrets and variables → Actions**. Keep the values out of chat, issue bodies, logs, and the repository.

| Secret name | Required for | Contents |
| --- | --- | --- |
| `FLUTTER_DART_DEFINES_JSON` | Every iOS build | JSON object containing only the required and optional client fields listed below |
| `IOS_DISTRIBUTION_CERTIFICATE_BASE64` | Every iOS build | Base64 of the distribution certificate and private key exported as a `.p12` |
| `IOS_DISTRIBUTION_CERTIFICATE_PASSWORD` | Password-protected `.p12` | The export password; an empty value is valid only if the `.p12` itself uses an empty password |
| `IOS_PROVISIONING_PROFILE_BASE64` | Every iOS build | Base64 of the main app's App Store distribution `.mobileprovision` |
| `IOS_WIDGET_PROVISIONING_PROFILE_BASE64` | Every iOS build; newly required | Base64 of the widget's separate App Store distribution `.mobileprovision` |
| `APP_STORE_CONNECT_API_KEY_ID` | Upload enabled | App Store Connect team API key ID with access to this app |
| `APP_STORE_CONNECT_API_ISSUER_ID` | Upload enabled | The issuer UUID for that API key |
| `APP_STORE_CONNECT_API_KEY_CONTENT` | Upload enabled | Complete multiline `.p8` private-key content |

Both profiles must be unexpired, use the existing team/bundle/profile names, include the shared App Group, and authorize the distribution certificate. The main profile also needs Sign in with Apple. The workflow validates profile metadata, then Xcode and Apple perform the actual signing/upload checks. Do not substitute development or ad hoc profiles.

The production define allowlist follows `daypilot_flutter/lib/core/config/daypilot_env.dart`:

- Required: `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `DAYPILOT_API_URL`.
- Optional Firebase client fields: `FIREBASE_PROJECT_ID`, `FIREBASE_API_KEY`, `FIREBASE_MESSAGING_SENDER_ID`, `FIREBASE_ANDROID_APP_ID`, `FIREBASE_IOS_APP_ID`, `FIREBASE_STORAGE_BUCKET`.

All supplied values must be strings; surrounding whitespace is trimmed before validation and writing the build configuration. Unknown names are rejected. Use a `sb_publishable_` key or a legacy JWT whose payload declares `role: anon` for `SUPABASE_ANON_KEY`. Secret keys, service-role JWTs, user-session JWTs, and unrecognized key formats are rejected. The JWT payload check only catches configuration mistakes; it does not verify the signature or authenticate the key. Never put backend secrets or private AI-provider keys in a mobile binary. These checks do not prove API reachability, key validity, row-level security, or account permissions.

## Release steps

1. Sign into the correct GitHub and Apple accounts. Confirm membership in team `KR52VK4ZKR`, the DayPilot app record, and API-key permissions. Apple's permitted upload roles include Account Holder, Admin, App Manager, and Developer.
2. Check the exact candidate commit's Flutter analysis/tests and unsigned iOS build. This workflow pins Flutter **3.47.7**, matching mobile CI. It also checks for Xcode 26+ and an iOS 26+ SDK under Apple's current requirements.
3. In App Store Connect, inspect the intended marketing version and the latest uploaded builds. Choose an unused positive integer build number higher than the previous build for that version. No free build number has been assumed or reserved by this work.
4. Open **Actions → Flutter release → Run workflow**. Select the reviewed candidate branch and confirm its head commit before running.
5. Set the inputs below. For this iOS beta, turn Android off. Leave upload off if you want only a signed IPA; turn it on to authorize Apple validation and upload during that run.
6. Inspect the run. It validates inputs/configuration, installs both profiles, aligns the app/widget versions in the ephemeral checkout, builds the signed IPA, and verifies its bundle/version/auth-callback metadata. The `daypilot-ios-ipa` artifact is retained for seven days.
7. If upload was enabled, confirm that **Validate IPA with App Store Connect** and **Upload IPA for TestFlight processing** succeeded. Then open TestFlight in App Store Connect and wait for processing to complete. Resolve any processing, export-compliance, contract, or account issue shown there.
8. Install the processed build through the intended internal testing group and complete the checks below. Group changes, external beta review, invitations, and public links are separate actions; confirm the intended audience before sharing.

| Manual input | Value |
| --- | --- |
| `build_android` | `false` for this iOS-only release |
| `build_ios` | `true` |
| `ios_version` | Explicit `major.minor.patch` value confirmed in App Store Connect |
| `ios_build_number` | Explicit unused positive integer; workflow accepts up to 18 digits |
| `upload_ios_to_testflight` | `false` exports only; `true` validates and uploads |

GitHub's form cannot make an input conditionally required. The version/build fields therefore remain optional for Android-only runs, but the iOS job rejects missing or invalid values. It also rejects upload requests with `build_ios` disabled.

### How version alignment works

`pubspec.yaml` is not changed or guessed. Flutter receives the explicit `--build-name` and `--build-number` inputs. In the ephemeral Actions checkout, a bounded script updates only existing `CURRENT_PROJECT_VERSION` and `MARKETING_VERSION` assignments in the Xcode project so the widget and app agree. Bundle IDs, team, entitlements, signing identities, and profile names remain intact. An ephemeral export-options copy disables automatic version/build management so Xcode does not choose a different number. The exported IPA is checked again for matching app/widget versions and the existing auth scheme. These temporary edits are never committed or pushed.

## What to test on the installed UI beta

- Sign in with the existing supported methods and confirm the in-app return from authentication.
- Open Today, Calendar, Tasks, and Insights; confirm actual account data loads, refresh works, and sign-out still works.
- Create an event, open its details, edit its time, and return to the agenda. Use a disposable test event for deletion.
- Open **Display & comfort** at `/settings/accessibility`. Check Calm layout, Device/Larger/Largest text, and Match device/Light/Dark appearance. Close and reopen the app to verify persistence.
- Test VoiceOver labels, selected tabs, radio choices, switch states, focus order, and the separate section headings. Use device accessibility text sizes, including a small-screen iPhone, and check for clipped text or obstructed actions.
- Turn on iOS Reduce Motion. Confirm the app follows the device setting even when its own Reduce motion switch is off. Verify disclosures, page changes, and feedback.
- Check the widget installs, displays the expected account snapshot, and still opens the correct app. Check calendar permissions and notification behavior that this release depends on.
- Exercise offline, expired-session, loading, empty, and error states. Report device/OS, build version, steps, expected result, and observed result without including credentials or private calendar contents.

## Remaining gates and failure handling

Credential presence/validity, certificate-to-profile matching, an unused build number, a successful signed export, Apple validation, upload, processing, and physical-device acceptance remain unverified until the authorized run and device checks occur. An upload command completing does not mean the build is ready for testers.

If an upload fails or its result is ambiguous, inspect App Store Connect before retrying; do not blindly upload a second copy or guess another number. If signing fails, correct the supplied certificate/profiles or account permissions while preserving the app identity. If only artifact export was requested, no Apple upload occurs.

The Android job is unchanged by this repair. This guide does not repair or certify its independent release path.

## Official references

- [Apple: Upload builds](https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds/) — supported upload tools, roles, processing, and current Xcode requirements.
- [Apple: Xcode build settings](https://developer.apple.com/documentation/xcode/build-settings-reference) — version/build setting definitions.
- [Apple: CFBundleVersion](https://developer.apple.com/documentation/bundleresources/information-property-list/cfbundleversion) — build version format.
- [Apple: Xcode 16 release notes](https://developer.apple.com/documentation/xcode-release-notes/xcode-16-release-notes) — current provisioning-profile storage location.
- [GitHub: Install signing material on macOS runners](https://docs.github.com/en/actions/how-tos/deploy/deploy-to-third-party-platforms/sign-xcode-applications).
- [Flutter: Build and release an iOS app](https://docs.flutter.dev/deployment/ios).
- [Supabase: API keys](https://supabase.com/docs/guides/getting-started/api-keys) — client publishable/anon keys and backend-only secret/service-role keys.

Apple currently documents `xcrun altool` for app validation and upload. Its separate notarization deprecation does not mean iOS App Store uploads use `notarytool`.
