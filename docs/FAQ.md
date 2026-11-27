# Frequently Asked Questions (FAQ)

### Does ApexDrive require cables or Bluetooth?
No cables or Bluetooth pairing are required. ApexDrive connects over your local **Wi-Fi network** or **Mobile Hotspot** via WebSocket (`ws://<host>:9731/apex`). If you prefer a wired connection or have restrictive Wi-Fi, you can also use **USB Debugging (`adb reverse tcp:9731 tcp:9731`)**.

---

### Which PC games work with ApexDrive?
Any Windows game that accepts standard **Xbox 360 / XInput controllers** works automatically once **ViGEmBus** is installed — including racing games (EA SPORTS F1, Forza Horizon, Assetto Corsa), shooters, open-world games (GTA V), action/RPG titles, and Steam Big Picture / Xbox App games. Games that only accept mouse & keyboard require an external remapping layer such as Steam Input.

---

### Why do I need to install ViGEmBus?
Windows does not let normal desktop programs pretend to be a physical Xbox controller without a signed kernel bus driver. **ViGEmBus** (`BSD-3-Clause`) provides the virtual Xbox 360 device interface that `windows_hub` controls.

---

### Can I customize button placement or create my own layouts?
Yes. Tap **`+ Create Controller`** on the Home screen to start from a **Blank Layout** or a **Default Template**. Use the top-overlay **Layout Editor** to add controls from the **Visual Button Library**, move/resize/recolor them, change action mappings, and save persistently. Built-in default presets cannot be overwritten accidentally — editing a default automatically creates a custom copy.

---

### Does ApexDrive collect analytics or send data over the internet?
No. All inputs, telemetry packets, settings, and saved controller layouts stay strictly on your devices and your local network. There are no user accounts, ads, or analytics SDKs.

---

### How do I revisit the first-time tutorial?
Open **Settings → Help** and tap **Open First-Time Tutorial** (or view the Game Compatibility Profiles list right below it).

---

### Can I run the Windows Hub without PySide6?
Yes. If `PySide6-Essentials` is not installed in your Python environment, `windows_hub/hub/gui.py` automatically falls back to the built-in **Tkinter** cockpit UI (`gui_tk.py`), and `python hub\main.py --cli` provides a terminal-only mode.
