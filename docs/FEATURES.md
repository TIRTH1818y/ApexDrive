# ApexDrive Features Reference

This document summarizes the verified capabilities of **ApexDrive Mobile** (`mobile/`) and **ApexDrive Windows Hub** (`windows_hub/`).

---

## 1. Home Screen & Controller Selection

- **2-Column Responsive Grid:** Separates controllers cleanly into **Default Controllers** and **My Custom Controllers**.
- **Built-in Default Controllers:**
  - **Classic Gamepad:** Dual thumbsticks, `LT`/`RT` triggers, `LB`/`RB` bumpers, `D-Pad`, `Back`/`Start`, and Xbox `A`/`B`/`X`/`Y` face buttons.
  - **Racing Controller:** Large steering wheel, vertical/drag throttle & brake pedals, sequential gear paddles, handbrake, DRS/ERS, and cockpit telemetry instrument cluster.
  - **FPS Controller:** Dual move & camera/aim sticks with ergonomic `Aim (LT)`, `Shoot (RT)`, reload, jump, crouch, sprint, and equipment actions.
- **Immediate Landscape Launch:** Tapping any controller card opens Gameplay mode immediately in locked landscape without extra confirmation screens.
- **Immutable Defaults:** Default controllers can never be overwritten; tapping **Edit** on a default creates an editable custom copy.

---

## 2. Custom Controller Editor & Visual Button Library

- **Create Flow (`+ Create Controller`):** Prompts for a name and offers **Blank Layout** or **Default Template**, opening straight into the landscape editor.
- **Unobstructed Top-Overlay Toolbar:** Keeps all essential editing tools at the top without sidebars shrinking the controller preview:
  - **Add Control** (opens Visual Button Library modal)
  - **Select**, **Move**, **Resize** modes
  - **Button Mapping** inspector
  - **Delete**, **Undo**, **Redo**, **Save**, **Reset**
  - **Advanced Settings** expandable menu (`Show Grid`, `Snap to Grid`, `Duplicate`, `Bring Forward`, `Send Backward`, `Lock Position`)
- **Visual Button Library:** Categorized vector-graphic catalog including:
  - `Sticks & D-Pad`: Left Stick, Right Stick, Virtual Joystick, D-Pad Group, D-Pad Steering, Left/Right Steer Buttons
  - `A / B / X / Y`: Full ABXY cluster and individual `A`, `B`, `X`, `Y` buttons
  - `PlayStation`: Face group and individual `Cross`, `Circle`, `Square`, `Triangle`, `L1`, `L2`, `R1`, `R2`, `L3`, `R3`, `Options`, `Share`, `Touchpad`
  - `Steering & Pedals`: Steering Wheel, Vertical/Horizontal Throttle & Brake sliders, Clutch Pedal, Combined Pedal
  - `Shifting & Racing`: Gear Up/Down, Sequential Shifter, Neutral, DRS, ERS, MFD, Pit Limiter, Radio, Flashback, Look Left/Right, Camera, Pause
  - `Dashboard & Custom`: Central Telemetry Dashboard, individual gauges/bars/cards, Custom Button, Custom Axis, Custom Label

---

## 3. Input Handling, Gyro & Game Profiles

- **Dual Thumbstick + Trigger XInput Fidelity:** Streams simultaneous `steering` (`LX`), `leftStickY` (`LY`), `rightStickX` (`RX`), `rightStickY` (`RY`), `throttle` (`RT`), `brake` (`LT`), `clutch`, and button maps at 60 Hz.
- **Motion Steering (Gyroscope):** Uses landscape accelerometer tilt (`sensors_plus`) with configurable tilt range, calibration offset, deadzone, sensitivity, EMA smoothing, response curves (`linear`, `exponential`, `progressive`, `soft`), inversion, and auto-centering.
- **Input Priority Manager:** `Virtual Joystick > Touch Wheel > D-Pad > Gyroscope > Center`.
- **Game Compatibility Profiles:** Built-in guidance presets for *Standard PC Games*, *Racing & Driving*, *Open World*, *FPS & Shooters*, *Action & Adventure*, and *Custom Mapping*.

---

## 4. Onboarding, Settings & Pairing

- **6-Step Onboarding Tutorial:** Explains PC connection, selecting defaults, creating custom controllers, arranging controls, mapping actions, and starting play (`Skip`, `Next`, `Get Started`). Re-accessible anytime from **Settings → Help**.
- **QR Code & Manual Pairing:** Rear-camera QR scan (`mobile_scanner`) parsing JSON, `ws://`, `apexdrive://`, or `IP:PORT`, plus manual IP/Port input with `Home Wi-Fi (LAN)` and `Remote / DDNS` quick switches.
- **Telemetry Cockpit:** Live gear, speed (`km/h` or `mph`), RPM LED shift bar, throttle/brake bars, DRS/ERS indicators, lap times, position, and tyre wear.

---

## 5. Windows Desktop Hub Features

- **Qt6 Dark UI (`gui_qt.py`) + Tkinter Fallback (`gui_tk.py`):** Works across full PySide6 bundles and lightweight standard Python environments.
- **Connect Tab:** Adapter/IP dropdown, scannable QR card, Copy URL, Enlarge QR dialog, Quick Start card, Connected Phone details, **Check IP** TCP reachability tester, and **Install Driver** button.
- **Live Monitor Tab:** Real-time axis & pedal sliders, dual-alias button grid (Xbox / PlayStation / D-Pad / Racing), **Stop All** emergency reset button, and **Test Demo Telemetry** toggle.
- **Logs Tab & CLI Mode:** Live inspectable hub log buffer plus headless `--cli` mode with `--port`, `--udp-port`, `--token`, and `--no-monitor`.
