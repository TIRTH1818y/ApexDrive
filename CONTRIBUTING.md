# Contributing to ApexDrive

Thank you for your interest in contributing to **ApexDrive**! This project spans two coordinated applications:
- **`mobile/`** — Flutter Android controller application
- **`windows_hub/`** — Python WebSocket & virtual XInput desktop hub

To keep both applications reliable and compatible, please follow the workflow and quality checks below.

---

## Development Setup

### Prerequisites
- **Mobile (`mobile/`):** Flutter SDK `>=3.3.0`, Dart SDK `>=3.3.0 <4.0.0`, Android SDK / platform tools
- **Windows Hub (`windows_hub/`):** Python `3.10+`, `pip install -r windows_hub/requirements.txt` (and optional `PySide6-Essentials>=6.5.0`), plus [ViGEmBus](https://github.com/nefarius/ViGEmBus/releases) on Windows for hardware virtual-controller testing

---

## Workflow

1. **Fork & Branch:** Create a focused branch from `main` (e.g., `fix/gyro-deadzone` or `feat/preset-export`).
2. **Preserve Protocol Compatibility:** Any changes to WebSocket messages must preserve compatibility with [WebSocket Protocol v1.0](docs/PROTOCOL.md) or update both `mobile/lib/network/ws_protocol.dart` and `windows_hub/hub/server.py` together, alongside documentation and tests.
3. **Avoid Hardcoding Environment Secrets or Personal Paths:** Never commit local IP addresses, personal filesystem paths, keystores, `.jks` files, or compiled `.exe`/`.apk`/`.msi` binaries.
4. **Update Documentation:** If you add controls, CLI flags, settings, or network behaviors, update the relevant README or `docs/` guide.

---

## Verification Checklist Before Submitting a PR

Run all checks locally before opening a pull request:

### Mobile App (`mobile/`)
```bash
cd mobile
flutter pub get
flutter analyze
flutter test
```
Expected result: `No issues found!` and zero failing tests.

### Windows Hub (`windows_hub/`)
```bash
cd windows_hub
python -m unittest discover -s tests -v
```
Expected result: All tests pass without errors or skipped assertions.

---

## Pull Request Guidelines

- Keep changes scoped cleanly to a single fix or feature.
- Describe **what changed**, **why**, and **how you tested** (include device/OS details when relevant).
- If modifying UI flows or controller graphics, include before/after screenshots.
