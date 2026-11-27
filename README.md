<p align="center">
  <img src="windows_hub/hub/assets/apexdrive_banner.png" alt="ApexDrive Banner" width="380" />
</p>

<h1 align="center">ApexDrive — Universal Wireless PC Gamepad &amp; Controller</h1>

<p align="center">
  Turn your Android smartphone into a low-latency, customizable Xbox 360 / XInput PC controller and racing cockpit over Wi-Fi, mobile hotspot, or USB.
</p>

<p align="center">
  <a href="https://github.com/TIRTH1818y/ApexDrive/actions/workflows/ci.yml"><img src="https://github.com/TIRTH1818y/ApexDrive/actions/workflows/ci.yml/badge.svg" alt="ApexDrive CI" /></a>
  <a href="https://github.com/TIRTH1818y/ApexDrive/releases/latest"><img src="https://img.shields.io/github/v/release/TIRTH1818y/ApexDrive?label=Download&color=4F8BFF" alt="Latest Release" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-blue.svg" alt="License: MIT" /></a>
  <img src="https://img.shields.io/badge/Platform-Android%20%7C%20Windows%2010%2F11-0B66FF.svg" alt="Platform: Android | Windows 10/11" />
  <a href="docs/PROTOCOL.md"><img src="https://img.shields.io/badge/Protocol-WebSocket%20v1.0-10B981.svg" alt="Protocol: WebSocket v1.0" /></a>
</p>

> Documentation Hub: [Docs Index](docs/README.md) · [Mobile App README](mobile/README.md) · [Windows Hub README](windows_hub/README.md) · [Installation Guide](docs/INSTALLATION.md)

---

## Quick Downloads (Android APK &amp; Windows EXE)

