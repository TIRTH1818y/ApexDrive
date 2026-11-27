"""Unified GUI launcher selecting PySide6 (Qt6) when available or Tkinter fallback."""

import logging
from typing import Optional

from gui_qt import try_create_pyside_gui
from ui_helpers import ensure_log_buffer, set_windows_app_user_model_id

log = logging.getLogger("hub.gui")


def run_gui(hub, ws_port: int, udp_port: int, token: Optional[str] = None):
    """Launch PySide6 GUI if installed, falling back seamlessly to Tkinter GUI."""
    ensure_log_buffer()
    set_windows_app_user_model_id()
    qt_cls = try_create_pyside_gui(hub, ws_port, udp_port, token)
    if qt_cls is not None:
        from PySide6.QtWidgets import QApplication
        app = QApplication.instance() or QApplication([])
        win = qt_cls()
        if not win.windowIcon().isNull():
            app.setWindowIcon(win.windowIcon())
        win.show()
        app.exec()
    else:
        from gui_tk import TkSimpleHubGui
        log.info("Launching native Tkinter Windows Hub GUI...")
        tk_gui = TkSimpleHubGui(hub, ws_port, udp_port, token)
        tk_gui.run()
