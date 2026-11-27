# ApexDrive System Architecture

**ApexDrive** splits mobile controller rendering/input capture (**`mobile/`**, Flutter Android) from OS virtual hardware injection and telemetry ingestion (**`windows_hub/`**, Python Desktop Hub), linked over a low-latency JSON WebSocket connection (`ws://<host>:9731/apex`).

---

## High-Level Component Diagram

```mermaid
flowchart LR
    subgraph Android["ApexDrive Mobile (Flutter / Android)"]
        direction TB
        Home["Home Gallery & Custom Layouts<br/>(SharedPreferences)"]
        Editor["Overlay Layout Editor &<br/>Visual Button Library"]
        Gameplay["Landscape Gameplay Screen<br/>(Touch Sticks, Wheel, Pedals, Buttons)"]
        Sensors["Accelerometer Stream<br/>(GyroSteeringProcessor)"]
        Priority["SteeringInputManager<br/>(Joystick > Wheel > D-Pad > Gyro > Center)"]
        WsMobile["WsClient<br/>(60 Hz Sender + Heartbeat)"]

        Home --> Gameplay
        Home --> Editor
        Editor --> Home
        Gameplay --> Priority
        Sensors --> Priority
        Priority --> WsMobile
        Gameplay --> WsMobile
    end

    subgraph Network["Local Network / USB ADB Reverse"]
        WS["WebSocket JSON v1.0<br/>TCP Port 9731 (/apex)"]
    end

    subgraph Windows["ApexDrive Windows Hub (Python 3.10+)"]
        direction TB
        Server["ApexDriveHub (asyncio)<br/>Handshake, Clamp, Watchdogs"]
        GUI["Desktop GUI<br/>PySide6 (gui_qt.py) / Tkinter (gui_tk.py)"]
        VPad["VirtualGamepad (vgamepad)<br/>Xbox 360 / Simulation Fallback"]
        UDP["F125TelemetryParser<br/>(UDP Port 20777)"]
        ViGEm["ViGEmBus Kernel Driver<br/>(XInput Controller)"]

        Server --> GUI
        Server --> VPad
        VPad --> ViGEm
        UDP --> Server
    end

    subgraph Games["Windows PC Games"]
        Game["Steam / Xbox App / EA F1 / Shooters / Racing<br/>(Reads XInput Gamepad)"]
        F1UDP["F1 22–25 UDP Telemetry<br/>(Optional Dashboard Feed)"]
    end

    WsMobile <-->|controlState, buttonEvent,<br/>pairing, heartbeat, telemetry| WS
    WS <--> Server
    ViGEm -->|XInput Events| Game
    F1UDP -.->|UDP 20777| UDP
```

---

## Mobile Client Architecture (`mobile/lib/`)

### 1. Navigation & Orientation Control (`main.dart`)
- Uses `GoRouter` with declarative routes: `/onboarding`, `/home`, `/drive`, `/editor`, `/settings`, `/dashboard`.
- `_OrientationNavigatorObserver` inspects `PageRoute` transitions:
  - Locks `landscapeLeft` / `landscapeRight` and `immersiveSticky` system UI for `/drive` and `/editor`.
  - Restores flexible orientations (`portraitUp`, `portraitDown`, `landscapeLeft`, `landscapeRight`) with `edgeToEdge` UI on `/home`, `/settings`, `/onboarding`, and `/dashboard`.
  - Ignores `PopupRoute` dialogs/menus so opening a popup inside landscape Gameplay or Editor never triggers portrait flicker.

### 2. State Management (`core/providers.dart`)
Built on `flutter_riverpod`:
- `sharedPreferencesProvider` — Local storage backing settings and saved custom layouts.
- `settingsProvider` (`SettingsNotifier`) — Persists `AppSettings` (connection host/port, steering curves, gyro tuning, pedal bounds, visual themes, game profile, onboarding completion).
- `layoutStoreProvider` (`LayoutStoreNotifier`) — Manages immutable built-in defaults (`classic_gamepad`, `racing_controller`, `fps_controller`) and persistent user custom layouts (`LayoutModel` with normalized `[0, 1]` coordinates `nx`, `ny`, `nw`, `nh`).
- `wsClientProvider` (`WsClient`) — Maintains active `IOWebSocketChannel`, auto-reconnect timers, heartbeat RTT calculation, pairing handshake, and live telemetry stream.

### 3. Input Pipeline (`features/gameplay/` & `core/services/`)
- `GameplayScreen` runs a 60 Hz frame ticker pushing unified `ControlStateMsg` payloads.
- `SteeringInputManager` enforces deterministic arbitration so simultaneous touch and tilt inputs never fight each other:
  `Virtual Joystick > Touch Steering Wheel > D-Pad Steering > Gyroscope Tilt > Center (0.0)`.
- `GyroSteeringProcessor` computes landscape screen-plane tilt via `atan2`, applies calibration offset, max lock clamp, deadzone, sensitivity, response curves, EMA smoothing, and optional auto-center.

---

## Windows Hub Architecture (`windows_hub/hub/`)

### 1. Server & Safety Engine (`server.py`)
- **`ApexDriveHub`**: Runs an `asyncio` WebSocket server (default `0.0.0.0:9731`) plus background tasks for:
  - **Stale Control Watchdog (`_monitor_stale`)**: Resets all axes and releases all buttons if `STALE_CONTROL_TIMEOUT_S` (`1.0` second) elapses without fresh input, and drops dead sockets after `HEARTBEAT_TIMEOUT_S` (`5.0` seconds).
  - **UDP Telemetry Receiver (`_receive_telemetry`)**: Listens on UDP `20777` and parses EA SPORTS F1 packet formats (2022–2025 Packet Formats) using `F125TelemetryParser`.
- **`VirtualGamepad`**: Wraps bundled `vgamepad` (`VX360Gamepad` + `ViGEmClient.dll`). If ViGEmBus is missing, sets `is_real = False` cleanly and continues operating in Simulation Mode so UI live monitors and tests still run without crashing.

### 2. Desktop Presentation (`gui.py`, `gui_qt.py`, `gui_tk.py`, `ui_helpers.py`)
- `gui.py` automatically loads the modern Qt6 dark interface (`gui_qt.py` via `PySide6`) when available, and gracefully falls back to `gui_tk.py` (`tkinter`) when running headless-free minimalist Python installs.
- `ui_helpers.py` isolates theme palette constants, local IPv4 interface enumeration (`get_local_ips`), QR JSON payload generation (`build_qr_payload`), button alias grouping for the Live Monitor, and thread-safe ring logging (`HubLogBuffer`).

---

## Layout Coordinate Normalization

Every `ControlDefinition` inside a `LayoutModel` stores normalized coordinates `(nx, ny, nw, nh)` in the range `[0.0, 1.0]` relative to the landscape viewport width and height. This lets layouts edited on one phone scale cleanly onto different Android display resolutions and aspect ratios without pixel clipping.
