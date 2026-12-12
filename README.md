# IPTVnator Remote

A native Android remote for the IPTVnator desktop application. The Flutter/Dart
app controls IPTVnator over its existing HTTP Remote Control API; it does not
open or play IPTV streams itself. M3U, Xtream live, and Stalker ITV are
supported through the desktop application's existing handlers.

## Requirements

- Flutter SDK and Dart
- Android SDK / Android Studio (or VS Code with Flutter extensions)
- IPTVnator desktop on the same trusted local Wi-Fi network

## Connection Setup

1. In the IPTVnator desktop application, open **Settings > Remote**, enable
   **Remote**, and note the displayed IP address and port. The default port is
   `8765`.
2. On Windows, find the PC's private IPv4 address, for example with
   `ipconfig`. Allow IPTVnator through Windows Firewall for the **Private**
   network profile if Windows asks.
3. Keep the Android phone and desktop PC on the same trusted Wi-Fi network.
   Do not configure router port forwarding or expose the remote-control port
   to the internet: IPTVnator's documented API has no authentication or TLS.
4. Open **IPTVnator Remote**, open **Settings** from the circular panel, and
   enter the same IP address and port. Use the port shown by IPTVnator if it
   differs from `8765`, then tap **SAVE**.

The app stores `pc_ip_address` and `pc_port_number` locally using
`shared_preferences`. No connection details or credentials are sent to any
third-party service.

## Key Features

- **Channel navigation:** `CH ↑` and `CH ↓` move through the active channel
  list.
- **Volume:** volume down, mute, and volume up are available when IPTVnator
  reports volume support.
- **Channel number entry:** enter up to four digits; `DEL` removes the last
  digit, `CLR` clears the entry, and `OK` selects that 1-based position in the
  active channel list. With no entry, the display shows four dashes; after
  typing, it shows only the entered digits.
- **RECALL:** switches between the two most recently observed live-channel
  positions once IPTVnator has reported a second channel. The history is kept
  in memory and clears when live playback is lost, the portal changes, or
  connection settings change.
- **Now Playing:** shows the current channel and number, portal, and programme
  information when available.
- **Connection status:** indicates whether the desktop remote is connected
  and whether live playback is reported.
- **Settings and information:** Settings stores the desktop IP address and
  port; the information popup explains connection setup, volume support, and
  RECALL.

The API does not expose a stable channel ID or list/category identifier.
Recall tracks the returned portal and channel position, so a category/list
change within the same portal that does not change those returned fields cannot
be detected.

## Volume Control Limitations

Volume controls work with IPTVnator's built-in web players in the M3U player,
when IPTVnator reports volume support. External MPV or VLC players and the
embedded MPV engine use their own volume controls. Xtream and Stalker portal
views currently pass channel commands only.

Volume control also does not work when a channel is played under **Global
Favorites**. This is a limitation of the IPTVnator desktop application, not
of IPTVnator Remote.

## Latest Updates

- Added an information icon and popup with network setup, desktop configuration,
  volume compatibility, and RECALL guidance.
- Repositioned the four channel and volume controls at the midpoint of the
  circular ring and increased their icon sizes by 50%.
- Reduced channel-number digit spacing by 50%; entered numbers remain centered
  and display without dashes.
- Replaced the Android launcher icon with `new_icon1.png`, including standard
  and adaptive launcher resources.

## Development and release

Run these commands from the project directory in PowerShell:

```powershell
flutter pub get
dart run flutter_launcher_icons
flutter analyze
flutter test
flutter build apk --release
```

Android launcher icons are generated from the root `new_icon1.png`, including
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
