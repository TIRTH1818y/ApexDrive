"""
ApexDrive — Universal Windows Controller Hub Server
===================================================
WebSocket server | Virtual gamepad | UDP telemetry receiver
"""

import asyncio
import json
import logging
import os
import socket
import struct
import sys
import time
import uuid
from dataclasses import dataclass, field
from typing import Any, Dict, Optional

import websockets
from websockets.server import ServerConnection

# ── Logging ────────────────────────────────────────────────────────────────────
logging.basicConfig(
    level=logging.INFO,
    format="[%(asctime)s] %(levelname)-8s %(name)s — %(message)s",
    datefmt="%H:%M:%S",
)
log = logging.getLogger("hub")

# ── Constants ──────────────────────────────────────────────────────────────────
PROTOCOL_VERSION = "1.0"
HUB_VERSION = "1.0.0"
DEFAULT_WS_PORT = 9731
DEFAULT_UDP_PORT = 20777  # F1 25 telemetry
HEARTBEAT_TIMEOUT_S = 5.0
STALE_CONTROL_TIMEOUT_S = 1.0


# ── Controller state ───────────────────────────────────────────────────────────
@dataclass
class ControllerState:
    steering: float = 0.0       # Left Stick X / Steering (-1..1)
    left_stick_y: float = 0.0   # Left Stick Y (-1..1, +1 = Up/Forward)
    right_stick_x: float = 0.0  # Right Stick X (-1..1)
    right_stick_y: float = 0.0  # Right Stick Y (-1..1, +1 = Up)
    throttle: float = 0.0       # Right Trigger / Throttle (0..1)
    brake: float = 0.0          # Left Trigger / Brake (0..1)
    clutch: float = 0.0         # Clutch (0..1)
    buttons: Dict[str, bool] = field(default_factory=dict)
    last_update: float = field(default_factory=time.monotonic)

    def reset(self):
        self.steering = 0.0
        self.left_stick_y = 0.0
        self.right_stick_x = 0.0
        self.right_stick_y = 0.0
        self.throttle = 0.0
        self.brake = 0.0
        self.clutch = 0.0
        self.buttons.clear()
        log.info("Controller state RESET to neutral")


# ── Virtual gamepad adapter ────────────────────────────────────────────────────
_CUR_DIR = os.path.dirname(os.path.abspath(__file__))
if _CUR_DIR not in sys.path:
    sys.path.insert(0, _CUR_DIR)

