# ApexDrive Mobile (`mobile/`)

Flutter Android controller client for **ApexDrive**, turning your phone into a customizable low-latency Xbox 360 / XInput PC gamepad, racing cockpit, and FPS controller over Wi-Fi, hotspot, or USB.

> Back to main documentation: [ApexDrive Root README](../README.md) · [Architecture](../docs/ARCHITECTURE.md) · [WebSocket Protocol](../docs/PROTOCOL.md)

---

## What the Mobile App Does

- Displays a responsive 2-column gallery of **Default Controllers** (`Classic Gamepad`, `Racing Controller`, `FPS Controller`) and user-created **My Custom Controllers**.
- Switches automatically to locked landscape (`immersiveSticky`) before rendering Play or Edit screens, then restores orientation when returning Home or opening Settings.
- Streams dual thumbsticks, analog triggers/pedals, gyro steering, and button inputs over WebSocket (`ws://<host>:9731/apex`) at **60 Hz**.
- Renders optional live speed, gear, RPM shift lights, throttle/brake bars, DRS/ERS, lap times, and tyre telemetry when connected to a compatible F1 UDP stream via the Windows Hub.

---

## Environment & Versions

- **Flutter Channel:** Stable (tested on Flutter `3.47.9`)
- **Dart SDK Constraint:** `>=3.3.0 <4.0.0` (verified with Dart `3.13.7`)
- **Android Build Toolchain:** Java 17, R8 code shrinking + resource shrinking enabled in release builds (`mobile/android/app/proguard-rules.pro`)

---

## Dependencies (`pubspec.yaml`)

| Package | Purpose |
|---|---|
| `flutter_riverpod` (`^2.5.1`) | State management (`settingsProvider`, `layoutStoreProvider`, `wsClientProvider`) |
| `go_router` (`^13.2.1`) | Declarative navigation (`/onboarding`, `/home`, `/drive`, `/editor`, `/settings`, `/dashboard`) |
| `web_socket_channel` (`^2.4.5`) | 60 Hz JSON WebSocket communication with Windows Hub |
| `shared_preferences` (`^2.2.3`) | Persistent storage for settings and custom controller layouts |
| `mobile_scanner` (`^7.3.0`) | Camera QR scanner for pairing with Windows Hub |
| `sensors_plus` (`^5.0.1`) | Landscape accelerometer tilt tracking for Motion Steering (Gyro) |
| `flutter_colorpicker` (`^1.0.3`) | Color customization inside the Layout Editor |
| `google_fonts` (`^6.2.1`) | Typography |
| `cupertino_icons` (`^1.0.8`) | Standard icon support |
| `uuid` (`^4.4.0`) | Unique control & custom layout ID generation |
| `flutter_lints` (`^3.0.0`) | Dev linting rules (`analysis_options.yaml`) |

---

## Installation Requirements & Running the App

### Prerequisites
- Flutter SDK (`>=3.3.0`) + Android SDK / ADB platform tools
- Connected Android phone (USB debugging enabled) or Android emulator

### Run in Debug / Profile / Release
```bash
cd mobile
flutter pub get

# Check code & run tests
flutter analyze
flutter test

# Run on connected Android device
flutter run
```

### Build Compact Split Release APKs
```bash
cd mobile
flutter build apk --release --split-per-abi --target-platform android-arm64,android-arm
```
Outputs are generated under `mobile/build/app/outputs/flutter-apk/`:
- `app-arm64-v8a-release.apk` (modern 64-bit Android phones)
- `app-armeabi-v7a-release.apk` (older 32-bit Android phones)

On Windows, running [`../build_apk.bat`](../build_apk.bat) builds both split APKs and copies them to the repository root as `ApexDrive.apk` and `ApexDrive-armeabi-v7a.apk`.

---

## Connecting to the Windows Application

1. Start **ApexDrive Windows Hub** on your PC.
2. On your phone, open **Settings → Connection** (or tap the status badge on the Home screen).
3. Choose one of two ways to pair:
   - **Scan QR Code:** Tap **Scan Windows Hub QR Code** and point the camera at the hub's QR dialog. Supports JSON payloads (`{"ip":..., "port":...}`), `ws://` / `apexdrive://` URIs, or `IP:PORT` text.
   - **Manual Entry:** Keep `Home Wi-Fi (LAN)` selected (or switch to `Remote / DDNS`), enter the PC's IPv4 address and port (`9731`), and tap **Connect**.
4. **USB Debugging Mode (Zero Wi-Fi):** With USB debugging active on Android, run:
   ```bash
   adb reverse tcp:9731 tcp:9731
   ```
   Then set **PC Address** to `127.0.0.1` in **Settings → Connection**.

---

## Selecting a Controller Preset

