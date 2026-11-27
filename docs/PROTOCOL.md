# ApexDrive — WebSocket Protocol Specification

**Version:** 1.0  
**Transport:** WebSocket (`ws://<host>:9731/apex`)  
**Format:** JSON, UTF-8  
**Default port:** `9731` (TCP) · **Telemetry UDP listener:** `20777` (UDP)

---

## Message envelope

Every message has this top-level structure:

```json
{
  "type": "controlState",
  "seq": 42,
  "protocolVersion": "1.0"
}
```

| Field | Type | Description |
|---|---|---|
| `type` | string | Message type identifier |
| `seq` | integer | Monotonically increasing sequence number per sender |
| `protocolVersion` | string | `"1.0"` |

---

## Message types

### Phone → Hub

#### `controlState`
Sent at ~60 Hz with the full analog + button state. The hub replaces its current controller state on each message.

```json
{
  "type": "controlState",
  "seq": 100,
  "protocolVersion": "1.0",
  "steering": -0.42,
  "leftStickY": 0.0,
  "rightStickX": 0.15,
  "rightStickY": -0.08,
  "throttle": 0.85,
  "brake": 0.0,
  "clutch": 0.0,
  "buttons": {
    "btn_a": false,
    "btn_gear_up": true
  }
}
```

| Field | Type | Range | Description |
|---|---|---|---|
| `steering` | float | −1.0 .. 1.0 | Left Stick X / Steering (`-1.0` = Left, `1.0` = Right) |
| `leftStickY` | float | −1.0 .. 1.0 | Left Stick Y (`1.0` = Up / Forward) |
| `rightStickX` | float | −1.0 .. 1.0 | Right Stick X (`-1.0` = Left, `1.0` = Right) |
| `rightStickY` | float | −1.0 .. 1.0 | Right Stick Y (`1.0` = Up) |
| `throttle` | float | 0.0 .. 1.0 | Right Trigger (RT) / Gas pedal (`1.0` = full press) |
| `brake` | float | 0.0 .. 1.0 | Left Trigger (LT) / Brake pedal (`1.0` = full press) |
| `clutch` | float | 0.0 .. 1.0 | Clutch axis (`1.0` = full press) |
| `buttons` | object | — | Map of action ID → boolean |

**Hub behaviour:**
- Clamps `steering`, `leftStickY`, `rightStickX`, `rightStickY` to `[-1.0, 1.0]` and pedals to `[0.0, 1.0]`
- Logs warnings if incoming `steering` exceeds `[-1.5, 1.5]` or `throttle` exceeds `[-0.1, 1.1]`
- Resets all axes and buttons to neutral if no `controlState` / `buttonEvent` arrives within `STALE_CONTROL_TIMEOUT_S` (`1.0` second)

---

#### `buttonEvent`
Sent immediately on a discrete button press or release.

```json
{
  "type": "buttonEvent",
  "seq": 101,
  "protocolVersion": "1.0",
  "action": "btn_gear_up",
  "pressed": true
}
```

---

#### `pairing`
Sent immediately after the WebSocket connection opens.

```json
{
  "type": "pairing",
  "seq": 1,
  "protocolVersion": "1.0",
  "deviceName": "ApexDrive Mobile",
  "token": "optional-token-if-hub-requires-auth"
}
```

---

#### `heartbeat`
Sent periodically (default `1000` ms). Hub closes the connection if no valid frame or heartbeat is received within `HEARTBEAT_TIMEOUT_S` (`5.0` seconds).

```json
{
  "type": "heartbeat",
  "seq": 50,
  "protocolVersion": "1.0"
}
```

---

#### `layoutMeta`
Sent when the active controller layout changes on mobile.

```json
{
  "type": "layoutMeta",
  "seq": 5,
  "protocolVersion": "1.0",
  "layoutId": "classic_gamepad",
  "layoutName": "Classic Gamepad"
}
```

---

#### `toggleDemoTelemetry`
Requests the hub to start or stop synthetic demo telemetry streaming.

```json
{
  "type": "toggleDemoTelemetry",
  "seq": 12,
  "protocolVersion": "1.0",
  "enable": true
}
```

---

### Hub → Phone

#### `pairingAck`

```json
{
  "type": "pairingAck",
  "seq": 1,
  "protocolVersion": "1.0",
  "accepted": true,
  "token": "session-token",
  "reason": null
}
```

If `accepted` is `false` (for example invalid `--token`), the hub returns `reason` and closes the socket.

---

#### `heartbeatAck`

```json
{
  "type": "heartbeatAck",
  "seq": 51,
  "protocolVersion": "1.0"
}
```

