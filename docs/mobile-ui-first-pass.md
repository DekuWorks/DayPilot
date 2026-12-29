# Mobile UI/UX first pass

## Purpose

This change implements the requested first UI/UX pass in the existing Flutter app. It keeps DayPilot's forest and sage green palette and makes the daily agenda, navigation, and display preferences easier to use. Flutter remains the current mobile implementation; this work does not migrate the app to the separate SwiftUI project.

## Review scope

- Today opens around the day's agenda with a visible create-event action and readable event information.
- Today, Calendar, Tasks, and Insights remain the four primary destinations.
- Secondary dashboard information can be reduced through a calm-layout preference.
- Display preferences provide theme, larger text, and reduced motion without overriding stronger operating-system accessibility settings.
- Existing event data, account/session providers, editing, tasks, and supporting app routes remain connected to their current implementations.

The browser companion uses local sample events and tasks to review the visual direction and interactions. It is not the Flutter app, an App Store build, or a connection to a live DayPilot account. Browser-only sample events and settings do not sync into the mobile app.

## Native verification

Run from a complete repository checkout. CI pins Flutter 3.47.7, the SDK used by the baseline's successful analysis/tests and unsigned iOS build. Android CI selects Temurin Java 17 to avoid the runner's incompatible Java 25 default. Keep SDK upgrades deliberate rather than introducing a framework migration during UI review.

```sh
cd daypilot_flutter
flutter pub get
flutter analyze
flutter test
```

For a simulator or physical device, use the existing local configuration workflow in `daypilot_flutter/README.md` and run with the existing, gitignored `dart-define.json`. Do not commit credentials or replace production configuration for a design review.

The existing Flutter mobile CI workflow runs analysis/tests, an Android debug build, and an iOS build without code signing. The baseline commit `f830004679909cd008b0b8ac5a1e335786eaed08` passed analysis/tests and the unsigned iOS build. Its Android job failed while configuring `device_calendar` 3.9.0 because the plugin did not declare an Android namespace. This branch supplies only that plugin's missing namespace using its existing package identity, before app evaluation. A subsequent Android run accepted the namespace but found that the plugin's Java task targeted 1.8 while its Kotlin task targeted 17. The same plugin-specific block now sets Java source/target compatibility to 17 to match the observed Kotlin target and the app's existing Java 17 configuration. The shim keeps the plugin version, Dart API, manifest permissions, and other subprojects unchanged. Consult the feature branch's current checks for its build result.

The next Android run (`52602431786`) failed while creating the calendar plugin's Java compile task: Java 9+ source requires compileSdk 30 or above. The same plugin-specific compatibility block now floors only that library's compileSdk at 30 through AGP's `finalizeDsl` callback, after the plugin's own DSL is evaluated and before task creation. The existing namespace and Java 17 fixes remain in place. The app's compileSdk, minSdk, targetSdk, permissions, and dependency versions remain unchanged.

### Confirmed results at head 9974bb7

For commit `9974bb7b8a2a82a1759afee5ddd2fa293cad9366`, [Flutter push CI run 52603987763](https://github.com/DekuWorks/DayPilot/actions/runs/52603987763) completed with these results:

| Job | Result |
| --- | --- |
| `analyze-test` | Passed: `flutter analyze` and `flutter test` |
| `build-ios-no-codesign` | Passed: unsigned iOS build |
| `build-android-debug` | Failed: published `device_calendar` 3.9.0 Kotlin sources |

Android now reaches `:device_calendar:compileDebugKotlin`. The published package fails on removed `PluginRegistry.Registrar` references in `DeviceCalendarPlugin.kt` and `CalendarDelegate.kt`, with related legacy registration errors. `CalendarDelegate.kt` also contains a recurrence-frequency `when` that is not exhaustive under the current Kotlin compiler. The CI-installed pub.dev package is the authoritative source for this failure; it differs from the GitHub 3.9.0 tag inspected earlier. Android compatibility work stops at this dependency-source blocker. A separately reviewed plugin source repair or migration is required; no such source/dependency change is included in this UI pass.

The same run reported that `flutter_secure_storage` requires compileSdk 37 while the app uses 36. This remains an unresolved SDK compatibility warning, but the calendar-plugin source errors terminated the recorded build. The app SDK setting remains unchanged.

The general project CI also exposed a time-sensitive founder-hub test fixture. That fixture now supplies the flow's existing test clock, keeping the active-subscription assertion independent of the calendar date. Production entitlement logic and test assertions are unchanged.

## Device acceptance checklist

1. Sign in using an existing test account. Confirm Today displays its real calendar data and that loading, empty, and retry states are understandable.
2. Open an event, edit its time through the existing editor, return to Today, and confirm the updated information. Check create, attendees, and delete behavior without changing permissions.
3. Open each bottom destination and return to Today. Confirm no content or focused control is hidden behind the navigation area.
4. Open Display & comfort. Change the theme, calm layout, larger text, and reduced motion. Restart the app and confirm supported preferences persist.
5. Turn on the operating system's reduced-motion setting. Confirm it remains effective even if the app preference is off.
6. Increase system text size and use a narrow device. Confirm labels, agenda cards, settings, and event details remain readable without clipped controls or horizontal scrolling.
7. Use VoiceOver on iOS and TalkBack on Android. Check reading order, selected tab announcements, switch names/states, event actions, error messages, and focus after navigation.
8. Check calendar sync, notifications, session renewal, and task updates using the existing regression checklist. The UI pass does not replace those release checks.

Android device-calendar import requires a separate permission review before release: the inspected application and plugin manifests do not declare the calendar permissions expected by the existing import service. This UI review does not silently add device permissions. A successful APK build alone does not verify calendar access on a handset.

## Release boundary

Review this work on its feature branch and draft pull request. The browser preview supports design review, and the unsigned iOS CI build verifies compilation. The user has authorized preparing a TestFlight beta for testing and sharing. Actual release signing, App Store Connect upload, Apple processing, and TestFlight availability remain unverified until confirmed by the release workflow and Apple. The device acceptance checks above still apply. Public App Store submission and production rollout remain separate release steps.

Full calendar redesign, AI brief behavior, production deep-link changes, optional 3D artwork, and a complete accessibility audit are later passes. The first pass should establish a clear and reliable everyday mobile experience before those additions.

## Current logo transparency

The shared in-app `assets/branding/logo_mark.png` now uses a transparent cutout of the current green DayPilot D/arrow mark. This removes the baked-in black rectangle on login, signup, and Pilot Brief. The original centered padding is retained approximately; the preview frames the same image in its header. App icons and the separately configured launch-screen background require their own release review and are unchanged in this pass.
