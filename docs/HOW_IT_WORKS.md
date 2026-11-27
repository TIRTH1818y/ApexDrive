# How ApexDrive Works

This guide explains what happens behind the scenes from the moment you pair your phone until your PC game reacts to an analog stick movement, trigger press, or steering wheel tilt.

---

## Connection & Runtime Sequence

```mermaid
sequenceDiagram
    participant Phone as ApexDrive Mobile (Android)
    participant Hub as Windows Hub (TCP :9731)
    participant Gamepad as ViGEmBus Xbox 360 Device
    participant Game as PC Game / F1 UDP (:20777)

    Phone->>Hub: WebSocket Connect (ws://PC-IP:9731/apex)
    Hub-->>Phone: connectionStatus (virtualControllerActive, telemetryActive)
    Phone->>Hub: pairing { deviceName, token? }
    Hub-->>Phone: pairingAck { accepted: true }

    loop Every ~16.6ms (60 Hz)
        Phone->>Phone: Poll Touch + Gyro -> SteeringInputManager priority
        Phone->>Hub: controlState { steering, leftStickY, rightStickX, rightStickY, throttle, brake, buttons }
        Hub->>Hub: Clamp axes [-1..1] / [0..1] + update watchdog timer
        Hub->>Gamepad: VX360Gamepad left_joystick / right_joystick / triggers / buttons
        Gamepad->>Game: Native XInput report
    end

    loop Every 1000ms
        Phone->>Hub: heartbeat
        Hub-->>Phone: heartbeatAck -> Mobile calculates RTT ms
    end

    opt F1 UDP Telemetry Active
        Game-->>Hub: UDP CarTelemetry / LapData / CarStatus (:20777)
        Hub-->>Phone: telemetry { speed, rpm, gear, drs, lap times, tyres }
    end

    opt Disconnect or >1.0s Stale Input
        Hub->>Gamepad: Reset all axes & release all buttons
    end
```

---

## 1. QR Pairing Payload

When Windows Hub opens, `ui_helpers.get_local_ips()` inspects active IPv4 interfaces (prioritizing Wi-Fi and Hotspot subnets such as `192.168.137.x`). Clicking **QR Code** generates JSON containing the selected host and port (`{"ip": "<selected-ip>", "port": 9731}`).

`QrScannerModal` on Android accepts four formats cleanly:
1. JSON object: `{"ip": "...", "port": 9731, "token": "..."}`
2. URI strings: `ws://...`, `http://...`, or `apexdrive://...`
3. Host-port pairs: `<ip>:9731`
4. Bare IPv4 address / hostname (defaults to port `9731`)

---

## 2. Steering & Axis Arbitration (`SteeringInputManager`)

When **Motion Steering (Gyro)** is enabled, the phone's accelerometer tracks landscape screen-plane tilt simultaneously with on-screen touch controls. To prevent jitter when a player grabs a touch stick or steering wheel:

1. **Priority Order:**
   `Virtual Joystick` > `Touch Steering Wheel` > `D-Pad Steering` > `Gyroscope Tilt` > `Center (0.0)`
2. **Gyro Pipeline (`GyroSteeringProcessor`):**
   - Calculates screen-plane angle via `atan2` on accelerometer axes (`-90°..+90°`)
   - Subtracts user calibration offset (`gyroCalibrationOffset`)
   - Normalizes against `gyroMaxAngleDegrees`
   - Applies deadzone, response curve (`linear`, `exponential`, `progressive` / `f1_sharp`, `soft`), sensitivity multiplier, optional inversion, and Exponential Moving Average (EMA) smoothing (`gyroSmoothing`).

---

## 3. XInput Emulation (`VirtualGamepad`)

Windows Hub maintains a single global `ControllerState` object:
- Axes:
  - `steering` & `left_stick_y` -> Xbox 360 Left Thumbstick (`sThumbLX`, `sThumbLY`, `[-32767, 32767]`)
  - `right_stick_x` & `right_stick_y` -> Xbox 360 Right Thumbstick (`sThumbRX`, `sThumbRY`)
  - `throttle` (or digital `btn_r2`/`btn_rt`/`btn_throttle`/`btn_shoot`) -> Right Trigger (`0..255`)
  - `brake` (or digital `btn_l2`/`btn_lt`/`btn_brake`/`btn_aim`) -> Left Trigger (`0..255`)
- Digital action IDs (`btn_a`, `btn_cross`, `btn_gear_up`, `btn_drs`, `dpad_*`, etc.) resolve through `_BTN_MAP` to `XUSB_BUTTON` bitmasks.

---

## 4. Safety Watchdog & Neutral Reset

To protect players if Wi-Fi drops while holding full throttle or turn lock:
- **Stale Control Timeout (`1.0s`):** `_monitor_stale()` resets all axes and buttons to `0` automatically whenever active control frames stop arriving for over `1.0` second.
- **Heartbeat Timeout (`5.0s`):** Drops dead client sockets after `5.0` seconds without messages.
- **Emergency Stop (`Stop All` / Mobile Quick Settings):** Resets all virtual axes and triggers immediately on demand.