class VirtualGamepad:
    """
    Wraps a virtual Xbox-compatible controller.

    Real implementation requires ViGEmBus + vgamepad Python package.
    The hub clearly distinguishes whether a real virtual controller is active.
    """

    def __init__(self):
        self._active = False
        self._controller = None
        self._try_init()

    def _try_init(self):
        try:
            import vgamepad as vg  # type: ignore
            self._controller = vg.VX360Gamepad()
            self._active = True
            log.info("Virtual Xbox controller initialised (ViGEmBus present)")
        except ImportError:
            log.warning(
                "vgamepad not installed — virtual controller SIMULATED ONLY. "
                "Install ViGEmBus driver + `pip install vgamepad` for real input."
            )
        except Exception as e:
            log.warning(f"Virtual controller failed to init: {e} — SIMULATED")

    @property
    def is_real(self) -> bool:
        return self._active and self._controller is not None

    @property
    def status_text(self) -> str:
        return "REAL (ViGEmBus)" if self.is_real else "SIMULATED (no game input)"

    def apply(self, state: ControllerState):
        if not self.is_real:
            return
        try:
            import vgamepad as vg  # type: ignore
            c = self._controller

            # Steering / Left Stick X & Y
            steer = state.steering
            if steer == 0.0:
                if state.buttons.get("dpad_left") or state.buttons.get("steer_left"):
                    steer = -1.0
                elif state.buttons.get("dpad_right") or state.buttons.get("steer_right"):
                    steer = 1.0
            raw_lx = max(-32767, min(32767, int(steer * 32767)))
            raw_ly = max(-32767, min(32767, int(state.left_stick_y * 32767)))
            c.left_joystick(x_value=raw_lx, y_value=raw_ly)

            # Right Stick X & Y (Camera Look / Aim)
            raw_rx = max(-32767, min(32767, int(state.right_stick_x * 32767)))
            raw_ry = max(-32767, min(32767, int(state.right_stick_y * 32767)))
            c.right_joystick(x_value=raw_rx, y_value=raw_ry)

            # Right Trigger → Throttle / Fire / Accelerate (analogue or digital)
            rt_pressed = (
                state.buttons.get("btn_r2", False)
                or state.buttons.get("btn_rt", False)
                or state.buttons.get("btn_throttle", False)
                or state.buttons.get("btn_shoot", False)
                or state.buttons.get("axis_throttle", False)
            )
            throttle_val = max(int(state.throttle * 255), 255 if rt_pressed else 0)
            c.right_trigger(value=max(0, min(255, throttle_val)))

            # Left Trigger → Brake / Aim / Reverse (analogue or digital)
            lt_pressed = (
                state.buttons.get("btn_l2", False)
                or state.buttons.get("btn_lt", False)
                or state.buttons.get("btn_brake", False)
                or state.buttons.get("btn_aim", False)
                or state.buttons.get("axis_brake", False)
            )
            brake_val = max(int(state.brake * 255), 255 if lt_pressed else 0)
            c.left_trigger(value=max(0, min(255, brake_val)))

            # Comprehensive button mapping (Universal Xbox 360 XInput + Racing + FPS + PS5 aliases)
            _BTN_MAP = {
                # Racing action buttons
                "btn_gear_up": vg.XUSB_BUTTON.XUSB_GAMEPAD_RIGHT_SHOULDER,
                "btn_gear_down": vg.XUSB_BUTTON.XUSB_GAMEPAD_LEFT_SHOULDER,
                "btn_drs": vg.XUSB_BUTTON.XUSB_GAMEPAD_X,
                "btn_ers": vg.XUSB_BUTTON.XUSB_GAMEPAD_Y,
                "btn_mfd": vg.XUSB_BUTTON.XUSB_GAMEPAD_DPAD_UP,
                "btn_radio": vg.XUSB_BUTTON.XUSB_GAMEPAD_BACK,
                "btn_pit_limiter": vg.XUSB_BUTTON.XUSB_GAMEPAD_DPAD_DOWN,
                "btn_camera": vg.XUSB_BUTTON.XUSB_GAMEPAD_DPAD_RIGHT,
                "btn_pause": vg.XUSB_BUTTON.XUSB_GAMEPAD_START,
                "btn_flashback": vg.XUSB_BUTTON.XUSB_GAMEPAD_A,
                "btn_handbrake": vg.XUSB_BUTTON.XUSB_GAMEPAD_B,
                "btn_nitro": vg.XUSB_BUTTON.XUSB_GAMEPAD_A,
                "btn_look_left": vg.XUSB_BUTTON.XUSB_GAMEPAD_LEFT_THUMB,
                "btn_look_right": vg.XUSB_BUTTON.XUSB_GAMEPAD_RIGHT_THUMB,

                # FPS / Action semantic aliases
                "btn_jump": vg.XUSB_BUTTON.XUSB_GAMEPAD_A,
                "btn_crouch": vg.XUSB_BUTTON.XUSB_GAMEPAD_B,
                "btn_reload": vg.XUSB_BUTTON.XUSB_GAMEPAD_X,
                "btn_swap": vg.XUSB_BUTTON.XUSB_GAMEPAD_Y,
                "btn_sprint": vg.XUSB_BUTTON.XUSB_GAMEPAD_LEFT_THUMB,
                "btn_melee": vg.XUSB_BUTTON.XUSB_GAMEPAD_RIGHT_THUMB,
                "btn_tactical": vg.XUSB_BUTTON.XUSB_GAMEPAD_LEFT_SHOULDER,
                "btn_lethal": vg.XUSB_BUTTON.XUSB_GAMEPAD_RIGHT_SHOULDER,

                # PS5 controller face & shoulder buttons
                "btn_cross": vg.XUSB_BUTTON.XUSB_GAMEPAD_A,
                "btn_circle": vg.XUSB_BUTTON.XUSB_GAMEPAD_B,
                "btn_square": vg.XUSB_BUTTON.XUSB_GAMEPAD_X,
                "btn_triangle": vg.XUSB_BUTTON.XUSB_GAMEPAD_Y,
                "btn_l1": vg.XUSB_BUTTON.XUSB_GAMEPAD_LEFT_SHOULDER,
                "btn_r1": vg.XUSB_BUTTON.XUSB_GAMEPAD_RIGHT_SHOULDER,
                "btn_l3": vg.XUSB_BUTTON.XUSB_GAMEPAD_LEFT_THUMB,
                "btn_r3": vg.XUSB_BUTTON.XUSB_GAMEPAD_RIGHT_THUMB,
                "btn_options": vg.XUSB_BUTTON.XUSB_GAMEPAD_START,
                "btn_share": vg.XUSB_BUTTON.XUSB_GAMEPAD_BACK,
                "btn_touchpad": vg.XUSB_BUTTON.XUSB_GAMEPAD_BACK,

                # Standard Xbox XInput buttons
                "btn_a": vg.XUSB_BUTTON.XUSB_GAMEPAD_A,
                "btn_b": vg.XUSB_BUTTON.XUSB_GAMEPAD_B,
                "btn_x": vg.XUSB_BUTTON.XUSB_GAMEPAD_X,
                "btn_y": vg.XUSB_BUTTON.XUSB_GAMEPAD_Y,
                "btn_lb": vg.XUSB_BUTTON.XUSB_GAMEPAD_LEFT_SHOULDER,
                "btn_rb": vg.XUSB_BUTTON.XUSB_GAMEPAD_RIGHT_SHOULDER,
                "btn_start": vg.XUSB_BUTTON.XUSB_GAMEPAD_START,
                "btn_back": vg.XUSB_BUTTON.XUSB_GAMEPAD_BACK,

                # D-pad directions
                "dpad_up": vg.XUSB_BUTTON.XUSB_GAMEPAD_DPAD_UP,
                "dpad_down": vg.XUSB_BUTTON.XUSB_GAMEPAD_DPAD_DOWN,
                "dpad_left": vg.XUSB_BUTTON.XUSB_GAMEPAD_DPAD_LEFT,
                "dpad_right": vg.XUSB_BUTTON.XUSB_GAMEPAD_DPAD_RIGHT,
            }
            # Determine effective pressed state per physical XUSB button so aliases don't untoggle active buttons
            xusb_pressed = {}
            for action, btn in _BTN_MAP.items():
                if state.buttons.get(action, False):
                    xusb_pressed[btn] = True
                elif btn not in xusb_pressed:
                    xusb_pressed[btn] = False

            for btn, is_down in xusb_pressed.items():
                if is_down:
                    c.press_button(button=btn)
                else:
                    c.release_button(button=btn)

            c.update()
        except Exception as e:
            log.error(f"Gamepad update error: {e}")

    def reset(self):
        if self.is_real:
            try:
                self._controller.reset()
                self._controller.update()
            except Exception:
                pass