Phone computes round-trip latency (`latencyMs`) using heartbeat send vs. ack timestamps.

---

#### `connectionStatus`
Sent upon connection and status updates.

```json
{
  "type": "connectionStatus",
  "seq": 1,
  "protocolVersion": "1.0",
  "virtualControllerActive": true,
  "telemetryActive": true,
  "hubVersion": "1.0.0"
}
```

| Field | Description |
|---|---|
| `virtualControllerActive` | `true` = real ViGEmBus Xbox 360 device active; `false` = simulation mode |
| `telemetryActive` | `true` = UDP telemetry listener bound (`20777`) |
| `hubVersion` | Hub semantic version (`"1.0.0"`) |

---

#### `telemetry`
Forwarded from F1 22–25 UDP packets (or Demo Telemetry mode) at up to ~20–60 Hz. Only populated fields are transmitted.

```json
{
  "type": "telemetry",
  "seq": 1000,
  "protocolVersion": "1.0",
  "data": {
    "speed": 287.3,
    "rpm": 11200.0,
    "gear": 7,
    "throttle": 0.98,
    "brake": 0.0,
    "steering": -0.12,
    "drsAllowed": true,
    "position": 3,
    "currentLap": 14,
    "lastLapTimeMs": 92450,
    "currentLapTimeMs": 34120,
    "bestLapTimeMs": 91880,
    "tyreWearFl": 0.18,
    "tyreWearFr": 0.22,
    "tyreWearRl": 0.14,
    "tyreWearRr": 0.16
  }
}
```

---

#### `error`

```json
{
  "type": "error",
  "seq": 3,
  "protocolVersion": "1.0",
  "code": "NOT_PAIRED",
  "message": "Send pairing handshake first"
}
```

| Code | Meaning |
|---|---|
| `PARSE_ERROR` | Invalid JSON received |
| `NOT_PAIRED` | Message received before pairing |
| `INVALID_TOKEN` | Supplied token did not match hub `--token` |

---

## Action IDs

### Axes
| Action ID | Description |
|---|---|
| `axis_steer` | Left Stick X / Steering axis |
| `axis_throttle` | Right Trigger (RT) / Throttle axis |
| `axis_brake` | Left Trigger (LT) / Brake axis |
| `axis_clutch` | Clutch axis |

### Digital & Semantic Button Mappings (XInput)
| Action IDs | Xbox 360 Target |
|---|---|
| `btn_a`, `btn_cross`, `btn_jump`, `btn_flashback`, `btn_nitro` | `A` |
| `btn_b`, `btn_circle`, `btn_crouch`, `btn_handbrake` | `B` |
| `btn_x`, `btn_square`, `btn_reload`, `btn_drs` | `X` |
| `btn_y`, `btn_triangle`, `btn_swap`, `btn_ers` | `Y` |
| `btn_l1`, `btn_lb`, `btn_tactical`, `btn_gear_down` | `LB` (`LEFT_SHOULDER`) |
| `btn_r1`, `btn_rb`, `btn_lethal`, `btn_gear_up` | `RB` (`RIGHT_SHOULDER`) |
| `btn_l2`, `btn_lt`, `btn_brake`, `btn_aim`, `axis_brake` | `LT` (`left_trigger` = 255) |
| `btn_r2`, `btn_rt`, `btn_throttle`, `btn_shoot`, `axis_throttle` | `RT` (`right_trigger` = 255) |
| `btn_l3`, `btn_sprint`, `btn_look_left` | `L3` (`LEFT_THUMB`) |
| `btn_r3`, `btn_melee`, `btn_look_right` | `R3` (`RIGHT_THUMB`) |
| `btn_start`, `btn_options`, `btn_pause` | `Start` |
| `btn_back`, `btn_share`, `btn_touchpad`, `btn_radio` | `Back` |
| `dpad_up`, `btn_mfd` | `D-Pad Up` |
| `dpad_down`, `btn_pit_limiter` | `D-Pad Down` |
| `dpad_left`, `dpad_right`, `btn_camera` | `D-Pad Left` / `Right` |
| `emergency_stop` | Releases all controls immediately |

---

## Disconnect behaviour

On any disconnect (clean close or error) or emergency stop (`emergency_stop`):
1. Hub resets `steering`, `left_stick_y`, `right_stick_x`, `right_stick_y`, `throttle`, `brake`, and `clutch` to `0.0`, and clears all active buttons.
2. Virtual gamepad calls `reset()` and `update()`.
3. Session is removed from the hub's active client set.
