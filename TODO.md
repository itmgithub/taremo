# TODO.md

What still has to be done, tested or decided. Finished items are not in this list; they are in the
git history.

**Status (December 25, 2026):** v1.0 is ready for a public test. The alarms have been tested on a real
iOS and a real Android device; the combinations below that were not part of that are still open.

## To do by hand on real devices

- [ ] **Alarm test matrix** (DEVELOPER.md §11, how to in §12): foreground, background, force-closed,
  after a reboot without opening the app, Doze, airplane mode, repeats (also with another interval
  and number of times), no more repeats after scanning, and at most 1 minute off. On Android 11,
  Android 16 (the app targets 16), iOS 15 and the latest iOS; preferably also on a Samsung or Xiaomi
  (aggressive battery saving).
- [ ] iOS: check the alarm sound (`alarm.caf`) and the background task (`BGAppRefreshTask`), the
  latter in Xcode with *Debug → Simulate Background Fetch*.
- [ ] Compare every screen with the system apps (Settings, Clock) and fix differences in margins, font
  sizes, dividers, haptics and animations. Goal: a tester who does not know cannot tell that it is
  not a native app.
- [ ] iOS: set a password, delete the app and install it again; Settings must then open without a
  password.
- [ ] Make and restore a backup on a real iPhone and Android phone (save to Files / iCloud Drive and
  Downloads / Google Drive; restore a demo file from `docs/demo/`).
- [ ] Go through the app on a real iPad (portrait and landscape); Apple also tests it on iPad.
- [ ] Go through the app with VoiceOver and TalkBack (the automated test checks labels and tap target
  sizes, but not the order and what is read aloud).

## Release

- [ ] Android: create the upload keystore and fill in `android/key.properties`; keep a backup of the
  keystore and passwords.
- [ ] iOS: check the signing in Xcode (team `ZK4YZJY9CM`), register bundle ID `nl.notmi.taremo` and
  check that *Time Sensitive Notifications* is on.
- [ ] Publish the privacy policy (`taremo-privacy-policy.md`) at a public URL and enter that URL in
  both stores.
- [ ] Check the screenshots (made by `tool/screenshots.sh`) and upload them with the store artwork.
  Optional: a screenshot of the alarm notification on the lock screen, from a real device.
- [ ] Decide or supply what is still open for the stores: price, countries, support URL, phone
  number for App Review and the trader status for the EU (DSA).
- [ ] Fill in and submit Play Console: store listing, declarations for `USE_EXACT_ALARM` and
  full-screen intent, Data safety, content rating, target audience.
  If `USE_EXACT_ALARM` is refused: remove it from the manifest **and** remove
  `maxSdkVersion="32"` from `SCHEDULE_EXACT_ALARM` (otherwise the app has no exact alarms on
  Android 13+).
- [ ] Fill in and submit App Store Connect: App Privacy "Data Not Collected", age rating 4+, note for
  App Review.
- [ ] Raise the version in `pubspec.yaml` and add a git tag (DEVELOPER.md §16).

## Known technical points

- [ ] Update `workmanager_android` from 0.10.9 to 0.10.10 (released December 23, 2026) and test the
  background task again. 0.10.9 still applies the Kotlin Gradle Plugin while AGP 9's built-in Kotlin
  is off (the Flutter default), and Flutter will drop support for that "in a future version". 0.10.10
  no longer applies it (upstream issue #747).

## Later / ideas (outside the current scope)

- [ ] iOS 26+: **AlarmKit** for real alarms that also sound when the iPhone is on silent (native Swift
  bridge)
- [ ] Unlock with Face ID / fingerprint (`local_auth`)
- [ ] Complete tasks with an **NFC tag** as an alternative to QR. In the task editor, a **Scan NFC tag**
  button next to the text field takes the code over from the tag, just like **Scan QR code** does for a
  QR code task, so it never has to be typed over. To decide: use the text on the tag or its serial
  number (the latter also works with an empty tag).
- [ ] Home screen widget with the next task
- [ ] More languages
- [ ] Statistics (percentage on time per task/week)
- [ ] Choose your own alarm sound
- [ ] Add single tasks through sharing: for example, you get a task file by email and share it with
  taremo (share menu on iOS and Android), after which the task is added. To decide: how this works
  with the password for Settings (ask for it before adding the task?).
- [ ] Complete a task with a **time-based QR code**, calculated like TOTP (RFC 6238): a secret per
  task, time steps of 30 seconds, HMAC (with the `cryptography` package already in use). Another
  device or screen shows the changing QR code; taremo only accepts the code of the current step
  (±1 step for clock differences), so a photo of the QR code no longer works later. Works without
  internet. To decide: how the secret gets onto the device that shows the QR code (scan it once
  during setup?) and what happens if the clock of either device is off.
- [ ] Complete a task with a **one-time code**: a variant of the existing task code (which is fixed)
  that works only once, for example HOTP (RFC 4226) or a list of codes made in advance. To decide:
  where the other person gets the code (own device, printout), and whether this is connected to the
  password for Settings.
