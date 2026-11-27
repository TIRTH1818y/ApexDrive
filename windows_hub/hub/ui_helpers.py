"""Shared helpers, theme tokens, QR builders, and logging for ApexDrive Windows Hub GUI."""

from collections import deque
import json
import logging
import os
import socket
import sys
import threading
import time
from typing import Any, Dict, List, Optional, Tuple

import qrcode

# Unified ApexDrive Dark Theme Palette (matches mobile AppTheme)
THEME_BG = "#0B0E14"
THEME_SURFACE = "#121621"
THEME_CARD = "#181D2B"
THEME_ELEVATED = "#202738"
THEME_ACCENT = "#4F8BFF"
THEME_ACCENT_DARK = "#2553B8"
THEME_ACCENT_GLOW = "#7BA8FF"
THEME_TEXT_MAIN = "#F4F6FA"
THEME_TEXT_SUB = "#9EA8BD"
THEME_TEXT_MUTED = "#647087"
THEME_BORDER = "#262D40"
THEME_BORDER_ACCENT = "#2E4370"
THEME_SUCCESS = "#10B981"
THEME_WARNING = "#F59E0B"
THEME_ERROR = "#EF4444"
THEME_CYAN = "#22D3EE"

# Compact monitor items covering Xbox, PlayStation, D-Pad, and Racing aliases
MONITOR_BUTTONS: List[Tuple[str, str]] = [
    ("btn_a", "A"),
    ("btn_b", "B"),
    ("btn_x", "X"),
    ("btn_y", "Y"),
    ("btn_l1", "LB / L1"),
    ("btn_r1", "RB / R1"),
    ("btn_l2", "LT / L2"),
    ("btn_r2", "RT / R2"),
    ("btn_l3", "L3"),
    ("btn_r3", "R3"),
    ("btn_start", "START"),
    ("btn_back", "BACK"),
    ("dpad_up", "D-UP"),
    ("dpad_down", "D-DOWN"),
    ("dpad_left", "D-LEFT"),
    ("dpad_right", "D-RIGHT"),
    ("btn_gear_up", "GEAR +"),
    ("btn_gear_down", "GEAR -"),
    ("btn_drs", "DRS"),
    ("btn_ers", "ERS"),
]

# Aliases that share one indicator tile in the Live Monitor grid
BUTTON_ALIASES: Dict[str, Tuple[str, ...]] = {
    "btn_a": ("btn_a", "btn_cross", "btn_jump", "btn_flashback", "btn_nitro"),
    "btn_b": ("btn_b", "btn_circle", "btn_crouch", "btn_handbrake"),
    "btn_x": ("btn_x", "btn_square", "btn_reload"),
    "btn_y": ("btn_y", "btn_triangle", "btn_swap"),
    "btn_l1": ("btn_l1", "btn_lb", "btn_tactical"),
    "btn_r1": ("btn_r1", "btn_rb", "btn_lethal"),
    "btn_l2": ("btn_l2", "btn_lt", "btn_brake", "btn_aim", "axis_brake"),
    "btn_r2": ("btn_r2", "btn_rt", "btn_throttle", "btn_shoot", "axis_throttle"),
    "btn_l3": ("btn_l3", "btn_sprint", "btn_look_left"),
    "btn_r3": ("btn_r3", "btn_melee", "btn_look_right"),
    "btn_start": ("btn_start", "btn_options", "btn_pause"),
    "btn_back": ("btn_back", "btn_share", "btn_touchpad", "btn_radio"),
}


class HubLogBuffer(logging.Handler):
    """Thread-safe bounded ring buffer capturing hub logs for desktop GUI views."""

    def __init__(self, maxlen: int = 300):
        super().__init__()
        self._lock = threading.Lock()
        self._lines: deque[str] = deque(maxlen=maxlen)
        self.setFormatter(
            logging.Formatter("[%(asctime)s] %(levelname)-7s %(message)s", "%H:%M:%S")
        )

    def emit(self, record: logging.LogRecord) -> None:
        try:
            msg = self.format(record)
            with self._lock:
                self._lines.append(msg)
        except Exception:
            pass

    def get_text(self) -> str:
        with self._lock:
            return "\n".join(self._lines)

    def clear(self) -> None:
        with self._lock:
            self._lines.clear()


