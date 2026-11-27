"""ApexDrive — Universal Windows Controller Hub entry point."""

import asyncio
import logging
import os
import sys
import threading
import time

# Add parent to path
sys.path.insert(0, os.path.dirname(__file__))

if sys.platform == "win32":
    try:
        if sys.stdout and hasattr(sys.stdout, "reconfigure"):
            sys.stdout.reconfigure(encoding="utf-8", errors="replace")
        if sys.stderr and hasattr(sys.stderr, "reconfigure"):
            sys.stderr.reconfigure(encoding="utf-8", errors="replace")
    except Exception:
        pass

from server import ApexDriveHub, DEFAULT_WS_PORT, DEFAULT_UDP_PORT
from gui import run_gui
from ui_helpers import ensure_log_buffer

log = logging.getLogger("hub.main")


async def console_monitor(hub: ApexDriveHub):
    """Print live state every second in console mode."""
    while True:
        await asyncio.sleep(1.0)
        clients = len(hub._clients)
        paired = sum(1 for s in hub._clients.values() if s.paired)
        st = hub._state
        print(
            f"\r[HUB] clients={clients} paired={paired} | "
            f"steer={st.steering:+.2f} thr={st.throttle:.2f} brk={st.brake:.2f} | "
            f"btns={len([b for b,v in st.buttons.items() if v])} pressed | "
            f"vc={'REAL' if hub._gamepad.is_real else 'SIM'} | "
            f"tele={'ON' if hub._telemetry_active else 'OFF'}   ",
            end="",
            flush=True,
        )


def start_server_in_thread(hub: ApexDriveHub) -> threading.Thread:
    """Run asyncio loop for hub inside a daemon background thread."""
    def _run():
        loop = asyncio.new_event_loop()
        asyncio.set_event_loop(loop)
        try:
            loop.run_until_complete(hub.run())
        finally:
            loop.close()

    t = threading.Thread(target=_run, daemon=True, name="ApexDriveHubThread")
    t.start()
    return t


def main():
    import argparse
    ensure_log_buffer()
    parser = argparse.ArgumentParser(description="ApexDrive Universal Windows Controller Hub")
    parser.add_argument("--port", type=int, default=DEFAULT_WS_PORT, help="WebSocket port (default 9731)")
    parser.add_argument("--udp-port", type=int, default=DEFAULT_UDP_PORT, help="UDP telemetry port (default 20777)")
    parser.add_argument("--token", type=str, default=None, help="Optional pairing token")
    parser.add_argument("--cli", action="store_true", help="Run in terminal CLI mode without desktop GUI")
    parser.add_argument("--no-monitor", action="store_true", help="Disable console status line in CLI mode")
    args = parser.parse_args()

    hub = ApexDriveHub(ws_port=args.port, udp_port=args.udp_port, pairing_token=args.token)

    if args.cli:
        async def _run_cli():
            tasks = [hub.run()]
            if not args.no_monitor:
                tasks.append(console_monitor(hub))
            await asyncio.gather(*tasks)

        try:
            asyncio.run(_run_cli())
        except KeyboardInterrupt:
            print("\nHub stopped.")
    else:
        # Start server in background thread and launch desktop GUI on main thread
        start_server_in_thread(hub)
        time.sleep(0.1)  # Brief pause to allow socket bindings
        try:
            run_gui(hub, args.port, args.udp_port, args.token)
        except KeyboardInterrupt:
            print("\nHub stopped.")
        except Exception as e:
            log.warning(f"Desktop GUI unavailable: {e}")
            log.info("Switching to terminal console monitor mode...")
            try:
                asyncio.run(console_monitor(hub))
            except KeyboardInterrupt:
                print("\nHub stopped.")


if __name__ == "__main__":
    main()
