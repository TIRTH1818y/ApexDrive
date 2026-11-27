# ApexDrive Installation & Setup Guide

Follow this guide to set up both the **ApexDrive Windows Hub** (`windows_hub/`) on your PC and the **ApexDrive Mobile App** (`mobile/`) on Android.

---

## Part 1 — Windows PC Setup

### Step 1: Install the ViGEmBus Virtual Controller Driver (Required for Games)

Windows requires a kernel-mode bus driver before PC games can recognize a virtual Xbox 360 controller.

1. Download **`ViGEmBusSetup_x64.msi`** from the official [ViGEmBus Releases page](https://github.com/nefarius/ViGEmBus/releases).
2. Double-click the `.msi` installer (or place it next to `INSTALL_BUS_DRIVER.bat` in the repository root and run `INSTALL_BUS_DRIVER.bat`) and accept the Windows UAC administrator prompt.
3. Complete the setup wizard.

> **Note:** If ViGEmBus is not installed, ApexDrive Windows Hub still opens and shows live inputs in **Preview / Simulation Mode**, but PC games will not see a virtual Xbox controller.

---

### Step 2: Install & Run ApexDrive Windows Hub

#### Option A — Using the Standalone Release Executable (`ApexDrive.exe`)
1. Download [`ApexDrive.exe`](https://github.com/TIRTH1818y/ApexDrive/releases/latest/download/ApexDrive.exe) from [GitHub Releases](https://github.com/TIRTH1818y/ApexDrive/releases/latest) and double-click it to launch.
2. Confirm the top status pill reads **Xbox Controller Ready** (green).

#### Option B — Running from Source (Python 3.10+)
1. Verify Python `3.10` or newer is installed (`python --version`).
2. Install required dependencies:
   ```powershell
   cd windows_hub
   pip install -r requirements.txt
   pip install PySide6-Essentials   # Optional: recommended modern desktop GUI
   ```
3. Launch the hub:
   ```powershell
   python hub\main.py
   ```
   Or double-click [`start_hub.bat`](../start_hub.bat) in the repository root.

#### Option C — Building Your Own Standalone `ApexDrive.exe`
```powershell
cd windows_hub
pip install pyinstaller websockets qrcode PySide6-Essentials
pyinstaller --clean --noconfirm windows_hub.spec
```
The compiled binary appears at `windows_hub\dist\ApexDrive.exe`.

---

### Step 3: Allow Windows Firewall Ports

Run **PowerShell as Administrator** so your phone can connect over Wi-Fi:

```powershell
netsh advfirewall firewall add rule name="ApexDrive Hub" dir=in action=allow protocol=TCP localport=9731
netsh advfirewall firewall add rule name="ApexDrive Telemetry" dir=in action=allow protocol=UDP localport=20777
```

---

## Part 2 — Android Phone Setup

### Option A — Installing Prebuilt Split APKs
Download directly from [GitHub Releases](https://github.com/TIRTH1818y/ApexDrive/releases/latest):
- [**`ApexDrive.apk`**](https://github.com/TIRTH1818y/ApexDrive/releases/latest/download/ApexDrive.apk) (`arm64-v8a`) — For almost all modern 64-bit Android phones.
- [**`ApexDrive-armeabi-v7a.apk`**](https://github.com/TIRTH1818y/ApexDrive/releases/latest/download/ApexDrive-armeabi-v7a.apk) — For older 32-bit Android devices.

Enable **Install unknown apps** if prompted by Android and open the APK to install.

### Option B — Building & Installing from Source (Flutter)
1. Ensure Flutter SDK (`>=3.3.0`) and Android platform tools (`adb`) are configured.
2. Connect your Android phone with **USB Debugging** enabled (or open an Android emulator).
3. Fetch packages and run or build:
   ```bash
   cd mobile
   flutter pub get

   # Run directly on connected phone:
   flutter run --release

   # Or build compact split release APKs:
   flutter build apk --release --split-per-abi --target-platform android-arm64,android-arm
   ```
   On Windows, you can also run [`build_apk.bat`](../build_apk.bat) from the repository root to generate `ApexDrive.apk` (`arm64-v8a`) and `ApexDrive-armeabi-v7a.apk`.

---

## Part 3 — Pairing Phone & PC

### Wi-Fi / Mobile Hotspot Pairing (Recommended)
1. Connect both your Android phone and Windows PC to the **same Wi-Fi network** (or connect your PC to your phone's Wi-Fi hotspot).
2. On Windows Hub (**Connect** tab), verify the correct **LAN IP** is selected in the dropdown.
3. On Android ApexDrive, open **Settings → Connection → Scan Windows Hub QR Code**.
4. Point the camera at the hub's QR code. Connection starts automatically.

### USB Cable Pairing (`adb reverse` — Zero Wi-Fi Required)
1. Enable **Developer Options → USB Debugging** on Android and connect via USB cable.
2. Run on PC:
   ```powershell
   adb reverse tcp:9731 tcp:9731
   ```
3. In ApexDrive Mobile (**Settings → Connection**), set **PC Address** to `127.0.0.1`, port `9731`, and tap **Connect**.

---

## Part 4 — Optional F1 UDP Telemetry Setup (EA SPORTS F1 22–25)

1. Launch F1 and go to **Options → Settings → Telemetry Settings**.
2. Set **UDP Telemetry** = `On`.
3. Set **UDP IP Address** = `127.0.0.1`.
4. Set **UDP Port** = `20777`.
5. Set **UDP Send Rate** = `60Hz` and **UDP Format** = `2025` (or `2022`–`2025`).
