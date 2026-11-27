# ApexDrive Windows Hub (`windows_hub/`)

Desktop server, live monitor, and **Xbox 360 / XInput virtual controller** bridge for **ApexDrive**. Receives controller states from the ApexDrive Android app over WebSocket and injects them into Windows games using **ViGEmBus** (`vgamepad`).

> Back to main documentation: [ApexDrive Root README](../README.md) · [Architecture](../docs/ARCHITECTURE.md) · [WebSocket Protocol](../docs/PROTOCOL.md)

---

## What the Windows App Does

- Hosts a local `asyncio` WebSocket server on **`ws://0.0.0.0:9731/apex`** (configurable via `--port`).
- Emulates a wired **Xbox 360 Controller (`VX360Gamepad`)** on Windows through the **ViGEmBus** kernel driver (automatically runs in **Preview / Simulation Mode** if ViGEmBus is absent).
- Displays a dark cockpit desktop GUI (**PySide6** primary UI with automatic **Tkinter** fallback) showing:
  - **Connect** tab: Active LAN / Hotspot IP selector, large scannable QR code, Quick Start guide, Connected Phone status + **Check IP** diagnostic, and **Install Driver** shortcut if ViGEmBus is missing.
  - **Live Monitor** tab: Real-time gauges for `Steering / LX`, `Left Y`, `Right X`, `Right Y`, `Throttle / RT`, `Brake / LT`, `Clutch`, button press indicators (covering Xbox, PlayStation, D-Pad, and Racing aliases), telemetry preview, and **Test Demo Telemetry** toggle.
  - **Logs** tab: Timestamped ring-buffer logs with **Copy Logs** and **Clear**.
- Listens for **EA SPORTS F1 (2022–2025 format)** UDP telemetry packets on port **`20777`** and streams telemetry to connected mobile devices.
- Enforces safety failsafes: resets all axes/buttons immediately on **Stop All** (Emergency Stop), client disconnect, stale control frames (`1.0s`), or heartbeat timeout (`5.0s`).

---

## Supported Windows Versions

- **Windows 10** (64-bit)
- **Windows 11** (64-bit)
- *(32-bit x86 `ViGEmClient.dll` shim is included alongside x64 in `hub/vgamepad/win/vigem/client/`, while standard standalone PyInstaller builds target 64-bit Windows.)*

---

## Framework & Programming Language