# ── F1 25 UDP telemetry parser ─────────────────────────────────────────────────
class F125TelemetryParser:
    """
    Parses F1 25 / 24 / 23 and legacy UDP packets per the official Codemasters/EA spec.
    F1 2023+ uses 29-byte header: <HBBBBBQfIIBB (with gameYear & overallFrameId).
    F1 2020-2022 uses 24-byte header: <HBBBBQfIBB.
    """

    # Modern 2023/2024/2025 header (29 bytes)
    PACKET_HEADER_FMT_2025 = "<HBBBBBQfIIBB"
    HEADER_SIZE_2025 = struct.calcsize(PACKET_HEADER_FMT_2025)

    # Legacy 2020-2022 header (24 bytes)
    PACKET_HEADER_FMT_2022 = "<HBBBBQfIBB"
    HEADER_SIZE_2022 = struct.calcsize(PACKET_HEADER_FMT_2022)

    # Alias for default/latest
    PACKET_HEADER_FMT = PACKET_HEADER_FMT_2025
    HEADER_SIZE = HEADER_SIZE_2025

    # Packet IDs
    PKT_MOTION = 0
    PKT_SESSION = 1
    PKT_LAP_DATA = 2
    PKT_EVENT = 3
    PKT_PARTICIPANTS = 4
    PKT_CAR_SETUPS = 5
    PKT_CAR_TELEMETRY = 6
    PKT_CAR_STATUS = 7
    PKT_FINAL_CLASSIFICATION = 8

    def parse(self, data: bytes) -> Optional[Dict[str, Any]]:
        if len(data) < self.HEADER_SIZE_2022:
            return None

        # Peek at packet_format (first 2 bytes, uint16)
        packet_format = struct.unpack_from("<H", data, 0)[0]

        try:
            if packet_format >= 2023:
                if len(data) < self.HEADER_SIZE_2025:
                    return None
                (pkt_fmt, game_year, game_major, game_minor, packet_version,
                 pkt_id, session_uid, session_time, frame_id,
                 overall_frame_id, player_car_idx, secondary_player_idx) = struct.unpack_from(
                    self.PACKET_HEADER_FMT_2025, data, 0)
                header_size = self.HEADER_SIZE_2025
            else:
                (pkt_fmt, game_major, game_minor, packet_version,
                 pkt_id, session_uid, session_time, frame_id,
                 player_car_idx, secondary_player_idx) = struct.unpack_from(
                    self.PACKET_HEADER_FMT_2022, data, 0)
                header_size = self.HEADER_SIZE_2022
        except struct.error:
            return None

        if pkt_id == self.PKT_CAR_TELEMETRY:
            return self._parse_car_telemetry(data, player_car_idx, header_size)
        if pkt_id == self.PKT_LAP_DATA:
            return self._parse_lap_data(data, player_car_idx, header_size, packet_format)
        if pkt_id == self.PKT_CAR_STATUS:
            return self._parse_car_status(data, player_car_idx, header_size)
        return None

    def _parse_car_telemetry(self, data: bytes, idx: int, header_size: int) -> Optional[Dict]:
        """F1 25 / 24 / 23 PacketCarTelemetryData"""
        # Ignore spectator/unset player car index (e.g. 255) per F1 UDP spec
        if idx < 0 or idx >= 22:
            return None

        # Each CarTelemetryData entry (60 bytes):
        # speed(u16), throttle(f), steer(f), brake(f), clutch(u8), gear(i8), engineRPM(u16),
        # drs(u8), revLightsPercent(u8), revLightsBitValue(u16), brakesTemp(4xu16),
        # tyresSurfaceTemp(4xu8), tyresInnerTemp(4xu8), engineTemp(u16), tyresPressure(4xf), surfaceType(4xu8)
        car_entry_fmt = "<HfffBbHBBH4H4B4BH4f4B"
        car_entry_size = struct.calcsize(car_entry_fmt)
        offset = header_size + idx * car_entry_size
        if offset + car_entry_size > len(data):
            return None
        try:
            vals = struct.unpack_from(car_entry_fmt, data, offset)
            speed_kph = vals[0]
            throttle = max(0.0, min(1.0, vals[1]))
            steer = max(-1.0, min(1.0, vals[2]))
            brake = max(0.0, min(1.0, vals[3]))
            clutch = max(0.0, min(1.0, float(vals[4]) / 100.0))
            gear = int(vals[5])   # F1 spec: -1=R, 0=N, 1..8=forward gears
            rpm = vals[6]
            drs = bool(vals[7])
            rev_lights_pct = int(vals[8])

            # Tyres surface temp (4B: RL, RR, FL, FR)
            tyre_rl = float(vals[14])
            tyre_rr = float(vals[15])
            tyre_fl = float(vals[16])
            tyre_fr = float(vals[17])
            engine_temp = float(vals[22])

            return {
                "type": "telemetry_partial",
                "speed": float(speed_kph),
                "throttle": throttle,
                "steering": steer,
                "brake": brake,
                "clutch": clutch,
                "gear": gear,  # Actual signed F1 gear: -1=R, 0=N, 1..8=forward gears
                "rpm": float(rpm),
                "drsAllowed": drs,
                "revLightsPercent": rev_lights_pct,
                "tyreTempRl": tyre_rl,
                "tyreTempRr": tyre_rr,
                "tyreTempFl": tyre_fl,
                "tyreTempFr": tyre_fr,
                "engineTemp": engine_temp,
            }
        except struct.error:
            return None

    def _parse_lap_data(self, data: bytes, idx: int, header_size: int, packet_format: int) -> Optional[Dict]:
        """F1 PacketLapData"""
        if idx < 0 or idx >= 22:
            return None
        # In F1 24/25 entry_size is 57 bytes, F1 23 is 50 bytes, F1 22 is 44 bytes.
        entry_size = 57 if packet_format >= 2024 else (50 if packet_format == 2023 else 44)
        offset = header_size + idx * entry_size
        if offset + 8 > len(data):
            return None
        try:
            # First two fields are always lastLapTimeInMS (u32), currentLapTimeInMS (u32)
            last_lap_ms, cur_lap_ms = struct.unpack_from("<II", data, offset)

            # Extract position and currentLapNum if within bounds
            pos = None
            lap_num = None
            if packet_format >= 2024 and offset + 57 <= len(data):
                # Car position is at offset + 32, current lap is at offset + 33 in F1 24/25
                pos = int(data[offset + 32])
                lap_num = int(data[offset + 33])
            elif packet_format == 2023 and offset + 50 <= len(data):
                pos = int(data[offset + 28])
                lap_num = int(data[offset + 29])
            elif offset + 44 <= len(data):
                pos = int(data[offset + 28])
                lap_num = int(data[offset + 29])

            res = {
                "type": "telemetry_partial",
                "lastLapTimeMs": last_lap_ms,
                "currentLapTimeMs": cur_lap_ms,
            }
            if pos is not None and 1 <= pos <= 24:
                res["position"] = pos
            if lap_num is not None and lap_num > 0:
                res["currentLap"] = lap_num
            return res
        except struct.error:
            return None

    def _parse_car_status(self, data: bytes, idx: int, header_size: int) -> Optional[Dict]:
        """F1 PacketCarStatusData — extract ERS and Fuel"""
        # CarStatusData: entry size ~47-55 bytes depending on year.
        # ersStoreEnergy is float (~4 bytes)
        return {"type": "telemetry_partial"}


