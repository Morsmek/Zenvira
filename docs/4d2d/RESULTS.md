# Validation results

22 December 2026, on Linux x86_64 without a phone, an Android emulator, a Mac or public servers. The core was compiled with `-O0`, message and file servers were built from the simplexmq commit in `cabal.project` and ran on the same computer.

"Baseline" is SimpleX Chat v7.1.10 without changes, built and tested first.

## Passed

| What | Baseline | 4D2D |
|---|---|---|
| Core library, command line client | builds | builds |
| Message server and file server (not changed) | build | the same servers |
| Android (both flavors) and desktop Kotlin code | compiles | compiles |
| Core test suite | not run as a whole | 1990 tests: 1947 pass, 42 are marked as pending by the suite, 1 fails; see [below](#failures-in-the-core-test-suite) |
| `scripts/4d2d/smoke-test.mjs`: profiles, one-time link, security code, messages both ways, offline delivery, image, voice message, 10 MB file, audio call, video call | 11 of 11 | 11 of 11 |
| The same between 4D2D and SimpleX Chat v7.1.10 | - | 11 of 11 |
| Call page: connection, reconnection | - | 8 of 8 |
| Desktop UI tests (`:common:desktopTest`) | - | pass |
| Android unit tests | - | pass |

The calls of the smoke test use the call page of the Android and desktop apps in Chromium, with a generated picture and sound, and check that both sides decode the media. With a wrong key they do not, so the media is encrypted between the clients.

**Known problem**: when the computer is busy, a call sometimes does not connect. With several runs at the same time, 2 of 9 runs with the baseline and none of 9 with 4D2D failed; one run of 4D2D failed earlier. The cause was not found, it can be in the call page of SimpleX Chat or in the timing of the smoke test. Repeat calls on devices.

### Desktop app

Run on a virtual display with `scripts/ci/desktop-linux/ui`:
- onboarding: a profile with only a name, no phone number or email;
- one-time link: the QR code was read from the screen, and opened in a second client; both connected;
- a message received, and a reply sent while the second client was offline, which got it once started;
- image picked in the file dialog, resized and sent. The check of the preview in `smoke-test.sh` fails with this unoptimized core: the preview shows after about 4 seconds, the check waits for 3;
- Settings, Help & support, About 4D2D: version, license, source and credits.

### Failures in the core test suite

One test fails, "verify and overwrite query plans": it compares the queries with a recording that is out of date in upstream. It is not a failure of the app.

The suite needs a network interface other than loopback, for the tests that link a phone and a desktop, and an open standard input, for the broadcast bot.

### Android app

`assembleFossDebug` for arm64-v8a, with the core library built with Nix from this repository, makes an APK signed with a debug key. Checked in the APK: application ID `com.fourd2d.app`, name 4D2D, version 1.0.0, content providers and permissions with the ID of 4D2D, foreground service types of the notification service and calls. It shares only the `simplex:` link scheme with SimpleX Chat, for which Android asks the user what app to use. The first APK was marked as test-only and could not be installed on a phone, see [SIGNING.md](./SIGNING.md#android) for the command that avoids it. The library for 32-bit phones (armeabi-v7a) was not built.

## Not tested

- **iOS**: nothing was compiled, it needs a Mac with Xcode. The Swift files were checked for syntax and for names that no longer exist.
- **Phones**: nothing was run on an Android or iOS device, so background work, notifications, the lock screen, battery optimization, the camera, and installation next to SimpleX Chat are not tested. Use the [test plan](./VALIDATION.md#test-plan-for-devices).
- **Push notifications of iOS**: they need a key of your Apple team. The notification server with `4d2d/deploy/ntf/4d2d-apns.patch` builds, it was not run.
- **Calls between two networks** via a TURN server, and any use of real servers.
- **Windows and macOS** desktop apps, and the release (optimized) build of the core.

## Invite codes and the short sign-up

24 December 2026, version 1.1.0, on the same kind of computer:

- the core tests for the invite codes pass: connecting with a code, a used, unknown and expired code, and the cleanup;
- two copies of the desktop app with a test message server on the same computer: sign-up with only a name, a code from "Invite someone" typed in the other copy, a wrong code, and the connection;
- the page that `setup-single-server.sh` shows for links, in Chromium with the screen sizes of a phone and a computer. "Open 4D2D" on this page was not tried on a phone.

## Read receipts

24 December 2026, version 1.2.0, on the same kind of computer:

- the core tests for read receipts pass: off by default, offered and not accepted, on for both, one message and all messages of a chat, and off again;
- two copies of the desktop app with a test message server on the same computer: the switch, "Accept", ticks that turn blue in both apps, and grey ticks after it is turned off.
