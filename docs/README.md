# ApexDrive Documentation Hub

Welcome to the documentation for **ApexDrive** (`mobile/` + `windows_hub/`).

---

## Documentation Index

| Guide | Purpose |
|---|---|
| [Installation & Setup](INSTALLATION.md) | Install ViGEmBus, run/build `windows_hub` and `mobile`, configure Windows Firewall, and pair over Wi-Fi or USB |
| [How ApexDrive Works](HOW_IT_WORKS.md) | Runtime sequence diagram, QR pairing payloads, 60 Hz stream, input priority arbitration, and safety watchdogs |
| [System Architecture](ARCHITECTURE.md) | High-level Mermaid architecture, Flutter client providers/routing, and Python Hub module design |
| [Features Reference](FEATURES.md) | Complete reference for Home controllers, Layout Editor, Visual Button Library, Gyro, Profiles, and Desktop Hub |
| [WebSocket Protocol v1.0](PROTOCOL.md) | Exact JSON message schemas (`controlState`, `buttonEvent`, `pairing`, `heartbeat`, `telemetry`) and XInput mapping |
| [Troubleshooting](TROUBLESHOOTING.md) | Solutions for firewall blocks, Simulation mode, camera QR issues, gyro calibration, and UDP telemetry |
| [FAQ](FAQ.md) | Common beginner questions covering compatibility, customization, and privacy |

---

## Application READMEs

- **[ApexDrive Mobile (`mobile/README.md`)](../mobile/README.md)** — Flutter Android app architecture, permissions, dependencies, build & test commands
- **[ApexDrive Windows Hub (`windows_hub/README.md`)](../windows_hub/README.md)** — Python desktop server, CLI options, PySide6/Tkinter GUIs, and PyInstaller executable builds

---

## Visual Assets

Screenshots and visual documentation assets belong in [`images/`](images/).
