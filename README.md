# IPTVnator Remote

A native Android remote for the IPTVnator desktop application. The Flutter/Dart
app controls IPTVnator over its existing HTTP Remote Control API; it does not
open or play IPTV streams itself. M3U, Xtream live, and Stalker ITV are
supported through the desktop application's existing handlers.

## Requirements

- Flutter SDK and Dart
- Android SDK / Android Studio (or VS Code with Flutter extensions)
- IPTVnator desktop on the same trusted local Wi-Fi network

## Connect to IPTVnator on Windows

1. Open IPTVnator's settings and enable **Remote Control**. Note the configured
   remote-control port (the default is `8765`).
2. Find the Windows PC's private IPv4 address, for example with
   `ipconfig`. Allow IPTVnator through Windows Firewall for the **Private**
   network profile if Windows asks.
3. Keep the phone and PC on the same trusted Wi-Fi network. Do not configure
   router port forwarding or expose the remote-control port to the internet:
   IPTVnator's documented API has no authentication or TLS.
4. Open **IPTVnator Remote**, tap the gear in the circular panel, enter the PC's
   IPv4 address and port, then tap **SAVE**. Status should appear in the first
   panel when IPTVnator has an active live channel.

The app stores `pc_ip_address` and `pc_port_number` locally using
`shared_preferences`. No connection details or credentials are sent to any
third-party service.

## Controls

- `CH ↑` / `CH ↓`: move through the active channel list.
- Volume down, mute, and volume up: enabled only when IPTVnator reports
  `supportsVolume: true` (currently the M3U flow).
- Keypad: enter up to four digits, `DEL` removes the last digit, `CLR` clears
  the buffer, and `OK` selects the 1-based position in IPTVnator's active
  channel list.
- `RECALL`: toggles between the last two API-confirmed channel positions while
  the app is running. History is in memory only.

The API does not expose a stable channel ID or list/category identifier.
Recall therefore tracks the returned portal and channel position, and is
cleared when live playback is lost, the portal changes, or the connection
settings change. A category/list change within the same portal that does not
change those returned fields cannot be detected by the API.

## Development and release

Run these commands from the project directory in PowerShell:

```powershell
flutter pub get
dart run flutter_launcher_icons
flutter analyze
flutter test
flutter build apk --release
```

Android launcher icons are generated from the root `App_icon.png`, including
adaptive-icon resources. The source image is kept unchanged.

For development, open this folder in VS Code or Android Studio, run
`flutter pub get`, connect an Android device with USB debugging enabled, and
use `flutter run`.

The release APK is written to:

```text
build\app\outputs\flutter-apk\app-release.apk
```

Install it on a connected Android device with:

```powershell
adb install -r build\app\outputs\flutter-apk\app-release.apk
```

The supplied APK is built in release mode and uses Flutter's default debug
signing configuration for direct installation. Configure a private release
keystore in `android/app/build.gradle` before distributing through an app store.

## API source verification

The API client follows IPTVnator's current remote-control source:

- [Remote-control event handlers](https://github.com/debbide/iptvnator/blob/main/apps/electron-backend/src/app/events/remote-control.events.ts)
- [RemoteControlStatus type and HTTP service](https://github.com/debbide/iptvnator/blob/main/libs/ui/remote-control/src/lib/remote-control/remote-control.service.ts)
- [Remote-control architecture](https://github.com/debbide/iptvnator/blob/main/docs/architecture/remote-control.md)

The status DTO uses the source-defined `portal`, `isLiveView`, `channelName`,
`channelNumber`, `epgTitle`, `epgStart`, `epgEnd`, `supportsVolume`, `volume`,
`muted`, and `updatedAt` fields. Numeric selection posts
`{"number": <int>}` to `/api/remote-control/channel/select-number`.
