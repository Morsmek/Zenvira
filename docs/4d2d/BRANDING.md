# Branding

## Where the identity is defined

| What | Where |
|---|---|
| Name, links, feature switches | `Brand.kt` (Android, desktop), `apps/ios/Shared/Model/Brand.swift` |
| Name in the texts of all languages | `scripts/4d2d/rebrand-strings.py`; run it again after merging upstream translations, `--check` verifies |
| Logo | `scripts/4d2d/logo.png`, the original artwork |
| Icons, logos in the apps, splash, wallpapers, badges | `scripts/4d2d/generate-assets.py` |
| Colors | `BrandNavy` and `BrandBlue` in `Color.kt` and `Color.swift`, `BrandSilver` in `Color.kt`, palettes in `Theme.kt` and `ThemeTypes.swift`, default wallpaper `SCHOOL` in `ChatWallpaper.kt` and `ChatWallpaperTypes.swift`, `AccentColor` in iOS assets, `BRAND_COLOR` in `rebrand-strings.py` |
| Website | `4d2d/website`: edit the templates, then run `build.py`. Vercel serves `4d2d/website/public`, see `vercel.json` |
| Preset servers | `4d2d/servers.conf`, see [SERVERS.md](./SERVERS.md) |

## Identifiers

They differ from those of SimpleX Chat, so both apps can be installed on one device, each with its own data. Android package names and URL schemes cannot start with a digit, so they use `fourd2d`; the name that users see is always 4D2D.

| | 4D2D |
|---|---|
| Android application ID | `com.fourd2d.app` |
| iOS app, notification and share extensions | `com.fourd2d.app`, `com.fourd2d.app.NSE`, `com.fourd2d.app.SE` |
| iOS app group, keychain group | `group.com.fourd2d.app`, `com.fourd2d.app` |
| macOS bundle, Windows upgrade code | `com.fourd2d.app`, in `apps/multiplatform/desktop/build.gradle.kts` |
| Desktop data directories | `4d2d` on Linux and macOS, `4D2D` on Windows |
| App link scheme | `fourd2d:` |

`simplex:` links are part of the network's protocol. Android and Linux let the user choose which app opens them. iOS has no such choice, and which app gets the link is not defined, so 4D2D for iOS does not register the scheme: links are opened by scanning or pasting them.

## Logo and colors

The logo has silver digits and navy letters D, with a speech bubble inside each D.

| Where | Drawing |
|---|---|
| First screen, light theme | the original image, with its shadow |
| First screen, dark theme | light silver digits and light blue letters D: navy cannot be seen on dark backgrounds |
| App icons | 4D above 2D, on white, or on dark navy |
| Notifications, tray, icon of the preset servers | the second letter D, with two dots |

| Color | Light theme | Theme "4D2D" | Other dark themes |
|---|---|---|---|
| Buttons, links | navy `#2F3E70` | light blue `#A8C7FF` | light blue `#A8C7FF` |
| Sent messages | `#DCE7FD` | `#1F3B5D` | `#1E2540` |
| Received messages | `#F1F4FA`, on the wallpaper `#E6ECF7` | `#1A2742` | gray |
| Background | white | `#111C33` | `#121212`, black |

The theme "4D2D" is the default. Text and icons on the button color are made with `contentColorOn`, as this color is dark in the light theme and light in the others, and users can change it.

Profiles without an image have a tile in one of the pastel `avatarColors` of `Color.kt`, chosen by the name, with initials for people and an icon for groups, channels and bots.

The iOS app still has the previous colors, `#8598DB` and `#141A33`, and layout.

To change the logo, replace `logo.png` and the outlines in `generate-assets.py`, and run the script. Upstream's optional onboarding illustrations (`SIMPLEX_ASSETS`) are proprietary; without them the apps show a gradient with an icon.

## What must not be changed

Protocol names and constants that other apps check: `simplex:` and `https://simplex.chat/` link parsing, names ending in `.simplex`, encryption labels in simplexmq, JSON tags, database file names.
