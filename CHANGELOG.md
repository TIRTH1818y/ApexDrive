# Changelog

All notable changes to **ApexDrive** are documented in this file.

## [1.0.0] — 2026-11-27

### Added — ApexDrive Mobile (`mobile/`)
- **Home Screen Gallery:** Responsive 2-column controller grid separated into **Default Controllers** (`Classic Gamepad`, `Racing Controller`, `FPS Controller`) and **My Custom Controllers** with an empty state and `+ Create Controller` card.
- **Automatic Orientation Management:** Tapping any controller opens it immediately in locked landscape mode (`immersiveSticky`) and restores orientation cleanly when returning home or opening Settings.
- **Custom Controller Creation & Management:** Create custom layouts from blank templates or built-in defaults; rename, duplicate, edit, reset, and delete custom layouts with `SharedPreferences` persistence. Default presets remain immutable; editing a default creates a custom copy.
- **Redesigned Overlay Controller Editor:** Compact top overlay toolbar (`Add Control`, `Select`, `Move`, `Resize`, `Button Mapping`, `Delete`, `Undo`, `Redo`, `Save`, `Reset`, plus expandable `Advanced Settings` for snap/grid/layering) keeping the controller canvas unobstructed.
- **Visual Button Library:** Vector graphics library covering analogue sticks, D-pads, Xbox (`A`/`B`/`X`/`Y`, `LB`/`RB`, `LT`/`RT`), PlayStation (`Cross`/`Circle`/`Square`/`Triangle`, `L1`/`L2`/`R1`/`R2`, `L3`/`R3`), steering wheels, throttle/brake/clutch pedals, sequential gear paddles, and custom buttons.
- **Motion Steering (Gyroscope) & Priority Engine:** Landscape tilt steering with calibration, deadzone, sensitivity, EMA smoothing, response curves, and automatic input priority (`joystick > wheel > dpad > gyro > center`).
- **6-Step Onboarding & 4-Tab Settings:** Guided first-time tutorial (`Skip`, `Next`, `Get Started`), QR code pairing modal (`mobile_scanner`), LAN vs Remote/DDNS quick toggle, and `General` / `Connection` / `Controller` / `Help` settings tabs.
- **Telemetry Cockpit Dashboard:** Optional live telemetry widget displaying speed, gear, RPM shift lights, throttle/brake bars, DRS/ERS, lap times, and tyre data from F1 UDP streams (or demo simulation).

### Added — ApexDrive Windows Hub (`windows_hub/`)
- **Desktop Hub UI:** Modern dark-theme PySide6 (`gui_qt.py`) interface with Tkinter (`gui_tk.py`) fallback, live `Connect` / `Live Monitor` / `Logs` tabs, scannable QR code generator, LAN IP detection, Emergency Stop (`Stop All`), demo telemetry test mode, and branded Windows `.ico`/taskbar integration (`ApexDrive.exe`).
- **Virtual Xbox 360 Controller Emulation:** Translates WebSocket inputs at 60 Hz into XInput via `vgamepad` + `ViGEmBus`, with clear Simulation fallback mode if `ViGEmBus` is not installed.
- **F1 UDP Telemetry Listener & Failsafe:** Listens on UDP port `20777` (F1 22–25 format header parsing for telemetry/lap/car status) and enforces stale input reset (`1.0s`) and heartbeat timeout (`5.0s`).
- **Standalone Build & Scripts:** `windows_hub/windows_hub.spec` (`ApexDrive.exe`), `start_hub.bat`, `INSTALL_BUS_DRIVER.bat`, and `build_apk.bat` (`--split-per-abi` release APKs).
