# Local copy of device_calendar 3.9.0

Copied from https://pub.dev/packages/device_calendar/versions/3.9.0 (licence in `LICENSE`).

Why: 3.9.0 no longer builds for Android. It has no Gradle namespace and uses the
Flutter v1 plugin registrar, which Flutter has removed. Releases from 4.3.0 need
`timezone` 0.9, and this app uses 0.11.

Changed, Android only:

- `android/build.gradle`: namespace, current SDK, Java and Kotlin 17.
- `AndroidManifest.xml`: no `package` attribute.
- `DeviceCalendarPlugin.kt`, `CalendarDelegate.kt`: v2 embedding, and one exhaustive `when`.

`ios/` and `lib/` are identical to 3.9.0. The example, tests and Gradle wrapper were left out.

Go back to the pub.dev package once a release supports `timezone` 0.11.