From the **Home** screen:
- **Classic Gamepad:** Dual thumbsticks, `LT`/`RT`/`LB`/`RB`, D-Pad, and Xbox `A`/`B`/`X`/`Y` face buttons.
- **Racing Controller:** Interactive steering wheel, vertical/horizontal gas & brake pedals, gear paddles, `HANDBRAKE`, `DRS`/`ERS`, and optional dashboard telemetry.
- **FPS Controller:** Dual move & look thumbsticks with ergonomic `AIM (LT)`, `SHOOT (RT)`, reload, jump, crouch, and tactical buttons.

Tapping any card opens the controller immediately in landscape.

---

## Creating & Customizing Controllers

1. Tap **`+ Create Controller`** under **My Custom Controllers**.
2. Enter a controller name and choose **Blank Layout** or **Default Template**.
3. Use the **top overlay toolbar** (never covers the canvas with sidebars):
   - **Add Control:** Opens the categorized **Visual Button Library** (`Sticks & D-Pad`, `A / B / X / Y`, `PlayStation`, `Bumpers & Triggers`, `Steering & Pedals`, `Shifting & Racing`, `Dashboard & Custom`).
   - **Select / Move / Resize:** Switch interaction mode or drag resize handles directly on any control.
   - **Button Mapping (`Mapping`):** Configure displayed label, XInput action ID (e.g., `btn_a`, `btn_cross`, `btn_gear_up`, `axis_steer`), button behavior (`momentary` vs `toggle`), pedal interaction style (`verticalSlider`, `horizontalSlider`, `dragPedal`, `pressureTouch`, `holdButton`, `trigger`), size/colors/shape/opacity.
   - **Delete / Undo / Redo / Save / Reset** + expandable **Advanced Settings** (`Show Grid`, `Snap to Grid`, `Duplicate`, `Bring Forward`, `Send Backward`, `Lock Position`).
4. Layouts are stored in normalized `[0, 1]` screen coordinates so positions scale reliably across phone aspect ratios.

---

## Configuring Steering, Pedals & Gyroscope Controls

Open **Settings → Controller**:
- **Motion Steering (Gyro):**
  - Toggle **Enable Tilt Steering** to steer vehicles by tilting your phone like a steering wheel in landscape.
  - Monitor live degrees and percentage output in the **Live Tilt Test** readout, and use **Calibrate Center** / **Reset** to zero your holding angle.
  - Tune **Motion Sensitivity** and **Tilt Angle Limit** (`15°`–`60°`), with underlying engine support in `AppSettings` / `GyroSteeringProcessor` for deadzone, EMA smoothing, response curves, inversion, and auto-centering.
- **Thumbsticks & Steering:** Adjust **Sensitivity**, **Dead Zone (Drift Filter)**, **Response Curve** (`Direct (Linear)`, `Smooth Precision`, `Sharp Turn-in`, `Gentle Ramp`), and **Smooth Return to Center**.
- **Triggers & Pedals:** Adjust **Pedal / Trigger Sensitivity**, **Pedal Dead Zone**, and **Combined Pedal Mode**.

**Steering Arbitration Priority (`SteeringInputManager`):**
`Virtual Joystick > Touch Wheel > D-Pad Steering > Gyroscope Tilt > Center (0.0)`
Touch steering automatically overrides gyro so you stay in control if both are active.

---

## Saving & Managing Presets

- Custom layouts save immediately into Android `SharedPreferences` and survive app restarts.
- Use each custom card's action menu on Home to **Edit**, **Rename**, **Duplicate**, or **Delete** (confirmation dialog required before deletion).
- Built-in default presets cannot be overwritten; opening a default preset in the editor automatically creates an editable custom copy.

---

## Permissions Required (`AndroidManifest.xml`)

| Permission | Reason |
|---|---|
| `INTERNET` | Open WebSocket connection to Windows Hub (`ws://<host>:9731/apex`) |
| `ACCESS_NETWORK_STATE` / `ACCESS_WIFI_STATE` | Verify network connectivity |
| `CHANGE_WIFI_MULTICAST_STATE` | Local network compatibility |
| `CAMERA` | Optional: scanning the Windows Hub QR pairing code (`mobile_scanner`) |
| `VIBRATE` | Optional haptic button/steering feedback |
| `WAKE_LOCK` | Keep screen awake during active controller sessions |
| `POST_NOTIFICATIONS` | Foreground / status notification support on modern Android versions |

---

## Verification & Troubleshooting

### Run Tests & Analysis
```bash
cd mobile
flutter analyze
flutter test
```

### Quick Troubleshooting
- **Camera fails in QR dialog:** Grant Camera permission or use the manual `IP:PORT` field at the bottom of the QR modal.
- **Layout looks tight on compact phones:** Toggle `Hide Optional Controls` or reduce dashboard visibility in **Settings** / Quick Settings gear (`⚙`), or resize controls in the Layout Editor.
- **Gyro pulls slightly to one side:** Hold the phone at your natural resting angle and tap **Calibrate Center** in Settings → Controller (or Gameplay Quick Settings).

For more solutions, see [Troubleshooting Guide](../docs/TROUBLESHOOTING.md).
