# Validation results

22 December 2026, on Linux x86_64 without a phone, an Android emulator, a Mac or public servers. The core was compiled with `-O0`, message and file servers were built from the simplexmq commit in `cabal.project` and ran on the same computer.

"Baseline" is SimpleX Chat v7.1.10 without changes, built and tested first.

## Passed

| What | Baseline | Zenvira |
|---|---|---|
| Core library, command line client | builds | builds |
| Message server and file server (not changed) | build | the same servers |
| Android (both flavors) and desktop Kotlin code | compiles | compiles |
| Core test suite | not run as a whole | 1990 tests, 42 of them marked as pending by the suite; see [below](#failures-in-the-core-test-suite) |
| `scripts/zenvira/smoke-test.mjs`: profiles, one-time link, security code, messages both ways, offline delivery, image, voice message, 10 MB file, audio call, video call | 11 of 11 | 11 of 11 |
| The same between Zenvira and SimpleX Chat v7.1.10 | - | 11 of 11 |
| Call page: connection, reconnection | - | 8 of 8 |
| Desktop UI tests (`:common:desktopTest`) | - | pass |
| Android unit tests | - | pass |

The calls of the smoke test use the call page of the Android and desktop apps in Chromium, with a generated picture and sound, and check that both sides decode the media. With a wrong key they do not, so the media is encrypted between the clients.

**Known problem**: when the computer is busy, a call sometimes does not connect. With several runs at the same time, 2 of 9 runs with the baseline and none of 9 with Zenvira failed; one run of Zenvira failed earlier. The cause was not found, it can be in the call page of SimpleX Chat or in the timing of the smoke test. Repeat calls on devices.

### Desktop app

Run on a virtual display with `scripts/ci/desktop-linux/ui`:
- onboarding: a profile with only a name, no phone number or email;
- one-time link: the QR code was read from the screen, and opened in a second client; both connected;
- a message received, and a reply sent while the second client was offline, which got it once started;
- image picked in the file dialog, resized and sent. The check of the preview in `smoke-test.sh` fails with this unoptimized core: the preview shows after about 4 seconds, the check waits for 3;
- Settings, Help & support, About Zenvira: version, license, source and credits.

### Failures in the core test suite

17 tests failed in the full run. None is a failure of the app:

| Tests | Cause | Now |
|---|---|---|
| 3: contact IDs of a second user | the tests expected the "Ask SimpleX Team" contact, which Zenvira does not add | tests changed, pass |
| 12: linking a phone and a desktop | the test network had only a loopback interface | pass in a normal network |
| 1: broadcast bot | its standard input was closed; fails in the baseline too | passes with an open input |
| 1: "verify and overwrite query plans" | compares the recorded queries with those of a complete run, and the recording of upstream is out of date | not run again |

### Android app

`assembleFossDebug` for arm64-v8a, with the core library built with Nix from this repository, makes an APK signed with a debug key. Checked in the APK: application ID `com.zenvira.app`, name Zenvira, version 1.0.0, content providers and permissions with the ID of Zenvira, foreground service types of the notification service and calls. It shares only the `simplex:` link scheme with SimpleX Chat, for which Android asks the user what app to use. The first APK was marked as test-only and could not be installed on a phone, see [SIGNING.md](./SIGNING.md#android) for the command that avoids it. The library for 32-bit phones (armeabi-v7a) was not built.

## Not tested

- **iOS**: nothing was compiled, it needs a Mac with Xcode. The Swift files were checked for syntax and for names that no longer exist.
- **Phones**: nothing was run on an Android or iOS device, so background work, notifications, the lock screen, battery optimization, the camera, and installation next to SimpleX Chat are not tested. Use the [test plan](./VALIDATION.md#test-plan-for-devices).
- **Push notifications of iOS**: they need a key of your Apple team. The notification server with `zenvira/deploy/ntf/zenvira-apns.patch` builds, it was not run.
- **Calls between two networks** via a TURN server, and any use of real servers.
- **Windows and macOS** desktop apps, and the release (optimized) build of the core.
