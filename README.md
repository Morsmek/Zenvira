# 4D2D

<img src="scripts/4d2d/logo.png" alt="4D2D logo" width="480">

A private messenger for Android, iOS, Linux, macOS and Windows: no phone number, no email, no user ID. Messages, files and calls are end-to-end encrypted, and you choose the servers.

4D2D is a modified version of [SimpleX Chat](https://github.com/simplex-chat/simplex-chat), and compatible with SimpleX network. It is not affiliated with or endorsed by SimpleX Chat Ltd.

**Status: in development.** The app is not ready to be distributed: its preset servers, signing identities and legal details are placeholders. `scripts/4d2d/check-release.sh` lists what is missing.

## Documentation

| Subject | Document |
|---|---|
| What was changed from upstream, and how to merge its new versions | [docs/4d2d/UPSTREAM.md](docs/4d2d/UPSTREAM.md) |
| Name, colors, icons, app IDs | [docs/4d2d/BRANDING.md](docs/4d2d/BRANDING.md) |
| Running message, file, notification and call servers | [docs/4d2d/SERVERS.md](docs/4d2d/SERVERS.md) |
| Signing the apps, iOS push notifications, verified links | [docs/4d2d/SIGNING.md](docs/4d2d/SIGNING.md) |
| What was tested, and the test plan for devices | [docs/4d2d/VALIDATION.md](docs/4d2d/VALIDATION.md) |
| Using the app | [docs/guide](docs/guide/README.md) |

## Building

- Core library and terminal app (GHC 9.6.3): `cabal build exe:simplex-chat`, see [docs/CONTRIBUTING.md](docs/CONTRIBUTING.md).
- Android: `cd apps/multiplatform && ./gradlew assembleFossDebug`, see [its README](apps/multiplatform/README.md).
- Desktop on Linux: `scripts/desktop/make-deb-linux.sh`.
- iOS: `apps/ios/SimpleX.xcodeproj` in Xcode, see [its README](apps/ios/README.md).

Directories, modules, Haskell packages and Kotlin packages keep their upstream names, so that upstream changes can be merged.

## License and credits

Copyright © 2020-2026 SimpleX Chat Ltd and contributors. Changes: copyright © 2026 4D2D contributors.

This program is free software, licensed under the [GNU AGPL v3](LICENSE). Whoever receives the app, or uses a modified server over a network, has the right to its complete source code, so this repository must be accessible to them.

- [NOTICE.md](NOTICE.md): attribution and trademarks.
- [docs/dependencies](docs/dependencies/README.md): third-party software and its licenses.
