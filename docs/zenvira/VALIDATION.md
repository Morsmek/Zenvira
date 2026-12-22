# Validation

## Automated tests

| What | Command |
|---|---|
| Core test suite | `cabal test simplex-chat-test --ghc-options=-O0`, needs `sqlite3` |
| Profiles, invitation, messages, offline delivery, files, voice messages, calls | `scripts/zenvira/smoke-test.mjs`, see [Smoke test](#smoke-test) |
| Calls that lose the connection | `packages/simplex-chat-webrtc`: `npm test` with `SIMPLEX_CHAT`, `SMP_SERVER` and `CHROME` set to the executables |
| Android and desktop UI code | `./gradlew :common:desktopTest`, see [CI](../../scripts/ci/README.md#kotlin) |
| Placeholders that are left | `scripts/zenvira/check-release.sh` |

### Smoke test

It starts a message server and a file server on this computer, and two apps' cores that talk only via them. It needs Node.js 22, and Playwright with Chromium for the calls, which use the call page of the Android and desktop apps with a test camera and microphone.

```sh
scripts/zenvira/smoke-test.mjs --cli <simplex-chat> --smp <smp-server> --xftp <xftp-server>
```

With `--peer-cli` the second core can be another version, e.g. upstream's, to test that they are compatible.

## Results

See [RESULTS.md](./RESULTS.md) for what was run, with which result, and what was not.

## Test plan for devices

Run it before each release, with the servers in place and signed release builds. Use two phones on different networks, one of them on mobile data. Repeat the calls and notifications for Android to iPhone.

| # | Test | Expected |
|---|---|---|
| 1 | Install next to SimpleX Chat | both apps open, each with its own profiles; icon, name and splash screen are Zenvira's |
| 2 | Create a profile | only a name is asked, no phone number or email |
| 3 | A shows a one-time QR code, B scans it | connected on both within seconds |
| 4 | Compare security codes in the contact info | the same on both |
| 5 | Send messages both ways, reply, edit, react, delete | shown on both, with delivery ticks |
| 6 | B in airplane mode, A sends 3 messages, B goes online | 3 messages in order, with notifications |
| 7 | Restart B's phone, do not open the app, A sends a message | notification: Android in Instant mode within seconds; iOS with the notification server |
| 8 | Android: Periodic mode, screen off for 30 minutes | notification, delayed by about 10 minutes or more |
| 9 | Android: Instant mode, screen off overnight | notifications arrive in the morning; test on Samsung or Xiaomi, which stop services |
| 10 | Send a photo, a video, a 100 MB file, a voice message | received, open and play on both |
| 11 | Audio call, then switch on the video | both hear and see each other |
| 12 | Call a locked phone | it rings, and can be answered from the lock screen |
| 13 | Call with both on mobile data | connected via the TURN server |
| 14 | During a call switch from Wi-Fi to mobile data | the call continues after a short interruption |
| 15 | Open a one-time link in the browser of a phone | Zenvira opens, see [verified links](./SIGNING.md#verified-links) |
| 16 | Connect to a user of SimpleX Chat, repeat 5, 10, 11 | works |
| 17 | Settings, Help & support, About Zenvira | version, license, source code link and credits |
| 18 | Link a phone to the desktop app | chats of the phone in the desktop app |
