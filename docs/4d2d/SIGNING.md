# Signing, push notifications and verified links

No signing key, certificate or push key is in the repository, and none must be added to it.

## Android

The application ID is `com.fourd2d.app`. Create an upload key once and keep a backup: updates can only be signed with the same key.

```sh
keytool -genkeypair -v -keystore 4d2d.jks -alias 4d2d -keyalg RSA -keysize 4096 -validity 10000
```

Build with `./gradlew bundleGoogleRelease` for Google Play or `./gradlew assembleFossRelease` for other channels, then sign with `scripts/android/compress-and-sign-apk.sh`, or in Android Studio with Build > Generate Signed App Bundle / APK.

For a test APK that can be installed from a file on a 64-bit phone, without the 32-bit library:

```sh
./gradlew -Pandroid.injected.build.abi=arm64-v8a -Pandroid.injected.testOnly=false :android:assembleFossDebug
```

Without `testOnly=false` the first option marks the APK as test-only: phones refuse to install it, only `adb install -t` does.

### Notifications

Android does not use Google push notifications. In Settings > Notifications users choose one of:
- **Instant**: a foreground service (`SimplexService`) keeps the connection to the servers. It needs the exemption from battery optimization, which the app asks for;
- **Periodic**: a background job checks messages about every 10 minutes;
- **When the app is open**.

Google Play asks to declare the foreground service types `remoteMessaging`, `mediaPlayback`, `microphone` and `camera` of `AndroidManifest.xml`, the full screen intent (incoming calls), and the exemption from battery optimization.

## iOS

You need a paid Apple Developer Program account.

1. Copy `apps/ios/Local.xcconfig.example` to `apps/ios/Local.xcconfig` and set the team ID.
2. Create the app group `group.com.fourd2d.app` and these App IDs:

   | App ID | Capabilities |
   |---|---|
   | `com.fourd2d.app` | App Groups, Push Notifications, Associated Domains, Multicast Networking *, User-Assigned Device Name * |
   | `com.fourd2d.app.NSE` | App Groups, Notification Service Extension Filtering * |
   | `com.fourd2d.app.SE` | App Groups |

   Capabilities with * have to be [requested from Apple](https://developer.apple.com/contact/request/). Without the approval signing fails, so until then remove their keys from the entitlements files:

   | Entitlement | Without it |
   |---|---|
   | `com.apple.developer.networking.multicast` | a linked desktop is not found in the local network |
   | `com.apple.developer.device-information.user-assigned-device-name` | a linked desktop shows "iPhone" as the device name |
   | `com.apple.developer.usernotifications.filtering` | the extension cannot hide a notification, users see some empty ones |

3. `aps-environment` is `development` in the project, Xcode changes it to `production` when it exports the app for TestFlight or App Store.

### Push notifications

Instant notifications on iOS need your own notification server: Apple only accepts pushes for `com.fourd2d.app` that are signed with a key of your team. Without the server the app still receives messages when it is open, and periodically in the background.

1. In the Apple Developer account, create a key for Apple Push Notifications service (APNs). Keep the `.p8` file only on the notification server.
2. Build the server from simplexmq at the commit in `cabal.project`, with `4d2d/deploy/ntf/4d2d-apns.patch`: it sets the bundle ID, and reads the team ID from the environment.
3. Run it with:

   | Variable | Value |
   |---|---|
   | `APNS_KEY_FILE` | path to the `.p8` file |
   | `APNS_KEY_ID` | ID of the key |
   | `APNS_TEAM_ID` | ID of the team |

4. Add its address to `4d2d/servers.conf`, as described in [SERVERS.md](./SERVERS.md), and build the core library again.

The notification server and Apple learn that a device got a notification and when. They do not get the message text, or who it is from.

## Verified links

One-time links and addresses have the host of the message server that created them. When a link is opened on a phone, the system opens the app only if the server confirms it. Until then links open in the browser, and can always be scanned or pasted in the app.

1. The hosts of the message servers are in these files, update them when servers are added:
   - `apps/multiplatform/android/src/main/AndroidManifest.xml`
   - `apps/ios/SimpleX (iOS).entitlements`
2. Serve these files from every message server, at `https://<host>/.well-known/`. `setup-single-server.sh` does it for `assetlinks.json`, with the certificate of the test APK: set `APK_CERT` when the app is signed with another key. See [SERVERS.md](./SERVERS.md#web-pages-of-the-message-server):

   `assetlinks.json`, with the SHA-256 fingerprint of the signing certificate; with Play App Signing it is shown in Play Console:

   ```json
   [{
     "relation": ["delegate_permission/common.handle_all_urls"],
     "target": {
       "namespace": "android_app",
       "package_name": "com.fourd2d.app",
       "sha256_cert_fingerprints": ["AA:BB:..."]
     }
   }]
   ```

   `apple-app-site-association`, with the team ID:

   ```json
   {
     "applinks": {
       "details": [{"appIDs": ["TEAMID.com.fourd2d.app"], "components": [{"/": "/a/*"}, {"/": "/a"}, {"/": "/c/*"}, {"/": "/c"}, {"/": "/g/*"}, {"/": "/g"}, {"/": "/i/*"}, {"/": "/i"}]}]
     }
   }
   ```

## macOS and Windows

| Where | Values |
|---|---|
| `apps/multiplatform/local.properties` | `desktop.mac.signing.identity`, `desktop.mac.signing.keychain`, `desktop.mac.notarization.*` |
| GitHub repository variables | `APPLE_SIGNING_IDENTITY`, `APPLE_TEAM_ID` |
| GitHub repository secrets | `APPLE_SIMPLEX_SIGNING_KEYCHAIN`, `APPLE_SIMPLEX_NOTARIZATION_APPLE_ID`, `APPLE_SIMPLEX_NOTARIZATION_PASSWORD` |

The Windows installer is not signed by the build, so Windows shows a warning when it is started.