- **Language:** Python `3.10+`
- **Networking:** `asyncio` + `websockets>=12.0`
- **Desktop GUI:** `PySide6-Essentials>=6.5.0` (Qt6 dark cockpit UI in `hub/gui_qt.py`) with built-in standard-library `tkinter` fallback (`hub/gui_tk.py`)
- **Virtual Gamepad Layer:** Vendored MIT [`vgamepad`](https://github.com/yannbouteiller/vgamepad) wrapper (`hub/vgamepad/`) interfacing with **ViGEmClient.dll** (`BSD-3-Clause`)

---

## Installation & Dependencies

### Runtime Requirements (`requirements.txt`)
```text
websockets>=12.0
qrcode>=8.0
# Optional Qt6 GUI (built-in Tkinter GUI works without PySide6):
# PySide6-Essentials>=6.5.0
```

### Virtual Controller Driver Requirement (**Important**)
For PC games (Steam, Xbox App, EA F1, GTA V, Forza, FPS titles) to detect ApexDrive as a real hardware controller, install **ViGEmBus**:
1. Download the signed x64 installer from [ViGEmBus Releases](https://github.com/nefarius/ViGEmBus/releases) (`ViGEmBusSetup_x64.msi`).
2. Run it as Administrator (or place `ViGEmBusSetup_x64.msi` in the root folder and run [`../INSTALL_BUS_DRIVER.bat`](../INSTALL_BUS_DRIVER.bat)).
3. Restart ApexDrive Windows Hub and verify the status indicator shows **Virtual Controller Active**.

---

## How to Build & Run

### Option 1: Run from Source (GUI Mode)
```powershell
cd windows_hub
pip install -r requirements.txt
pip install PySide6-Essentials    # Optional recommended modern Qt UI
python hub\main.py
```
Or launch [`start_hub.bat`](start_hub.bat) (inside `windows_hub/`) or [`../start_hub.bat`](../start_hub.bat) from the root directory.

### Option 2: Headless CLI Mode & Custom Options
```powershell
python hub\main.py --cli --port 9731 --udp-port 20777
```
Available flags in `hub/main.py`:
- `--port <int>` — WebSocket server port (default `9731`)
- `--udp-port <int>` — F1 UDP telemetry port (default `20777`)
- `--token <string>` — Optional shared pairing secret required from mobile clients
- `--cli` — Run headless in terminal without opening a desktop window
- `--no-monitor` — Disable the live console status ticker in CLI mode

### Option 3: Build Standalone `ApexDrive.exe` Release
```powershell
cd windows_hub
pip install pyinstaller websockets qrcode PySide6-Essentials
pyinstaller --clean --noconfirm windows_hub.spec
```
Output executable: `windows_hub\dist\ApexDrive.exe` (bundles `assets/apexdrive.ico`, `assets/apexdrive_icon.png`, `assets/apexdrive_banner.png`, and `ViGEmClient.dll`, and sets a custom Windows `AppUserModelID` for crisp taskbar icon display).

---

## Starting the Connection Service & Pairing Mobile

1. Launching `python hub\main.py` or `ApexDrive.exe` starts the WebSocket server immediately on `ws://0.0.0.0:9731/apex`.
2. In the **Connect** tab, select the active **Wi-Fi / LAN** adapter from the dropdown if your PC has multiple interfaces (e.g., Ethernet, Wi-Fi, VPN, or Mobile Hotspot `192.168.137.x`).
3. Click **QR Code** (or view the inline QR card) and scan it from the mobile app (**Settings → Connection → Scan Windows Hub QR Code**).
4. Once connected, **Connected Phone** updates with the device name, IP, and round-trip rate.

---

## Firewall & Network Configuration

If the mobile app stalls on `Connecting...`, Windows Defender Firewall may be blocking inbound connections on your Wi-Fi profile:

1. Ensure Windows marks your home Wi-Fi as a **Private** network (not Public), or add explicit inbound rules in an **Administrator PowerShell**:
   ```powershell
   netsh advfirewall firewall add rule name="ApexDrive Hub" dir=in action=allow protocol=TCP localport=9731
   netsh advfirewall firewall add rule name="ApexDrive Telemetry" dir=in action=allow protocol=UDP localport=20777
   ```
2. Alternatively, use the **Check IP** tool on the **Connect** tab to inspect reachability and verify the mobile phone's local subnet.

---

## Using Virtual Controllers & Live Telemetry

- **Input Mapping:** Mobile inputs map dynamically to XInput:
  - Left Stick (`steering`, `leftStickY`), Right Stick (`rightStickX`, `rightStickY`)
  - Triggers (`throttle` / `btn_r2` / `btn_rt` / `btn_shoot` -> Right Trigger, `brake` / `btn_l2` / `btn_lt` / `btn_aim` -> Left Trigger)
  - Digital Xbox (`btn_a`, `btn_b`, `btn_x`, `btn_y`, `btn_lb`, `btn_rb`, `btn_start`, `btn_back`, D-Pad) + PlayStation (`btn_cross`, `btn_circle`, `btn_square`, `btn_triangle`, `btn_l1`, `btn_r1`, `btn_l3`, `btn_r3`, `btn_options`, `btn_share`) + Racing/FPS semantic aliases
- **Emergency Stop (`Stop All`):** Immediately zeroes all virtual axes and triggers and releases all buttons.
- **Telemetry Simulation:** On the **Live Monitor** tab, click **Test Demo Telemetry** to verify dashboard gauges on your phone even when no F1 game is running.

---

## Running Unit & Integration Tests

```powershell
cd windows_hub
python -m unittest discover -s tests -v
```
Tests verify controller state neutral resets, virtual gamepad simulation handling, WebSocket handshake & token validation, axis clamping, stale-input watchdog behavior, F1 22–25 UDP packet parsing, and LAN QR helper utilities.

---

## Troubleshooting

- **Warning banner: `Virtual Controller Driver Needed (Simulation mode only)`:** Install [ViGEmBus](https://github.com/nefarius/ViGEmBus/releases) and restart `ApexDrive.exe` / `python hub\main.py`.
- **`WinError 10048` (port already in use):** Another ApexDrive instance or app is already bound to `9731`. Close it or launch with `--port 9732`.
- **Blank/missing taskbar icon when launching `.py` script vs `.exe`:** PyInstaller sets the icon via `windows_hub.spec`; both `gui_qt.py` and `gui_tk.py` also configure Windows `AppUserModelID` and window/taskbar `HICON` handles at startup.

See [Troubleshooting Guide](../docs/TROUBLESHOOTING.md) for additional fixes.
