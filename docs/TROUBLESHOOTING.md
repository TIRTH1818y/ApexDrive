# ApexDrive Troubleshooting Guide

Use this checklist to resolve the most common setup, network, driver, and controller issues.

---

## 1. Windows Hub Shows "Virtual Controller Driver Needed" / Simulation Mode

**Symptom:** The Windows Hub status indicator is amber (`Simulation Mode`) instead of green (`Virtual Controller Active`), and PC games do not react to button presses even though Live Monitor responds.

**Fix:**
1. Download and install [ViGEmBus (`ViGEmBusSetup_x64.msi`)](https://github.com/nefarius/ViGEmBus/releases) as Administrator.
2. Completely close and relaunch **ApexDrive Windows Hub**.
3. Verify **Virtual Controller Active** appears in green before launching your game.

---

## 2. Mobile App Stays on "Disconnected" or Times Out

**Causes & Fixes:**
1. **Windows Firewall blocking TCP `9731`:**
   Open PowerShell as Administrator and run:
   ```powershell
   netsh advfirewall firewall add rule name="ApexDrive Hub" dir=in action=allow protocol=TCP localport=9731
   ```
   Also check Windows **Network & Internet Settings** to make sure your Wi-Fi profile is set to **Private**, not Public.
2. **Wrong network adapter IP selected in Hub:**
   If you have VPN adapters, WSL, VirtualBox/VMware adapters, or multiple networks, choose your actual **Wi-Fi / LAN** IPv4 address from the **LAN IP** dropdown in the Hub's **Connect** tab.
3. **Router AP / Client Isolation:**
   Some public, university, or guest routers block device-to-device traffic on Wi-Fi. Test with your phone's **Mobile Hotspot** or **USB `adb reverse tcp:9731 tcp:9731`** to verify.

---

## 3. Connected in Hub, But Game Ignores Controller

**Fix:**
1. Open the Windows Hub **Live Monitor** tab and press buttons on your phone. Verify sliders and buttons light up in Live Monitor.
2. Confirm the game actually supports **Xbox 360 / XInput controllers** (some PC games default input mode to Keyboard/Mouse and require switching to Controller in game settings).
3. If using Steam, verify **Steam Input** / **Xbox Configuration Support** isn't conflicting, or launch the hub *before* starting the game so Windows registers the Xbox 360 device at game startup.

---

## 4. Steering Wheel or Tilt Gyroscope Drifts / Pulls to One Side

**Fix:**
1. Hold your phone naturally in landscape orientation and tap **Calibrate Center** under **Settings → Controller → Motion Steering (Gyro)** (or **Calibrate Gyro Center** in the Gameplay Quick Settings menu `⚙`).
2. Lower **Motion Sensitivity** or increase **Tilt Angle Limit** under **Settings → Controller**, or slightly raise **Dead Zone (Drift Filter)** for thumbsticks/wheels.
3. Wait a moment flat or tap **Reset** next to **Calibrate Center** to zero the calibration offset (`gyroCalibrationOffset`).

---

## 5. QR Scanner Does Not Open Camera

**Fix:**
1. Check Android **App Info → Permissions → Camera** and allow camera access.
2. Or simply type your Hub IP and port (`<PC-IP>:9731`) into the manual field at the bottom of the QR dialog or directly in **Settings → Connection**.

---

## 6. No Live Speed/RPM on Racing Telemetry Dashboard

**Fix:**
1. First click **Test Demo Telemetry** on the Windows Hub **Live Monitor** tab — if the dashboard updates with simulated speed/RPM, your phone-to-hub link works properly.
2. For EA SPORTS F1 games (`2022`–`2025` format), enable **UDP Telemetry = On**, **UDP IP Address = `127.0.0.1`**, and **UDP Port = `20777`**.
3. Ensure Windows Firewall allows inbound UDP port `20777`.