# ── Client session ─────────────────────────────────────────────────────────────
@dataclass
class ClientSession:
    ws: ServerConnection
    session_id: str = field(default_factory=lambda: str(uuid.uuid4())[:8])
    paired: bool = False
    device_name: str = "Unknown"
    last_heartbeat: float = field(default_factory=time.monotonic)
    last_control_msg: float = field(default_factory=time.monotonic)


# ── Sequenced message helpers ──────────────────────────────────────────────────
class MessageBuilder:
    def __init__(self):
        self._seq = 0

    def _next(self) -> int:
        self._seq += 1
        return self._seq

    def pairing_ack(self, accepted: bool, token: Optional[str] = None,
                    reason: Optional[str] = None) -> str:
        return json.dumps({
            "type": "pairingAck",
            "seq": self._next(),
            "protocolVersion": PROTOCOL_VERSION,
            "accepted": accepted,
            "token": token,
            "reason": reason,
        })

    def heartbeat_ack(self) -> str:
        return json.dumps({
            "type": "heartbeatAck",
            "seq": self._next(),
            "protocolVersion": PROTOCOL_VERSION,
        })

    def connection_status(self, vc_active: bool, telemetry_active: bool) -> str:
        return json.dumps({
            "type": "connectionStatus",
            "seq": self._next(),
            "protocolVersion": PROTOCOL_VERSION,
            "virtualControllerActive": vc_active,
            "telemetryActive": telemetry_active,
            "hubVersion": HUB_VERSION,
        })

    def telemetry(self, data: Dict[str, Any]) -> str:
        return json.dumps({
            "type": "telemetry",
            "seq": self._next(),
            "protocolVersion": PROTOCOL_VERSION,
            "data": data,
        })

    def error(self, code: str, message: str) -> str:
        return json.dumps({
            "type": "error",
            "seq": self._next(),
            "protocolVersion": PROTOCOL_VERSION,
            "code": code,
            "message": message,
        })