_GLOBAL_LOG_BUFFER: Optional[HubLogBuffer] = None


def ensure_log_buffer() -> HubLogBuffer:
    """Attach the shared log buffer to the root logger once."""
    global _GLOBAL_LOG_BUFFER
    if _GLOBAL_LOG_BUFFER is None:
        buf = HubLogBuffer()
        logging.getLogger().addHandler(buf)
        _GLOBAL_LOG_BUFFER = buf
    return _GLOBAL_LOG_BUFFER


def detect_network_interfaces() -> List[Tuple[str, str]]:
    """Detect local network interfaces (Wi-Fi, Mobile Hotspot, Ethernet)."""
    interfaces: List[Tuple[str, str]] = []
    try:
        sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        sock.connect(("8.8.8.8", 80))
        primary = sock.getsockname()[0]
        sock.close()
        if primary and not primary.startswith("127."):
            interfaces.append(("Wi-Fi / LAN", primary))
    except Exception:
        pass

    try:
        host = socket.gethostname()
        seen = {ip for _, ip in interfaces}
        for ip in socket.gethostbyname_ex(host)[2]:
            if ip not in seen and not ip.startswith("127."):
                label = "Mobile Hotspot" if ip.startswith("192.168.137.") else "Local Network"
                interfaces.append((label, ip))
                seen.add(ip)
    except Exception:
        pass

    if not interfaces:
        interfaces.append(("Localhost", "127.0.0.1"))
    return interfaces


def build_ws_url(ip: str, ws_port: int) -> str:
    """Return WebSocket URL displayed to users and embedded in QR payloads."""
    return f"ws://{ip}:{ws_port}/apex"


def build_qr_payload(ip: str, ws_port: int, token: Optional[str]) -> str:
    """Build JSON connection payload scanned by the ApexDrive Android app."""
    return json.dumps(
        {
            "app": "apexdrive",
            "ip": ip,
            "port": ws_port,
            "token": token or "",
            "url": build_ws_url(ip, ws_port),
        }
    )


def build_qr_matrix(payload: str) -> List[List[bool]]:
    """Generate a boolean QR code matrix using the pure-Python qrcode module."""
    qr = qrcode.QRCode(box_size=1, border=2)
    qr.add_data(payload)
    qr.make(fit=True)
    return qr.get_matrix()


def find_vigembus_installer() -> Optional[str]:
    """Locate the bundled ViGEmBus installer MSI on Windows if present."""
    here = os.path.dirname(os.path.abspath(__file__))
    candidates = [
        os.path.join(here, "vgamepad", "win", "vigem", "install", "x64", "ViGEmBusSetup_x64.msi"),
        os.path.abspath(os.path.join(here, "..", "..", "ViGEmBusSetup_x64.msi")),
        os.path.abspath(os.path.join(here, "..", "ViGEmBusSetup_x64.msi")),
    ]
    if getattr(sys, "frozen", False):
        exe_dir = os.path.dirname(os.path.abspath(sys.executable))
        candidates.insert(0, os.path.join(exe_dir, "ViGEmBusSetup_x64.msi"))
    for path in candidates:
        if os.path.isfile(path):
            return path
    return None


def launch_vigembus_installer() -> Tuple[bool, str]:
    """Launch ViGEmBus MSI installer on Windows and report user-facing status."""
    installer = find_vigembus_installer()
    if not installer:
        return False, "ViGEmBusSetup_x64.msi not found next to Hub"
    try:
        if hasattr(os, "startfile"):
            os.startfile(installer)  # type: ignore[attr-defined]
        else:
            import subprocess
            subprocess.Popen(["msiexec", "/i", installer])
        return True, f"Started installer: {os.path.basename(installer)}"
    except Exception as exc:
        return False, f"Could not start installer: {exc}"