Download both ready-to-run installers directly from [GitHub Releases](https://github.com/TIRTH1818y/ApexDrive/releases/latest):

| Application | Platform / Architecture | Direct Download |
|---|---|---|
| **ApexDrive Mobile App** *(Recommended)* | Android (64-bit `arm64-v8a`) | [**Download `ApexDrive.apk`**](https://github.com/TIRTH1818y/ApexDrive/releases/latest/download/ApexDrive.apk) |
| **ApexDrive Mobile App** *(Legacy 32-bit)* | Android (32-bit `armeabi-v7a`) | [**Download `ApexDrive-armeabi-v7a.apk`**](https://github.com/TIRTH1818y/ApexDrive/releases/latest/download/ApexDrive-armeabi-v7a.apk) |
| **ApexDrive Windows Hub** | Windows 10 / 11 (64-bit PC) | [**Download `ApexDrive.exe`**](https://github.com/TIRTH1818y/ApexDrive/releases/latest/download/ApexDrive.exe) |
| **Xbox Virtual Controller Driver** *(Required on PC)* | Windows 10 / 11 (`ViGEmBus`) | [**Download `ViGEmBusSetup_x64.msi`**](https://github.com/nefarius/ViGEmBus/releases/latest) |

> First install **ViGEmBus** and launch **`ApexDrive.exe`** on Windows, then install **`ApexDrive.apk`** on your Android phone and scan the QR code to play. See the [Installation Guide](docs/INSTALLATION.md) if Windows Firewall asks for permission.

---

## Preview Screenshots

| ApexDrive Mobile (Landscape Controller) | ApexDrive Windows Hub (QR Pairing &amp; Status) |
| :---: | :---: |
| ![ApexDrive Mobile Controller](docs/images/mobile_controller.png) | ![ApexDrive Windows Hub](docs/images/windows_hub.png) |

---

## Table of Contents

1. [Introduction & Purpose](#introduction--purpose)
2. [Main Features](#main-features)
3. [How ApexDrive Works](#how-apexdrive-works)
4. [Mobile Application Overview](#mobile-application-overview)
5. [Windows Application Overview](#windows-application-overview)
6. [How Mobile and Windows Communicate](#how-mobile-and-windows-communicate)
7. [Supported Connection Methods](#supported-connection-methods)
8. [System Requirements](#system-requirements)
9. [Technology Stack](#technology-stack)
10. [Installation Instructions](#installation-instructions)
11. [Setup Instructions](#setup-instructions)
12. [How to Use ApexDrive](#how-to-use-apexdrive)
13. [Creating & Customizing Controllers](#creating--customizing-controllers)
14. [Configuring Game Controls](#configuring-game-controls)
15. [Connecting Mobile to Windows](#connecting-mobile-to-windows)
16. [Starting Play & Game Telemetry](#starting-play--game-telemetry)
17. [Troubleshooting](#troubleshooting)
18. [Project Directory Structure](#project-directory-structure)
19. [Screenshots](#screenshots)
20. [Future Improvements](#future-improvements)
21. [Contributing](#contributing)
22. [License & Third-Party Notices](#license--third-party-notices)
23. [Disclaimer](#disclaimer)
24. [Credits & Acknowledgements](#credits--acknowledgements)

---

## Introduction & Purpose

**ApexDrive** is an open-source two-part system consisting of an **Android mobile application** ([`mobile/`](mobile/README.md)) and a **Windows desktop hub** ([`windows_hub/`](windows_hub/README.md)).

Its purpose is to give PC players an immediate, beginner-friendly virtual Xbox 360 controller on any Android phone—capable of playing racing titles, FPS shooters, open-world games, and indie titles—without needing physical controller hardware, while offering a built-in visual layout editor and optional motion steering.

---

## Main Features

### Mobile Controller (`mobile/`)
- **Home Controller Grid:** Responsive 2-column grid divided into **Default Controllers** (`Classic Gamepad`, `Racing Controller`, `FPS Controller`) and **My Custom Controllers** with quick create, rename, duplicate, edit, and delete actions.
- **Automatic Landscape Switching:** Tapping any controller opens it directly in locked landscape mode (`immersiveSticky`) and restores your previous orientation when returning Home or opening Settings.
- **Top-Overlay Layout Editor:** Unobstructed landscape editor featuring `Add Control`, `Select`, `Move`, `Resize`, `Button Mapping`, `Delete`, `Undo`, `Redo`, `Save`, `Reset`, and an expandable `Advanced Settings` menu (snap-to-grid, grid overlay, control layering, duplicate, lock).
- **Immutable Defaults:** Built-in controllers stay protected; editing a default preset automatically saves a separate custom copy.
- **Visual Button Library:** Vector graphics for analog sticks (`Left Stick`, `Right Stick`, `Virtual Joystick`), `D-Pad`, Xbox (`A`/`B`/`X`/`Y`, `LB`/`RB`, `LT`/`RT`, `Back`/`Start`), PlayStation (`Cross`/`Circle`/`Square`/`Triangle`, `L1`/`L2`/`R1`/`R2`, `L3`/`R3`, `Options`/`Share`/`Touchpad`), steering wheels, throttle/brake/clutch pedals, gear paddles, racing actions, telemetry dashboard gauges, and custom buttons.
- **Gyroscope Motion Steering:** Optional landscape tilt steering using your phone's accelerometer with live calibration, deadzone, sensitivity, EMA smoothing, response curves (`linear`, `exponential`, `progressive`, `soft`), auto-center, and strict input priority (`joystick > wheel > dpad > gyro > center`).
- **Beginner Onboarding & Compatibility Profiles:** Built-in 6-step tutorial plus curated profiles (`Standard PC Games`, `Racing & Driving`, `Open World`, `FPS & Shooters`, `Action & Adventure`, `Custom Mapping`).
- **Live Telemetry Cockpit:** Optional F1 UDP telemetry widget rendering gear, speed (`km/h` or `mph`), RPM shift lights, throttle/brake bars, DRS/ERS status, lap times, position, and tyre wear.

### Windows Desktop Hub (`windows_hub/`)
- **Real Virtual Xbox 360 Emulation:** Translates incoming phone controls into native Windows XInput hardware via bundled `vgamepad` + **ViGEmBus**. Runs safely in **Preview / Simulation Mode** if ViGEmBus is not yet installed.
- **Beginner-Friendly Dark GUI:** Primary **PySide6** desktop interface (with automatic **Tkinter** fallback) organized into **Connect**, **Live Monitor**, and **Logs** tabs.
- **One-Scan QR Pairing:** Automatically detects local IPv4/Hotspot interfaces and renders a scannable pairing QR code (`{"ip": ..., "port": 9731}`).
- **Live Monitor & Safety Failsafe:** Displays real-time axes (`Steering / LX`, `Left Y`, `Right X`, `Right Y`, `Throttle / RT`, `Brake / LT`, `Clutch`), pressed buttons, one-click **Stop All** (Emergency Stop), and automatic reset to neutral after `1.0s` of missing control frames or `5.0s` heartbeat timeout.
- **F1 22–25 UDP Telemetry Bridge:** Listens on UDP port `20777` and forwards parsed telemetry (plus a **Test Demo Telemetry** mode) back to connected phones.
- **CLI & Standalone Executable Support:** Supports headless `--cli` mode and PyInstaller single-file packaging (`ApexDrive.exe`).

---

## How ApexDrive Works

1. Start **ApexDrive Windows Hub** on your PC (`ApexDrive.exe` or `python hub\main.py`).
2. The hub opens a WebSocket server on TCP port **`9731`** (`ws://<PC-IP>:9731/apex`) and connects to the **ViGEmBus** virtual controller driver.
3. Open **ApexDrive** on Android, scan the QR code shown by the hub (or enter your PC IP manually), and tap any controller layout.
4. At **60 Hz**, the mobile app streams normalized JSON frames containing dual thumbsticks, analog triggers/pedals, and digital button states over WebSocket.
5. The Windows Hub validates and clamps all values, applies them to the virtual Xbox 360 device (`VX360Gamepad`), and forwards optional F1 UDP telemetry from port **`20777`** back to the mobile cockpit display.

For detailed system diagrams and data-flow documentation, see [Architecture](docs/ARCHITECTURE.md) and [How It Works](docs/HOW_IT_WORKS.md).

---

## Mobile Application Overview

Built with **Flutter** and **Dart** (`mobile/`). Runs on Android devices, persists settings and custom controller layouts locally using `SharedPreferences`, pairs via `mobile_scanner` QR camera or manual IP input, and drives controller layouts scaled with normalized `[0, 1]` coordinates so layouts adapt across phone screen sizes and aspect ratios.

See [Mobile App Documentation](mobile/README.md) for setup, permissions, controls, and tests.

---

## Windows Application Overview

Built with **Python 3.10+** (`windows_hub/`). Provides both a modern **PySide6** GUI (`gui_qt.py`) and built-in **Tkinter** fallback (`gui_tk.py`), alongside a headless `--cli` mode (`main.py`). Maps both universal Xbox/PlayStation inputs and semantic FPS/Racing aliases onto a single Xbox 360 XInput controller for broad PC game compatibility.

See [Windows Hub Documentation](windows_hub/README.md) for CLI flags, build steps, and driver details.

---

## How Mobile and Windows Communicate

Both applications speak a lightweight, versioned JSON WebSocket protocol (`protocolVersion: "1.0"`) over `ws://<host>:9731/apex`:

- **Phone → Hub:** `pairing`, `controlState` (~60 Hz: `steering`, `leftStickY`, `rightStickX`, `rightStickY`, `throttle`, `brake`, `clutch`, `buttons`), `buttonEvent`, `heartbeat` (every 1000 ms), `layoutMeta`, `toggleDemoTelemetry`.
- **Hub → Phone:** `connectionStatus`, `pairingAck`, `heartbeatAck` (used for RTT latency calculation), `telemetry`, `error`.

Full field definitions and disconnect failsafe rules are documented in [WebSocket Protocol Specification](docs/PROTOCOL.md).

---

## Supported Connection Methods

| Method | Best For | Setup Summary |
|---|---|---|
| **Home Wi-Fi (LAN)** | Standard wireless play | Phone and PC on the same router/subnet; scan QR or enter LAN IP + port `9731`. |
| **PC / Mobile Hotspot** | No router available | Connect PC and phone to the same hotspot; Windows Hub auto-detects `192.168.137.x` interfaces. |
| **USB Tethering / ADB** | Minimal latency | Connect phone over USB (`adb reverse tcp:9731 tcp:9731`) and set PC Address to `127.0.0.1`, or enable USB tethering. |
| **Remote / DDNS** | Playing across networks | Switch toggle in **Settings → Connection** to Remote / DDNS and route through a secure VPN tunnel (WireGuard / Tailscale) on port `9731`. |

---

## System Requirements

| Component | Requirement |
|---|---|
| **Mobile Device** | Android smartphone (arm64-v8a or armeabi-v7a), Wi-Fi or USB connection; rear camera optional (for QR pairing) |
| **Windows PC** | Windows 10 or Windows 11 (64-bit) |
| **Virtual Gamepad Driver** | [ViGEmBus](https://github.com/nefarius/ViGEmBus/releases) (required on Windows for games to see a real Xbox 360 controller) |
| **Building Windows from Source** | Python `3.10+`, `pip` (`websockets>=12.0`, `qrcode>=8.0`, optional `PySide6-Essentials>=6.5.0`) |
| **Building Mobile from Source** | Flutter SDK (`>=3.3.0`), Dart SDK (`>=3.3.0 <4.0.0`), Android SDK (Java 17 toolchain) |

---

## Technology Stack

- **Mobile (`mobile/`):** Flutter, Dart, `flutter_riverpod`, `go_router`, `web_socket_channel`, `shared_preferences`, `mobile_scanner`, `sensors_plus`, `flutter_colorpicker`, `google_fonts`, `uuid`
- **Windows Hub (`windows_hub/`):** Python 3, `asyncio`, `websockets`, `qrcode`, `PySide6-Essentials` (optional GUI), `tkinter` (built-in fallback), `vgamepad` (vendored wrapper), `ViGEmBus` / `ViGEmClient` (`BSD-3-Clause`), `PyInstaller`
- **Protocol & Telemetry:** WebSocket (`TCP 9731`) + EA SPORTS F1 UDP Packet Parser (`UDP 20777`)

---

## Installation Instructions

See [Installation Guide](docs/INSTALLATION.md) for complete release and source instructions. Quick start from source:

### 1. Install ViGEmBus Driver (Windows)
Install the signed kernel driver from [ViGEmBus Releases](https://github.com/nefarius/ViGEmBus/releases) (or place `ViGEmBusSetup_x64.msi` in the root folder and run `INSTALL_BUS_DRIVER.bat`). Without ViGEmBus, the hub runs in Simulation/Preview mode only.

### 2. Run Windows Hub from Source
```powershell
cd windows_hub
pip install -r requirements.txt
pip install PySide6-Essentials   # Optional: modern Qt desktop UI (falls back to Tkinter if omitted)
python hub\main.py
```
Or double-click `start_hub.bat` from the repository root.

### 3. Build / Run Mobile App from Source
```bash
cd mobile
flutter pub get
flutter run --release
```
Or build compact split APKs on Windows with `build_apk.bat` (or `flutter build apk --release --split-per-abi`).

---

## Setup Instructions

1. **Allow Windows Firewall Ports** (Run PowerShell as Administrator):
   ```powershell
   netsh advfirewall firewall add rule name="ApexDrive Hub" dir=in action=allow protocol=TCP localport=9731
   netsh advfirewall firewall add rule name="ApexDrive Telemetry" dir=in action=allow protocol=UDP localport=20777
   ```
2. **Launch ApexDrive Windows Hub** and verify the header pill shows **Virtual Controller Active** (green).
3. **Install & Open ApexDrive on Android**; complete or skip the 6-step onboarding tutorial.

---

## How to Use ApexDrive

1. Open **ApexDrive** on your phone to view the **Home** controller gallery.
2. Browse **Default Controllers**:
   - **Classic Gamepad** — Dual thumbsticks, `LT`/`RT`/`LB`/`RB`, `D-Pad`, and `A`/`B`/`X`/`Y` for general PC, action, and open-world games.
   - **Racing Controller** — Steering wheel, analog gas & brake pedals, gear paddles, `DRS`/`ERS`, and optional telemetry cluster.
   - **FPS Controller** — Left/right aim sticks with quick `Aim (LT)`, `Shoot (RT)`, reload, jump, crouch, and tactical buttons.
3. Tap any card to enter locked landscape **Play** mode immediately.

---

## Creating & Customizing Controllers

1. On the Home screen under **My Custom Controllers**, tap **`+ Create Controller`** (or tap **Edit** on any card).
2. Enter a layout name and choose either **Blank Layout** or a **Default Template** starting point.
3. ApexDrive switches automatically to the landscape **Controller Editor** with an unobstructed canvas and a top overlay toolbar:
   - **Add Control**: Opens the Visual Button Library to insert sticks, D-pads, ABXY/PlayStation buttons, shoulders/triggers, steering wheel, pedals, or custom buttons.
   - **Select / Move / Resize**: Tap, drag, or drag corner handles to arrange controls cleanly.
   - **Mapping (`Button Mapping`)**: Change label, assigned XInput action ID, button mode (`momentary` / `toggle`), pedal style, colors, corner shape, or opacity.
   - **Undo / Redo / Delete / Save / Reset**: Full edit history plus **Advanced Settings** menu (`Grid`, `Snap to Grid`, `Duplicate`, `Bring Forward`, `Send Backward`, `Lock`).
4. Saved custom layouts remain stored locally across app restarts and can be renamed, duplicated, reset, or deleted anytime.

---

## Configuring Game Controls

Open **Settings** (gear icon on Home or Quick Settings gear during gameplay):
- **General:** Choose visual theme, speed units (`km/h` or `mph`), cockpit dashboard visibility, haptic feedback, and compatibility game profile guide.
- **Connection:** Scan QR code, toggle `Home Wi-Fi (LAN)` vs `Remote / DDNS`, set PC Address/Port, inspect live RTT latency and driver status, or view troubleshooting notes.
- **Controller:** Configure **Motion Steering (Gyro)** (`Live Tilt Test`, `Calibrate Center`, `Motion Sensitivity`, `Tilt Angle Limit`), **Thumbsticks & Steering** (`Sensitivity`, `Dead Zone (Drift Filter)`, `Response Curve`, `Smooth Return to Center`), and **Triggers & Pedals** (`Pedal / Trigger Sensitivity`, `Pedal Dead Zone`, `Combined Pedal Mode`).
- **Help:** Relaunch the first-time interactive onboarding guide, read firewall/telemetry tips, and inspect local privacy guarantees.

---

## Connecting Mobile to Windows

1. On the **ApexDrive Windows Hub** **Connect** tab, check the **LAN IP** selector and displayed **QR Code**.
2. On the **ApexDrive Mobile** app, go to **Settings → Connection → Scan Windows Hub QR Code** (or tap the quick **Connect** pill on the Home screen).
3. Point your phone camera at the hub's QR code—or enter the PC IP and port `9731` manually and tap **Connect**.
4. Confirm both the phone status banner and Windows Hub header show **Connected** (and use the **Live Monitor** tab on Windows to test button/axis response before launching a game).

---

## Starting Play & Game Telemetry

1. Launch any PC game that supports Xbox / XInput controllers (ensure in-game input is set to Controller / Gamepad if applicable).
2. Tap your chosen controller card on the mobile Home screen.
3. *(Optional for F1 22–25 live dashboard gauges)* In F1 in-game **Telemetry Settings**, set:
   - **UDP Telemetry:** `On`
   - **UDP IP Address:** `127.0.0.1`
   - **UDP Port:** `20777`
   - **UDP Send Rate:** `60Hz`

---

## Troubleshooting

See the full [Troubleshooting Guide](docs/TROUBLESHOOTING.md) and [FAQ](docs/FAQ.md). Most common fixes:
- **Hub says "Preview Mode / Virtual Controller Driver Needed":** Install [ViGEmBus](https://github.com/nefarius/ViGEmBus/releases) and restart the hub.
- **Phone cannot reach PC on QR scan:** Ensure both devices are on the same subnet (avoid AP/client isolation on public Wi-Fi), select the active Wi-Fi adapter IP in the hub dropdown, and allow TCP port `9731` in Windows Firewall.
- **No game response despite Connected status:** Check the hub's **Live Monitor** tab first; if sticks move there, verify your game recognizes Xbox 360 / XInput controllers.

---

## Project Directory Structure

```text
ApexDrive/
├── README.md                     # Main project overview & documentation index
├── LICENSE                       # MIT License & third-party notices
├── CONTRIBUTING.md               # Contribution & local test checklist
├── SECURITY.md                   # Security model & vulnerability reporting
├── CHANGELOG.md                  # Release history
├── .gitignore                    # Ignores build artifacts, binaries, secrets, IDE files
├── .gitattributes                # Cross-platform line endings & binary markers
│
├── .github/                      # GitHub Actions CI, Release & repository templates
│   ├── CODEOWNERS
│   ├── PULL_REQUEST_TEMPLATE.md
│   ├── ISSUE_TEMPLATE/
│   └── workflows/
│       ├── ci.yml                # Automated Flutter + Python CI checks
│       └── release.yml           # Builds & publishes ApexDrive.apk + ApexDrive.exe releases
│
├── start_hub.bat                 # Windows launcher for Hub (Python or ApexDrive.exe)
├── INSTALL_BUS_DRIVER.bat        # Helper to launch ViGEmBusSetup_x64.msi if present
├── build_apk.bat                 # Builds compact split-per-abi Android release APKs
│
├── docs/                         # Project documentation & diagrams
│   ├── README.md                 # Documentation hub & guide index
│   ├── ARCHITECTURE.md           # Component architecture & Mermaid diagrams
│   ├── FEATURES.md               # Verified feature reference across both apps
│   ├── INSTALLATION.md           # End-user & developer installation instructions
│   ├── HOW_IT_WORKS.md           # Connection, 60Hz loop, gyro & failsafe lifecycle
│   ├── PROTOCOL.md               # WebSocket JSON v1.0 protocol specification
│   ├── TROUBLESHOOTING.md        # Step-by-step fixes for common issues
│   ├── FAQ.md                    # Frequently asked questions
│   └── images/
│       ├── mobile_controller.png # Mobile landscape controller preview
│       └── windows_hub.png       # Windows Desktop Hub preview
│
├── mobile/                       # ApexDrive Mobile App (Flutter Android)
│   ├── README.md                 # Mobile documentation
│   ├── pubspec.yaml              # Flutter/Dart dependencies & assets
│   ├── lib/
│   │   ├── main.dart             # App entry, GoRouter & orientation observer
│   │   ├── core/                 # Models, Riverpod providers, gyro/priority services
│   │   ├── features/             # Home, Gameplay, Editor, Onboarding, Settings, QR, Controls
│   │   ├── network/              # WebSocket client & JSON protocol models
│   │   └── theme/                # AppTheme & palette tokens
│   ├── test/                     # Flutter widget & unit test suite
│   └── android/                  # Android manifest, Gradle & R8/ProGuard config
│
└── windows_hub/                  # ApexDrive Windows Hub (Python Desktop App)
    ├── README.md                 # Windows Hub documentation
    ├── requirements.txt          # Python runtime dependencies
    ├── windows_hub.spec          # PyInstaller spec producing ApexDrive.exe
    ├── start_hub.bat             # Local hub launcher
    ├── hub/
    │   ├── main.py               # Entry point (GUI or --cli mode)
    │   ├── server.py             # Async WebSocket server, ViGEm gamepad, F1 UDP parser
    │   ├── gui.py                # Auto-selects PySide6 GUI or Tkinter fallback
    │   ├── gui_qt.py             # Primary dark PySide6 desktop interface
    │   ├── gui_tk.py             # Built-in Tkinter fallback interface
    │   ├── ui_helpers.py         # Theme tokens, LAN IP discovery, QR builders, logs
    │   ├── assets/               # App icons (.ico, .png) & header banner
    │   └── vgamepad/             # Vendored MIT vgamepad wrapper + ViGEmClient DLL shims
    └── tests/
        └── test_hub.py           # Hub unit & WebSocket integration tests
```

---

## Screenshots

See the [Preview Screenshots](#preview-screenshots) at the top of this README or browse the raw image assets in [`docs/images/`](docs/images/):

- [`mobile_controller.png`](docs/images/mobile_controller.png) — ApexDrive Mobile Classic Gamepad landscape controller layout
- [`windows_hub.png`](docs/images/windows_hub.png) — ApexDrive Windows Desktop Hub QR pairing & ViGEmBus status view

---

## Future Improvements

Planned ideas (not yet implemented in `1.0.0`):
- Shareable controller layout JSON import/export between devices
- Haptic force-feedback vibration triggers driven by game rumble events
- Additional telemetry parsers beyond EA SPORTS F1 UDP (e.g., Assetto Corsa / Forza)
- Optional mDNS zero-config automatic PC discovery alongside QR code pairing

---

## Contributing

Contributions, bug reports, and pull requests are welcome! Please read [CONTRIBUTING.md](CONTRIBUTING.md) before opening a PR.

---

## License & Third-Party Notices

ApexDrive is released under the **MIT License** — see [LICENSE](LICENSE).

Virtual gamepad emulation on Windows relies on [vgamepad](https://github.com/yannbouteiller/vgamepad) (MIT) and [ViGEmBus / ViGEmClient](https://github.com/nefarius/ViGEmBus) (BSD-3-Clause). See [LICENSE](LICENSE) for full attribution details.

---

## Disclaimer

- Wireless controller latency depends on local Wi-Fi quality and router congestion; use 5 GHz Wi-Fi or USB ADB reverse (`adb reverse tcp:9731 tcp:9731`) for minimal latency.
- ApexDrive provides an Xbox 360 (XInput) virtual controller; PC games that accept only keyboard & mouse input require external remappers such as Steam Input.
- Product names such as Xbox, PlayStation, Steam, and EA SPORTS F1 are trademarks of their respective owners; ApexDrive is an independent open-source project and is not affiliated with or endorsed by any console manufacturer or game publisher.

---

## Credits & Acknowledgements

- **Nefarius Software Solutions / Benjamin Höglinger-Stelzer** — [ViGEmBus & ViGEmClient](https://github.com/nefarius/ViGEmBus) (BSD-3-Clause)
- **Yannick Bouteiller** — [vgamepad](https://github.com/yannbouteiller/vgamepad) (MIT)
- **Flutter, Riverpod, GoRouter, mobile_scanner, sensors_plus, websockets, qrcode, and Qt/PySide6** maintainers and open-source contributors.
