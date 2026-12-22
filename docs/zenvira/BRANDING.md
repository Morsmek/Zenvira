# Branding

## Where the identity is defined

| What | Where |
|---|---|
| Name, links, feature switches | `Brand.kt` (Android, desktop), `apps/ios/Shared/Model/Brand.swift` |
| Name in the texts of all languages | `scripts/zenvira/rebrand-strings.py`; run it again after merging upstream translations, `--check` verifies |
| Icons, logo, splash, wallpapers, badges | `scripts/zenvira/generate-assets.py` |
| Colors | `ZenviraTeal` and `ZenviraTealDark` in `Color.kt` and `Color.swift`, palettes in `Theme.kt` and `ThemeTypes.swift`, `AccentColor` in iOS assets |
| Preset servers | `zenvira/servers.conf`, see [SERVERS.md](./SERVERS.md) |

## Identifiers

They differ from those of SimpleX Chat, so both apps can be installed on one device, each with its own data.

| | Zenvira |
|---|---|
| Android application ID | `com.zenvira.app` |
| iOS app, notification and share extensions | `com.zenvira.app`, `com.zenvira.app.NSE`, `com.zenvira.app.SE` |
| iOS app group, keychain group | `group.com.zenvira.app`, `com.zenvira.app` |
| macOS bundle, Windows upgrade code | `com.zenvira.app`, in `apps/multiplatform/desktop/build.gradle.kts` |
| Desktop data directories | `zenvira` on Linux and macOS, `Zenvira` on Windows |
| App link scheme | `zenvira:` |

`simplex:` links are part of the network's protocol. Android and Linux let the user choose which app opens them. iOS has no such choice, and which app gets the link is not defined, so Zenvira for iOS does not register the scheme: links are opened by scanning or pasting them.

## Final artwork

All images are placeholders. To replace them, change the drawing functions in `generate-assets.py`, or replace the files it writes, with the same names and sizes. Upstream's optional onboarding illustrations (`SIMPLEX_ASSETS`) are proprietary; without them the apps show a gradient with an icon.

## What must not be changed

Protocol names and constants that other apps check: `simplex:` and `https://simplex.chat/` link parsing, names ending in `.simplex`, encryption labels in simplexmq, JSON tags, database file names.