# ── Hub ────────────────────────────────────────────────────────────────────────
class ApexDriveHub:
    def __init__(self, ws_port: int = DEFAULT_WS_PORT, udp_port: int = DEFAULT_UDP_PORT,
                 pairing_token: Optional[str] = None):
        self.ws_port = ws_port
        self.udp_port = udp_port
        self.pairing_token = pairing_token  # None = open (trust-network)
        self._clients: Dict[str, ClientSession] = {}
        self._state = ControllerState()
        self._gamepad = VirtualGamepad()
        self._telemetry_parser = F125TelemetryParser()
        self._msg = MessageBuilder()
        self._combined_telemetry: Dict[str, Any] = {}
        self._telemetry_active = False
        self._running = False
        self._loop = None
        self._demo_task = None
        self._on_state_listeners = []
        self._on_telemetry_listeners = []

        log.info("=" * 60)
        log.info("  ApexDrive Universal Controller Hub v%s", HUB_VERSION)
        log.info("  Virtual controller: %s", self._gamepad.status_text)
        log.info("  WS port: %d | UDP telemetry port: %d", ws_port, udp_port)
        if not self._gamepad.is_real:
            log.warning(
                "  ⚠ SIMULATED controller — PC games will NOT receive input!\n"
                "  Install ViGEmBus from https://github.com/ViGEm/ViGEmBus/releases\n"
                "  Then: pip install vgamepad"
            )
        log.info("=" * 60)

    def add_state_listener(self, callback):
        self._on_state_listeners.append(callback)

    def add_telemetry_listener(self, callback):
        self._on_telemetry_listeners.append(callback)

    def _notify_state(self):
        for cb in self._on_state_listeners:
            try:
                cb(self._state)
            except Exception:
                pass

    def _notify_telemetry(self, data: dict):
        for cb in self._on_telemetry_listeners:
            try:
                cb(data)
            except Exception:
                pass

    def simulate_telemetry_tick(self, step: float) -> Dict[str, Any]:
        """Generates realistic test telemetry for instant verification without running the game."""
        import math
        cycle = (step % 20.0) / 20.0
        if cycle < 0.7:
            frac = cycle / 0.7
            speed = frac * 325.0
            gear_idx = min(8, int(frac * 8) + 1)
            rpm = 4000.0 + (frac * 8 - (gear_idx - 1)) * 8500.0
            throttle = 1.0
            brake = 0.0
            drs = (gear_idx >= 7 and frac > 0.8)
        else:
            frac = (cycle - 0.7) / 0.3
            speed = (1.0 - frac) * 325.0
            gear_idx = max(1, 8 - int(frac * 7))
            rpm = 4500.0 + (1.0 - frac) * 5500.0
            throttle = 0.0
            brake = 0.95
            drs = False

        telem = {
            "speed": round(speed, 1),
            "throttle": throttle,
            "brake": brake,
            "steering": round(math.sin(step * 0.8) * 0.25, 2),
            "gear": gear_idx,  # 1..8 forward gears (0=N, -1=R)
            "rpm": round(rpm),
            "drsAllowed": drs,
            "revLightsPercent": min(100, int((rpm / 13500.0) * 100)),
            "position": 3,
            "currentLap": 5,
            "tyreTempFl": round(92.0 + math.sin(step * 0.1) * 4),
            "tyreTempFr": round(94.0 + math.sin(step * 0.1 + 1) * 4),
            "tyreTempRl": round(88.0 + math.cos(step * 0.1) * 3),
            "tyreTempRr": round(90.0 + math.cos(step * 0.1 + 1) * 3),
            "ersDeployLevel": 0.85 if drs else 0.40,
        }
        self._combined_telemetry.update(telem)
        return telem

    def broadcast_simulated_telemetry(self, step: float):
        """Ticks simulation and dispatches WebSocket broadcast to connected phones."""
        telem = self.simulate_telemetry_tick(step)
        if self._loop and self._loop.is_running():
            asyncio.run_coroutine_threadsafe(self._broadcast_telemetry(), self._loop)
        return telem

    def emergency_stop(self):
        """Emergency stop: immediately reset all axes and buttons to neutral."""
        self._state.reset()
        self._gamepad.reset()
        self._notify_state()
        log.warning("EMERGENCY STOP TRIGGERED: all inputs reset to neutral")

    # ── WebSocket server ───────────────────────────────────────────────────────
    async def _handle_client(self, ws: ServerConnection):
        addr = ws.remote_address
        session = ClientSession(ws=ws)
        self._clients[session.session_id] = session
        log.info("[%s] Connected from %s", session.session_id, addr)

        try:
            # Send connection status immediately
            await ws.send(self._msg.connection_status(
                self._gamepad.is_real, self._telemetry_active))

            async for raw_msg in ws:
                await self._dispatch(session, raw_msg)

        except websockets.exceptions.ConnectionClosedOK:
            log.info("[%s] Disconnected cleanly", session.session_id)
        except websockets.exceptions.ConnectionClosedError as e:
            log.warning("[%s] Connection lost: %s", session.session_id, e)
        except Exception as e:
            log.error("[%s] Error: %s", session.session_id, e)
        finally:
            del self._clients[session.session_id]
            # Release all held controls for this session
            self._state.reset()
            self._gamepad.reset()
            log.info("[%s] Session cleaned up", session.session_id)

    async def _dispatch(self, session: ClientSession, raw: str):
        try:
            msg = json.loads(raw)
        except json.JSONDecodeError:
            await session.ws.send(self._msg.error("PARSE_ERROR", "Invalid JSON"))
            return

        msg_type = msg.get("type", "")
        session.last_heartbeat = time.monotonic()

        if msg_type == "pairing":
            await self._handle_pairing(session, msg)
        elif msg_type == "heartbeat":
            await session.ws.send(self._msg.heartbeat_ack())
        elif not session.paired:
            await session.ws.send(self._msg.error("NOT_PAIRED", "Send pairing first"))
        elif msg_type == "controlState":
            self._handle_control_state(session, msg)
        elif msg_type == "buttonEvent":
            self._handle_button_event(session, msg)
        elif msg_type == "toggleDemoTelemetry":
            await self._handle_toggle_demo(session, msg)
        else:
            log.debug("[%s] Unknown message type: %s", session.session_id, msg_type)

    async def _handle_pairing(self, session: ClientSession, msg: dict):
        device = msg.get("deviceName", "Unknown")
        token = msg.get("token")

        if self.pairing_token and token != self.pairing_token:
            log.warning("[%s] Pairing rejected for '%s' — wrong token", session.session_id, device)
            await session.ws.send(self._msg.pairing_ack(False, reason="Invalid token"))
            return

        session.paired = True
        session.device_name = device
        new_token = self.pairing_token or str(uuid.uuid4())[:16]
        log.info("[%s] Paired: '%s'", session.session_id, device)
        await session.ws.send(self._msg.pairing_ack(True, token=new_token))

    def _handle_control_state(self, session: ClientSession, msg: dict):
        # Validate and clamp
        steering = float(msg.get("steering", 0.0))
        left_stick_y = float(msg.get("leftStickY", 0.0))
        right_stick_x = float(msg.get("rightStickX", 0.0))
        right_stick_y = float(msg.get("rightStickY", 0.0))
        throttle = float(msg.get("throttle", 0.0))
        brake = float(msg.get("brake", 0.0))
        clutch = float(msg.get("clutch", 0.0))
        buttons = msg.get("buttons", {})

        # Validate axis ranges
        if not (-1.5 <= steering <= 1.5):
            log.warning("[%s] Steering out of range: %f", session.session_id, steering)
            steering = max(-1.0, min(1.0, steering))
        if not (-0.1 <= throttle <= 1.1):
            log.warning("[%s] Throttle out of range: %f", session.session_id, throttle)

        self._state.steering = max(-1.0, min(1.0, steering))
        self._state.left_stick_y = max(-1.0, min(1.0, left_stick_y))
        self._state.right_stick_x = max(-1.0, min(1.0, right_stick_x))
        self._state.right_stick_y = max(-1.0, min(1.0, right_stick_y))
        self._state.throttle = max(0.0, min(1.0, throttle))
        self._state.brake = max(0.0, min(1.0, brake))
        self._state.clutch = max(0.0, min(1.0, clutch))
        if isinstance(buttons, dict):
            self._state.buttons = {
                k: bool(v) for k, v in buttons.items()
                if isinstance(k, str) and isinstance(v, bool)
            }
        self._state.last_update = time.monotonic()
        self._gamepad.apply(self._state)
        self._notify_state()

    def _handle_button_event(self, session: ClientSession, msg: dict):
        action = str(msg.get("action", ""))
        pressed = bool(msg.get("pressed", False))
        if action:
            self._state.buttons[action] = pressed
            self._state.last_update = time.monotonic()
            self._gamepad.apply(self._state)
            self._notify_state()

    async def _handle_toggle_demo(self, session: ClientSession, msg: dict):
        enable = msg.get("enable")
        if enable is None:
            enable = (self._demo_task is None or self._demo_task.done())

        if enable and (self._demo_task is None or self._demo_task.done()):
            self._demo_task = asyncio.create_task(self._run_demo_loop())
            log.info("[%s] Started demo telemetry broadcast", session.session_id)
        elif not enable and self._demo_task and not self._demo_task.done():
            self._demo_task.cancel()
            self._demo_task = None
            log.info("[%s] Stopped demo telemetry broadcast", session.session_id)

    async def _run_demo_loop(self):
        step = 0.0
        try:
            while self._running:
                step += 0.05
                self.simulate_telemetry_tick(step)
                await self._broadcast_telemetry()
                await asyncio.sleep(0.033)
        except asyncio.CancelledError:
            pass

    # ── Stale connection monitor ────────────────────────────────────────────────
    async def _monitor_stale(self):
        try:
            while self._running:
                await asyncio.sleep(1.0)
                now = time.monotonic()
                for sid, session in list(self._clients.items()):
                    if session.paired:
                        age = now - self._state.last_update
                        if age > STALE_CONTROL_TIMEOUT_S:
                            self._state.reset()
                            self._gamepad.reset()
                            self._notify_state()
                    if now - session.last_heartbeat > HEARTBEAT_TIMEOUT_S:
                        log.warning("[%s] Heartbeat timeout — closing", sid)
                        await session.ws.close()
        except asyncio.CancelledError:
            pass

    # ── UDP telemetry receiver ──────────────────────────────────────────────────
    async def _receive_telemetry(self):
        loop = asyncio.get_event_loop()
        sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        try:
            try:
                sock.bind(("0.0.0.0", self.udp_port))
                sock.setblocking(False)
                log.info("Telemetry listener on UDP port %d", self.udp_port)
                self._telemetry_active = True
            except OSError as e:
                log.error("Cannot bind UDP port %d: %s", self.udp_port, e)
                return

            while self._running:
                try:
                    data = await loop.run_in_executor(None, lambda: self._safe_recv(sock))
                    if data:
                        partial = self._telemetry_parser.parse(data)
                        if partial:
                            partial.pop("type", None)
                            self._combined_telemetry.update(partial)
                            await self._broadcast_telemetry()
                except asyncio.CancelledError:
                    break
                except Exception as e:
                    log.debug("Telemetry recv error: %s", e)
                    await asyncio.sleep(0.01)
        finally:
            self._telemetry_active = False
            sock.close()

    def _safe_recv(self, sock: socket.socket) -> Optional[bytes]:
        try:
            return sock.recv(4096)
        except BlockingIOError:
            time.sleep(0.001)
            return None

    async def _broadcast_telemetry(self):
        if not self._combined_telemetry:
            return
        self._notify_telemetry(dict(self._combined_telemetry))
        msg_str = self._msg.telemetry(dict(self._combined_telemetry))
        dead = []
        for sid, session in self._clients.items():
            if session.paired:
                try:
                    await session.ws.send(msg_str)
                except Exception:
                    dead.append(sid)
        for sid in dead:
            self._clients.pop(sid, None)

    # ── Run ────────────────────────────────────────────────────────────────────
    async def run(self):
        self._running = True
        self._loop = asyncio.get_running_loop()
        try:
            async with websockets.serve(
                self._handle_client,
                "0.0.0.0",
                self.ws_port,
                max_size=512 * 1024,
            ) as server:
                log.info("WebSocket server listening on ws://0.0.0.0:%d/apex", self.ws_port)
                await asyncio.gather(
                    server.wait_closed(),
                    self._monitor_stale(),
                    self._receive_telemetry(),
                )
        except asyncio.CancelledError:
            pass
        finally:
            self._running = False
            if self._demo_task and not self._demo_task.done():
                self._demo_task.cancel()


# ── Entry point ────────────────────────────────────────────────────────────────
if __name__ == "__main__":
    import argparse

    parser = argparse.ArgumentParser(description="ApexDrive F1 Controller Hub")
    parser.add_argument("--port", type=int, default=DEFAULT_WS_PORT)
    parser.add_argument("--udp-port", type=int, default=DEFAULT_UDP_PORT)
    parser.add_argument("--token", type=str, default=None,
                        help="Pairing token. Leave blank for open (trusted network).")
    args = parser.parse_args()

    hub = ApexDriveHub(
        ws_port=args.port,
        udp_port=args.udp_port,
        pairing_token=args.token,
    )
    try:
        asyncio.run(hub.run())
    except KeyboardInterrupt:
        log.info("Hub stopped by user")