def is_button_active(buttons: Dict[str, bool], key: str) -> bool:
    """Return True if button key or any mapped alias is pressed."""
    aliases = BUTTON_ALIASES.get(key, (key,))
    return any(bool(buttons.get(name, False)) for name in aliases)


def format_connected_summary(clients: Dict[str, Any]) -> Tuple[bool, str, str]:
    """Return (is_connected, header_badge_text, detail_text) for active client sessions."""
    paired = [c for c in clients.values() if c.paired]
    if not clients:
        return (
            False,
            "Waiting for Phone",
            "No phone connected yet. Scan the QR code from the ApexDrive mobile app.",
        )

    lines: List[str] = []
    now = time.monotonic()
    for sid, c in clients.items():
        age = max(0.0, now - c.last_heartbeat)
        status = "Paired" if c.paired else "Handshaking"
        lines.append(f"{c.device_name} [{sid}] — {status} (heartbeat {age:.1f}s ago)")

    if paired:
        first_name = paired[0].device_name
        suffix = f" (+{len(paired) - 1})" if len(paired) > 1 else ""
        return True, f"Connected: {first_name}{suffix}", "\n".join(lines)

    return False, f"Connecting ({len(clients)})", "\n".join(lines)


def format_telemetry_summary(telemetry: Dict[str, Any]) -> str:
    """Format compact single-line telemetry summary for Live Monitor."""
    if not telemetry:
        return "Telemetry (UDP): Idle — Speed -- km/h  |  Gear N  |  RPM --"
    speed = int(telemetry.get("speed", 0) or 0)
    gear_raw = telemetry.get("gear", 0)
    if isinstance(gear_raw, (int, float)) and gear_raw < 0:
        gear = "R"
    elif gear_raw == 0:
        gear = "N"
    else:
        gear = str(gear_raw)
    rpm = int(telemetry.get("rpm", 0) or 0)
    drs = "ON" if telemetry.get("drsAllowed") else "OFF"
    return f"Telemetry (UDP): Live — Speed {speed} km/h  |  Gear {gear}  |  RPM {rpm}  |  DRS {drs}"


def probe_local_route(ip: str, timeout: float = 0.8) -> Tuple[bool, str]:
    """Probe whether `ip` responds cleanly on the local LAN/Hotspot route."""
    try:
        s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        s.settimeout(timeout)
        err = s.connect_ex((ip, 80))
        s.close()
        if err in (0, 10061, 111):
            return True, f"Reachable on local network ({ip})"
        return False, f"Route probe finished ({ip})"
    except Exception as exc:
        return False, f"Could not reach {ip}: {exc}"


def find_hub_asset(filename: str) -> Optional[str]:
    """Locate a Windows Hub visual asset in frozen PyInstaller or source tree."""
    here = os.path.dirname(os.path.abspath(__file__))
    candidates = [os.path.join(here, "assets", filename)]
    meipass = getattr(sys, "_MEIPASS", None)
    if meipass:
        candidates.insert(0, os.path.join(meipass, "assets", filename))
    if getattr(sys, "frozen", False):
        exe_dir = os.path.dirname(os.path.abspath(sys.executable))
        candidates.append(os.path.join(exe_dir, "assets", filename))
    for path in candidates:
        if os.path.isfile(path):
            return path
    return None


def set_windows_app_user_model_id() -> None:
    """Assign an explicit Windows AppUserModelID so the taskbar displays the app icon cleanly."""
    if sys.platform != "win32":
        return
    try:
        import ctypes
        ctypes.windll.shell32.SetCurrentProcessExplicitAppUserModelID(
            "ApexDrive.UniversalController.Hub"
        )
    except Exception:
        pass



