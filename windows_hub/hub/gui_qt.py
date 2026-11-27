"""PySide6 (Qt6) desktop interface for ApexDrive Universal PC Controller Hub."""

import threading
import time
from typing import Dict, Optional, Tuple

from ui_helpers import (
    MONITOR_BUTTONS,
    THEME_ACCENT,
    THEME_ACCENT_DARK,
    THEME_BG,
    THEME_BORDER,
    THEME_BORDER_ACCENT,
    THEME_CARD,
    THEME_CYAN,
    THEME_ELEVATED,
    THEME_ERROR,
    THEME_SUCCESS,
    THEME_SURFACE,
    THEME_TEXT_MAIN,
    THEME_TEXT_MUTED,
    THEME_TEXT_SUB,
    THEME_WARNING,
    build_qr_matrix,
    build_qr_payload,
    build_ws_url,
    detect_network_interfaces,
    ensure_log_buffer,
    find_hub_asset,
    format_connected_summary,
    format_telemetry_summary,
    is_button_active,
    launch_vigembus_installer,
    probe_local_route,
)


def try_create_pyside_gui(hub, ws_port: int, udp_port: int, token: Optional[str] = None):
    """Return a PySide6 main window class bound to `hub`, or None if PySide6 is absent."""
    try:
        from PySide6.QtCore import Qt, QTimer, Signal
        from PySide6.QtGui import QBrush, QColor, QFont, QIcon, QImage, QPainter, QPen, QPixmap
        from PySide6.QtWidgets import (
            QApplication,
            QComboBox,
            QDialog,
            QFrame,
            QGridLayout,
            QHBoxLayout,
            QLabel,
            QLineEdit,
            QMainWindow,
            QPlainTextEdit,
            QProgressBar,
            QPushButton,
            QSizePolicy,
            QTabWidget,
            QVBoxLayout,
            QWidget,
        )
    except ImportError:
        return None

    def make_qr_pixmap(payload: str, target_px: int = 200) -> QPixmap:
        """Render crisp black-on-white QR code QPixmap without Pillow."""
        matrix = build_qr_matrix(payload)
        n = len(matrix)
        cell = max(2, target_px // max(1, n))
        size = cell * n
        img = QImage(size, size, QImage.Format_RGB32)
        img.fill(QColor("#FFFFFF"))
        painter = QPainter(img)
        painter.setPen(Qt.NoPen)
        painter.setBrush(QBrush(QColor("#0B0E14")))
        for r, row in enumerate(matrix):
            for c, dark in enumerate(row):
                if dark:
                    painter.drawRect(c * cell, r * cell, cell, cell)
        painter.end()
        return QPixmap.fromImage(img).scaled(
            target_px, target_px, Qt.KeepAspectRatio, Qt.FastTransformation
        )

    class StickPadWidget(QWidget):
        """Circular analogue stick visualizer showing X/Y crosshair and live puck."""

        def __init__(self, title: str, accent_hex: str, parent=None):
            super().__init__(parent)
            self._title = title
            self._accent = QColor(accent_hex)
            self._x = 0.0
            self._y = 0.0
            self.setMinimumSize(172, 176)
            self.setSizePolicy(QSizePolicy.Expanding, QSizePolicy.Expanding)

        def set_axes(self, x: float, y: float):
            nx = max(-1.0, min(1.0, float(x)))
            ny = max(-1.0, min(1.0, float(y)))
            if abs(nx - self._x) > 0.005 or abs(ny - self._y) > 0.005:
                self._x = nx
                self._y = ny
                self.update()

        def paintEvent(self, event):
            painter = QPainter(self)
            painter.setRenderHint(QPainter.Antialiasing, True)

            w = self.width()
            h = self.height()
            pad_size = max(72, min(w - 16, h - 42))
            cx = w / 2.0
            cy = 24.0 + pad_size / 2.0
            radius = pad_size / 2.0 - 4.0

            painter.setPen(QColor(THEME_TEXT_SUB))
            painter.setFont(QFont("Segoe UI", 9, QFont.Bold))
            painter.drawText(4, 0, w - 8, 22, Qt.AlignCenter, self._title)

            painter.setPen(QPen(QColor(THEME_BORDER), 1.5))
            painter.setBrush(QColor(THEME_SURFACE))
            painter.drawEllipse(int(cx - radius), int(cy - radius), int(radius * 2), int(radius * 2))

            painter.setPen(QPen(QColor(THEME_BORDER), 1, Qt.DashLine))
            painter.drawLine(int(cx - radius + 6), int(cy), int(cx + radius - 6), int(cy))
            painter.drawLine(int(cx), int(cy - radius + 6), int(cx), int(cy + radius - 6))

            travel = max(4.0, radius - 11.0)
            px = cx + self._x * travel
            py = cy - self._y * travel

            painter.setPen(QPen(self._accent, 2))
            painter.drawLine(int(cx), int(cy), int(px), int(py))

            glow = QColor(self._accent)
            glow.setAlpha(65)
            painter.setPen(Qt.NoPen)
            painter.setBrush(glow)
            painter.drawEllipse(int(px - 12), int(py - 12), 24, 24)

            painter.setBrush(self._accent)
            painter.setPen(QPen(QColor("#FFFFFF"), 1.5))
            painter.drawEllipse(int(px - 7), int(py - 7), 14, 14)

            painter.setPen(QColor(THEME_TEXT_MUTED))
            painter.setFont(QFont("Consolas", 8))
            painter.drawText(
                0,
                int(cy + radius + 4),
                w,
                18,
                Qt.AlignCenter,
                f"X:{self._x:+.2f}  Y:{self._y:+.2f}",
            )
            painter.end()

    class QrPopupDialog(QDialog):
        """Enlarged clean QR pairing dialog."""

        def __init__(self, ip: str, port: int, tok: Optional[str], parent=None):
            super().__init__(parent)
            self.setWindowTitle("ApexDrive — Scan QR to Connect")
            self.setFixedSize(410, 480)
            self.setStyleSheet(
                f"""
                QDialog {{ background-color: {THEME_BG}; color: {THEME_TEXT_MAIN}; }}
                QLabel {{ color: {THEME_TEXT_MAIN}; background: transparent; }}
                """
            )
            lay = QVBoxLayout(self)
            lay.setContentsMargins(24, 22, 24, 22)
            lay.setSpacing(12)

            title = QLabel("Scan QR Code on Your Phone")
            title.setFont(QFont("Segoe UI", 14, QFont.Bold))
            title.setAlignment(Qt.AlignCenter)
            lay.addWidget(title)

            sub = QLabel("Open ApexDrive Mobile -> Settings -> Connection -> Scan QR")
            sub.setStyleSheet(f"color: {THEME_TEXT_SUB}; font-size: 11px;")
            sub.setAlignment(Qt.AlignCenter)
            sub.setWordWrap(True)
            lay.addWidget(sub)

            qr_frame = QFrame()
            qr_frame.setStyleSheet("background-color: #FFFFFF; border-radius: 14px; padding: 12px;")
            qf_lay = QVBoxLayout(qr_frame)
            qf_lay.setAlignment(Qt.AlignCenter)
            qr_lbl = QLabel()
            qr_lbl.setPixmap(make_qr_pixmap(build_qr_payload(ip, port, tok), 250))
            qr_lbl.setAlignment(Qt.AlignCenter)
            qf_lay.addWidget(qr_lbl)
            lay.addWidget(qr_frame, alignment=Qt.AlignCenter)

            url_lbl = QLabel(build_ws_url(ip, port))
            url_lbl.setFont(QFont("Consolas", 10, QFont.Bold))
            url_lbl.setAlignment(Qt.AlignCenter)
            url_lbl.setTextInteractionFlags(Qt.TextSelectableByMouse)
            url_lbl.setStyleSheet(
                f"background-color: {THEME_CARD}; color: {THEME_CYAN}; "
                f"border: 1px solid {THEME_BORDER}; border-radius: 8px; padding: 8px;"
            )
            lay.addWidget(url_lbl)

            btn_close = QPushButton("Close")
            btn_close.setCursor(Qt.PointingHandCursor)
            btn_close.setStyleSheet(
                f"background-color: {THEME_ACCENT}; color: white; font-weight: bold; "
                "border-radius: 8px; padding: 9px 20px; border: none;"
            )
            btn_close.clicked.connect(self.accept)
            lay.addWidget(btn_close, alignment=Qt.AlignCenter)

    class PySideHubWindow(QMainWindow):
        _route_result_signal = Signal(str, str)

        def __init__(self):
            super().__init__()
            self._log_buffer = ensure_log_buffer()
            self._interfaces = detect_network_interfaces()
            self._selected_ip = self._interfaces[0][1] if self._interfaces else "127.0.0.1"
            self._demo_telemetry_active = False
            self._last_log_snapshot = ""
            self._btn_widgets: Dict[str, QLabel] = {}
            self._btn_active_cache: Dict[str, bool] = {}

            self.setWindowTitle("ApexDrive — Universal PC Controller Hub")
            app_icon = QIcon()
            icon_png = find_hub_asset("apexdrive_icon.png")
            if icon_png:
                px_src = QPixmap(icon_png)
                if not px_src.isNull():
                    for sz in (16, 20, 24, 32, 48, 64, 128, 192):
                        app_icon.addPixmap(
                            px_src.scaled(sz, sz, Qt.KeepAspectRatio, Qt.SmoothTransformation)
                        )
            ico_path = find_hub_asset("apexdrive.ico")
            if ico_path and app_icon.isNull():
                app_icon = QIcon(ico_path)
            if not app_icon.isNull():
                self.setWindowIcon(app_icon)
                app_inst = QApplication.instance()
                if app_inst is not None:
                    app_inst.setWindowIcon(app_icon)
            self.resize(940, 620)
            self.setMinimumSize(820, 560)
            self._apply_stylesheet()

            root = QWidget()
            self.setCentralWidget(root)
            main_lay = QVBoxLayout(root)
            main_lay.setContentsMargins(0, 0, 0, 0)
            main_lay.setSpacing(0)

            main_lay.addWidget(self._build_header())

            body = QWidget()
            body_lay = QVBoxLayout(body)
            body_lay.setContentsMargins(16, 12, 16, 10)
            body_lay.setSpacing(10)

            self.tabs = QTabWidget()
            self.tabs.addTab(self._build_connect_tab(), "Connect")
            self.tabs.addTab(self._build_monitor_tab(), "Live Monitor")
            self.tabs.addTab(self._build_logs_tab(), "Logs")
            body_lay.addWidget(self.tabs, 1)

            main_lay.addWidget(body, 1)
            main_lay.addWidget(self._build_footer())

            self._route_result_signal.connect(self._apply_route_result)
            self._refresh_qr()

            self._timer = QTimer(self)
            self._timer.timeout.connect(self._ui_tick)
            self._timer.start(50)

        def _apply_stylesheet(self):
            self.setStyleSheet(
                f"""
                QMainWindow, QWidget {{
                    background-color: {THEME_BG};
                    color: {THEME_TEXT_MAIN};
                    font-family: "Segoe UI", sans-serif;
                    font-size: 12px;
                }}
                QFrame#Card {{
                    background-color: {THEME_CARD};
                    border: 1px solid {THEME_BORDER};
                    border-radius: 12px;
                }}
                QTabWidget::pane {{
                    border: none;
                    background: transparent;
                    margin-top: 8px;
                }}
                QTabBar::tab {{
                    background: {THEME_SURFACE};
                    color: {THEME_TEXT_SUB};
                    border: 1px solid {THEME_BORDER};
                    border-radius: 8px;
                    padding: 8px 18px;
                    margin-right: 8px;
                    font-weight: 600;
                }}
                QTabBar::tab:selected {{
                    background: {THEME_ACCENT};
                    color: #FFFFFF;
                    border-color: {THEME_ACCENT};
                }}
                QComboBox, QLineEdit {{
                    background-color: {THEME_SURFACE};
                    color: {THEME_TEXT_MAIN};
                    border: 1px solid {THEME_BORDER};
                    border-radius: 8px;
                    padding: 6px 10px;
                }}
                QComboBox QAbstractItemView {{
                    background-color: {THEME_CARD};
                    color: {THEME_TEXT_MAIN};
                    selection-background-color: {THEME_ACCENT};
                    border: 1px solid {THEME_BORDER};
                }}
                QPushButton {{
                    background-color: {THEME_ELEVATED};
                    color: {THEME_TEXT_MAIN};
                    border: 1px solid {THEME_BORDER};
                    border-radius: 8px;
                    padding: 7px 14px;
                    font-weight: 600;
                }}
                QPushButton:hover {{
                    border-color: {THEME_ACCENT};
                }}
                QProgressBar {{
                    background-color: {THEME_SURFACE};
                    border: 1px solid {THEME_BORDER};
                    border-radius: 6px;
                    height: 12px;
                    text-align: center;
                }}
                QProgressBar::chunk {{
                    border-radius: 5px;
                    background-color: {THEME_ACCENT};
                }}
                QPlainTextEdit {{
                    background-color: {THEME_SURFACE};
                    color: {THEME_TEXT_SUB};
                    border: 1px solid {THEME_BORDER};
                    border-radius: 10px;
                    padding: 10px;
                    font-family: "Consolas", monospace;
                    font-size: 11px;
                }}
                """
            )

        def _make_pill(self, text: str, fg: str, bg: str = THEME_CARD) -> QLabel:
            lbl = QLabel(text)
            lbl.setSizePolicy(QSizePolicy.Minimum, QSizePolicy.Fixed)
            lbl.setStyleSheet(
                f"background-color: {bg}; color: {fg}; border: 1px solid {THEME_BORDER}; "
                "border-radius: 10px; padding: 5px 14px; font-size: 11px; font-weight: 600;"
            )
            return lbl

        def _build_header(self) -> QWidget:
            hdr = QFrame()
            hdr.setObjectName("HeaderBar")
            hdr.setStyleSheet(
                f"QFrame#HeaderBar {{ background-color: {THEME_SURFACE}; border-bottom: 1px solid {THEME_BORDER}; }}"
            )
            lay = QHBoxLayout(hdr)
            lay.setContentsMargins(18, 12, 18, 12)
            lay.setSpacing(10)

            banner_path = find_hub_asset("apexdrive_banner.png")
            banner_px = QPixmap(banner_path) if banner_path else QPixmap()
            if not banner_px.isNull():
                brand_col = QVBoxLayout()
                brand_col.setSpacing(2)
                logo_lbl = QLabel()
                logo_lbl.setStyleSheet("background: transparent;")
                logo_lbl.setPixmap(
                    banner_px.scaledToHeight(28, Qt.SmoothTransformation)
                )
                sub = QLabel("Universal PC Controller Hub")
                sub.setStyleSheet(f"color: {THEME_TEXT_SUB}; font-size: 11px; background: transparent;")
                brand_col.addWidget(logo_lbl)
                brand_col.addWidget(sub)
                lay.addLayout(brand_col)
            else:
                badge = QLabel("A")
                badge.setFixedSize(34, 34)
                badge.setAlignment(Qt.AlignCenter)
                badge.setFont(QFont("Segoe UI", 14, QFont.Bold))
                badge.setStyleSheet(f"background-color: {THEME_ACCENT}; color: white; border-radius: 9px;")
                lay.addWidget(badge)

                title_col = QVBoxLayout()
                title_col.setSpacing(1)
                title = QLabel("ApexDrive")
                title.setFont(QFont("Segoe UI", 14, QFont.Bold))
                title.setStyleSheet("background: transparent;")
                sub = QLabel("Universal PC Controller Hub")
                sub.setStyleSheet(f"color: {THEME_TEXT_SUB}; font-size: 11px; background: transparent;")
                title_col.addWidget(title)
                title_col.addWidget(sub)
                lay.addLayout(title_col)

            lay.addStretch(1)

            self.lbl_phone_pill = self._make_pill("Waiting for Phone", THEME_TEXT_SUB)
            lay.addWidget(self.lbl_phone_pill)

            vc_ok = hub._gamepad.is_real
            self.lbl_vc_pill = self._make_pill(
                "Xbox Controller Ready" if vc_ok else "Simulated Only",
                THEME_SUCCESS if vc_ok else THEME_WARNING,
            )
            lay.addWidget(self.lbl_vc_pill)

            btn_qr = QPushButton("QR Code")
            btn_qr.setCursor(Qt.PointingHandCursor)
            btn_qr.setStyleSheet(
                f"background-color: {THEME_ACCENT}; color: white; border: none; "
                "border-radius: 8px; padding: 7px 14px; font-weight: 700;"
            )
            btn_qr.clicked.connect(self._show_qr_popup)
            lay.addWidget(btn_qr)

            btn_stop = QPushButton("Stop All")
            btn_stop.setCursor(Qt.PointingHandCursor)
            btn_stop.setStyleSheet(
                f"background-color: {THEME_ERROR}; color: white; border: none; "
                "border-radius: 8px; padding: 7px 14px; font-weight: 700;"
            )
            btn_stop.clicked.connect(self._on_emergency_stop)
            lay.addWidget(btn_stop)
            return hdr

        def _build_connect_tab(self) -> QWidget:
            page = QWidget()
            grid = QHBoxLayout(page)
            grid.setContentsMargins(0, 4, 0, 0)
            grid.setSpacing(14)

            left = QFrame()
            left.setObjectName("Card")
            l_lay = QVBoxLayout(left)
            l_lay.setContentsMargins(18, 16, 18, 16)
            l_lay.setSpacing(10)

            qr_hdr = QLabel("Scan QR to Connect")
            qr_hdr.setFont(QFont("Segoe UI", 13, QFont.Bold))
            qr_hdr.setStyleSheet("background: transparent;")
            l_lay.addWidget(qr_hdr)

            qr_sub = QLabel("Same Wi-Fi, Hotspot, or USB Tethering works automatically.")
            qr_sub.setStyleSheet(f"color: {THEME_TEXT_SUB}; font-size: 11px; background: transparent;")
            qr_sub.setWordWrap(True)
            l_lay.addWidget(qr_sub)

            adapter_row = QHBoxLayout()
            self.combo_adapter = QComboBox()
            self.combo_adapter.addItems([f"{name} ({ip})" for name, ip in self._interfaces])
            self.combo_adapter.currentIndexChanged.connect(self._on_adapter_changed)
            adapter_row.addWidget(self.combo_adapter, 1)

            btn_ref = QPushButton("Refresh")
            btn_ref.setCursor(Qt.PointingHandCursor)
            btn_ref.clicked.connect(self._refresh_adapters)
            adapter_row.addWidget(btn_ref)
            l_lay.addLayout(adapter_row)

            qr_wrap = QFrame()
            qr_wrap.setStyleSheet("background-color: #FFFFFF; border-radius: 12px; padding: 10px;")
            qw_lay = QVBoxLayout(qr_wrap)
            qw_lay.setAlignment(Qt.AlignCenter)
            self.lbl_qr = QLabel()
            self.lbl_qr.setAlignment(Qt.AlignCenter)
            qw_lay.addWidget(self.lbl_qr)
            l_lay.addWidget(qr_wrap, alignment=Qt.AlignCenter)

            self.lbl_url = QLabel(build_ws_url(self._selected_ip, ws_port))
            self.lbl_url.setFont(QFont("Consolas", 10, QFont.Bold))
            self.lbl_url.setAlignment(Qt.AlignCenter)
            self.lbl_url.setTextInteractionFlags(Qt.TextSelectableByMouse)
            self.lbl_url.setStyleSheet(
                f"background-color: {THEME_SURFACE}; color: {THEME_CYAN}; "
                f"border: 1px solid {THEME_BORDER}; border-radius: 8px; padding: 7px;"
            )
            l_lay.addWidget(self.lbl_url)

            btn_row = QHBoxLayout()
            btn_copy = QPushButton("Copy URL")
            btn_copy.setCursor(Qt.PointingHandCursor)
            btn_copy.clicked.connect(self._copy_url)
            btn_row.addWidget(btn_copy, 1)

            btn_big = QPushButton("Enlarge QR")
            btn_big.setCursor(Qt.PointingHandCursor)
            btn_big.setStyleSheet(
                f"background-color: {THEME_ACCENT}; color: white; border: none; "
                "border-radius: 8px; padding: 7px 14px; font-weight: 700;"
            )
            btn_big.clicked.connect(self._show_qr_popup)
            btn_row.addWidget(btn_big, 1)
            l_lay.addLayout(btn_row)
            l_lay.addStretch(1)

            right_col = QVBoxLayout()
            right_col.setSpacing(12)

            steps_card = QFrame()
            steps_card.setObjectName("Card")
            s_lay = QVBoxLayout(steps_card)
            s_lay.setContentsMargins(18, 16, 18, 16)
            s_lay.setSpacing(8)

            s_hdr = QLabel("Quick Start (3 Easy Steps)")
            s_hdr.setFont(QFont("Segoe UI", 12, QFont.Bold))
            s_hdr.setStyleSheet("background: transparent;")
            s_lay.addWidget(s_hdr)

            steps = [
                ("1", "Connect phone & PC to the same Wi-Fi, Hotspot, or USB Tethering."),
                ("2", "Open ApexDrive on phone -> Settings -> Connection -> Scan QR."),
                ("3", "Tap Classic, Racing, FPS, or your Custom controller to play!"),
            ]
            for num, text in steps:
                row = QHBoxLayout()
                num_lbl = QLabel(num)
                num_lbl.setFixedSize(22, 22)
                num_lbl.setAlignment(Qt.AlignCenter)
                num_lbl.setStyleSheet(
                    f"background-color: {THEME_ACCENT}; color: white; border-radius: 11px; font-weight: 700;"
                )
                txt_lbl = QLabel(text)
                txt_lbl.setWordWrap(True)
                txt_lbl.setStyleSheet(f"color: {THEME_TEXT_SUB}; background: transparent;")
                row.addWidget(num_lbl)
                row.addWidget(txt_lbl, 1)
                s_lay.addLayout(row)
            right_col.addWidget(steps_card)

            dev_card = QFrame()
            dev_card.setObjectName("Card")
            d_lay = QVBoxLayout(dev_card)
            d_lay.setContentsMargins(18, 14, 18, 14)
            d_lay.setSpacing(8)

            d_hdr = QLabel("Connected Phone")
            d_hdr.setFont(QFont("Segoe UI", 12, QFont.Bold))
            d_hdr.setStyleSheet("background: transparent;")
            d_lay.addWidget(d_hdr)

            self.lbl_device_detail = QLabel(
                "No phone connected yet. Scan the QR code from the ApexDrive mobile app."
            )
            self.lbl_device_detail.setWordWrap(True)
            self.lbl_device_detail.setStyleSheet(
                f"background-color: {THEME_SURFACE}; color: {THEME_TEXT_SUB}; "
                f"border: 1px solid {THEME_BORDER}; border-radius: 8px; padding: 10px;"
            )
            d_lay.addWidget(self.lbl_device_detail)

            ping_row = QHBoxLayout()
            self.inp_phone_ip = QLineEdit()
            self.inp_phone_ip.setPlaceholderText("Optional: enter phone IP (e.g. 192.168.1.42)")
            ping_row.addWidget(self.inp_phone_ip, 1)
            btn_ping = QPushButton("Check IP")
            btn_ping.setCursor(Qt.PointingHandCursor)
            btn_ping.clicked.connect(self._check_phone_ip)
            ping_row.addWidget(btn_ping)
            d_lay.addLayout(ping_row)

            self.lbl_ping_res = QLabel("")
            self.lbl_ping_res.setStyleSheet(f"color: {THEME_TEXT_MUTED}; font-size: 11px; background: transparent;")
            d_lay.addWidget(self.lbl_ping_res)
            right_col.addWidget(dev_card)

            drv_card = QFrame()
            drv_card.setObjectName("Card")
            v_lay = QHBoxLayout(drv_card)
            v_lay.setContentsMargins(18, 14, 18, 14)
            v_lay.setSpacing(12)

            vc_ok = hub._gamepad.is_real
            v_text_col = QVBoxLayout()
            v_title = QLabel(
                "Virtual Xbox 360 Controller Active" if vc_ok else "Virtual Controller Driver Needed"
            )
            v_title.setFont(QFont("Segoe UI", 11, QFont.Bold))
            v_title.setStyleSheet(
                f"color: {THEME_SUCCESS if vc_ok else THEME_WARNING}; background: transparent;"
            )
            v_sub = QLabel(
                "ViGEmBus is running. PC games automatically detect controller inputs."
                if vc_ok
                else "Running in preview mode only. Install ViGEmBus driver for real game input."
            )
            v_sub.setWordWrap(True)
            v_sub.setStyleSheet(f"color: {THEME_TEXT_SUB}; font-size: 11px; background: transparent;")
            v_text_col.addWidget(v_title)
            v_text_col.addWidget(v_sub)
            v_lay.addLayout(v_text_col, 1)

            if not vc_ok:
                btn_drv = QPushButton("Install Driver")
                btn_drv.setCursor(Qt.PointingHandCursor)
                btn_drv.setStyleSheet(
                    f"background-color: {THEME_WARNING}; color: #000000; border: none; "
                    "border-radius: 8px; padding: 8px 14px; font-weight: 700;"
                )
                btn_drv.clicked.connect(self._install_driver)
                v_lay.addWidget(btn_drv)

            right_col.addWidget(drv_card)
            right_col.addStretch(1)

            grid.addWidget(left, 44)
            grid.addLayout(right_col, 56)
            return page

        def _build_monitor_tab(self) -> QWidget:
            page = QWidget()
            v_lay = QVBoxLayout(page)
            v_lay.setContentsMargins(0, 4, 0, 0)
            v_lay.setSpacing(12)

            top_row = QHBoxLayout()
            top_row.setSpacing(12)

            sticks_card = QFrame()
            sticks_card.setObjectName("Card")
            st_lay = QHBoxLayout(sticks_card)
            st_lay.setContentsMargins(12, 12, 12, 12)
            st_lay.setSpacing(8)
            self.pad_left = StickPadWidget("Left Stick (LX / LY)", THEME_ACCENT)
            self.pad_right = StickPadWidget("Right Stick (RX / RY)", THEME_CYAN)
            st_lay.addWidget(self.pad_left, 1)
            st_lay.addWidget(self.pad_right, 1)
            top_row.addWidget(sticks_card, 52)

            axes_card = QFrame()
            axes_card.setObjectName("Card")
            ax_lay = QVBoxLayout(axes_card)
            ax_lay.setContentsMargins(16, 14, 16, 14)
            ax_lay.setSpacing(8)

            ax_hdr = QLabel("Triggers & Steering")
            ax_hdr.setFont(QFont("Segoe UI", 12, QFont.Bold))
            ax_hdr.setStyleSheet("background: transparent;")
            ax_lay.addWidget(ax_hdr)

            self.bar_throttle, self.lbl_thr_val = self._make_axis_bar(ax_lay, "Throttle (RT)", THEME_SUCCESS)
            self.bar_brake, self.lbl_brk_val = self._make_axis_bar(ax_lay, "Brake (LT)", THEME_ERROR)
            self.bar_clutch, self.lbl_clt_val = self._make_axis_bar(ax_lay, "Clutch", THEME_CYAN)
            ax_lay.addStretch(1)
            top_row.addWidget(axes_card, 48)

            v_lay.addLayout(top_row, 50)

            btn_card = QFrame()
            btn_card.setObjectName("Card")
            bc_lay = QVBoxLayout(btn_card)
            bc_lay.setContentsMargins(16, 12, 16, 12)
            bc_lay.setSpacing(8)

            bc_hdr = QLabel("Buttons & Actions")
            bc_hdr.setFont(QFont("Segoe UI", 12, QFont.Bold))
            bc_hdr.setStyleSheet("background: transparent;")
            bc_lay.addWidget(bc_hdr)

            grid = QGridLayout()
            grid.setSpacing(6)
            for idx, (key, title) in enumerate(MONITOR_BUTTONS):
                lbl = QLabel(title)
                lbl.setAlignment(Qt.AlignCenter)
                lbl.setMinimumHeight(30)
                lbl.setStyleSheet(
                    f"background-color: {THEME_SURFACE}; color: {THEME_TEXT_MUTED}; "
                    f"border: 1px solid {THEME_BORDER}; border-radius: 7px; "
                    "font-size: 11px; font-weight: 700;"
                )
                grid.addWidget(lbl, idx // 5, idx % 5)
                self._btn_widgets[key] = lbl
                self._btn_active_cache[key] = False
            bc_lay.addLayout(grid)
            v_lay.addWidget(btn_card, 38)

            tele_strip = QFrame()
            tele_strip.setObjectName("Card")
            t_lay = QHBoxLayout(tele_strip)
            t_lay.setContentsMargins(16, 10, 16, 10)
            t_lay.setSpacing(14)

            self.lbl_telem_summary = QLabel(format_telemetry_summary({}))
            self.lbl_telem_summary.setStyleSheet(
                f"color: {THEME_TEXT_SUB}; font-weight: 600; background: transparent;"
            )
            t_lay.addWidget(self.lbl_telem_summary, 1)

            self.btn_demo_telem = QPushButton("Test Demo Telemetry")
            self.btn_demo_telem.setCursor(Qt.PointingHandCursor)
            self.btn_demo_telem.clicked.connect(self._toggle_demo_telemetry)
            t_lay.addWidget(self.btn_demo_telem)
            v_lay.addWidget(tele_strip, 12)

            return page

        def _make_axis_bar(self, parent_layout, title: str, color: str) -> Tuple[QProgressBar, QLabel]:
            row = QHBoxLayout()
            lbl = QLabel(title)
            lbl.setStyleSheet(f"color: {THEME_TEXT_SUB}; font-weight: 600; background: transparent;")
            val = QLabel("0%")
            val.setFont(QFont("Consolas", 10, QFont.Bold))
            val.setStyleSheet(f"color: {color}; background: transparent;")
            row.addWidget(lbl)
            row.addStretch(1)
            row.addWidget(val)
            parent_layout.addLayout(row)

            bar = QProgressBar()
            bar.setRange(0, 100)
            bar.setValue(0)
            bar.setTextVisible(False)
            bar.setStyleSheet(
                f"QProgressBar {{ background-color: {THEME_SURFACE}; border: 1px solid {THEME_BORDER}; "
                f"border-radius: 5px; height: 10px; }} "
                f"QProgressBar::chunk {{ background-color: {color}; border-radius: 4px; }}"
            )
            parent_layout.addWidget(bar)
            return bar, val

        def _build_logs_tab(self) -> QWidget:
            page = QWidget()
            lay = QVBoxLayout(page)
            lay.setContentsMargins(0, 4, 0, 0)
            lay.setSpacing(10)

            top_card = QFrame()
            top_card.setObjectName("Card")
            t_lay = QHBoxLayout(top_card)
            t_lay.setContentsMargins(16, 10, 16, 10)
            t_lay.setSpacing(10)

            tok_txt = token if token else "Open Local Wi-Fi"
            info = QLabel(
                f"WS: 0.0.0.0:{ws_port}/apex  |  UDP: {udp_port}  |  Token: {tok_txt}"
            )
            info.setFont(QFont("Consolas", 9))
            info.setWordWrap(True)
            info.setStyleSheet(f"color: {THEME_TEXT_SUB}; background: transparent;")
            t_lay.addWidget(info, 1)

            btn_copy = QPushButton("Copy Logs")
            btn_copy.setCursor(Qt.PointingHandCursor)
            btn_copy.clicked.connect(self._copy_logs)
            t_lay.addWidget(btn_copy)

            btn_clear = QPushButton("Clear")
            btn_clear.setCursor(Qt.PointingHandCursor)
            btn_clear.clicked.connect(self._clear_logs)
            t_lay.addWidget(btn_clear)
            lay.addWidget(top_card)

            self.txt_logs = QPlainTextEdit()
            self.txt_logs.setReadOnly(True)
            lay.addWidget(self.txt_logs, 1)
            return page

        def _build_footer(self) -> QWidget:
            ftr = QFrame()
            ftr.setObjectName("FooterBar")
            ftr.setStyleSheet(
                f"QFrame#FooterBar {{ background-color: {THEME_SURFACE}; border-top: 1px solid {THEME_BORDER}; }}"
            )
            lay = QHBoxLayout(ftr)
            lay.setContentsMargins(18, 6, 18, 6)
            self.lbl_status = QLabel("Hub ready — scan QR code from ApexDrive on your phone.")
            self.lbl_status.setStyleSheet(f"color: {THEME_TEXT_MUTED}; font-size: 11px; background: transparent;")
            lay.addWidget(self.lbl_status, 1)
            ver = QLabel("ApexDrive Hub v1.0.0")
            ver.setStyleSheet(f"color: {THEME_TEXT_MUTED}; font-size: 11px; background: transparent;")
            lay.addWidget(ver)
            return ftr

        def _refresh_qr(self):
            payload = build_qr_payload(self._selected_ip, ws_port, token)
            self.lbl_qr.setPixmap(make_qr_pixmap(payload, 196))
            self.lbl_url.setText(build_ws_url(self._selected_ip, ws_port))

        def _refresh_adapters(self):
            self._interfaces = detect_network_interfaces()
            self.combo_adapter.blockSignals(True)
            self.combo_adapter.clear()
            self.combo_adapter.addItems([f"{name} ({ip})" for name, ip in self._interfaces])
            self.combo_adapter.blockSignals(False)
            if self._interfaces:
                self._selected_ip = self._interfaces[0][1]
                self._refresh_qr()
                self._set_status(f"Network interfaces refreshed ({self._selected_ip})")

        def _on_adapter_changed(self, idx: int):
            if 0 <= idx < len(self._interfaces):
                self._selected_ip = self._interfaces[idx][1]
                self._refresh_qr()

        def _copy_url(self):
            url = build_ws_url(self._selected_ip, ws_port)
            QApplication.clipboard().setText(url)
            self._set_status(f"Copied {url} to clipboard", THEME_SUCCESS)

        def _show_qr_popup(self):
            dlg = QrPopupDialog(self._selected_ip, ws_port, token, parent=self)
            dlg.exec()

        def _check_phone_ip(self):
            ip = self.inp_phone_ip.text().strip()
            if not ip:
                return
            self.lbl_ping_res.setText(f"Checking route to {ip}...")
            self.lbl_ping_res.setStyleSheet(f"color: {THEME_WARNING}; font-size: 11px; background: transparent;")

            def _probe():
                ok, msg = probe_local_route(ip)
                color = THEME_SUCCESS if ok else (THEME_ERROR if msg.startswith("Could not") else THEME_TEXT_SUB)
                self._route_result_signal.emit(msg, color)

            threading.Thread(target=_probe, daemon=True).start()

        def _apply_route_result(self, text: str, color: str):
            self.lbl_ping_res.setText(text)
            self.lbl_ping_res.setStyleSheet(f"color: {color}; font-size: 11px; background: transparent;")

        def _install_driver(self):
            ok, msg = launch_vigembus_installer()
            self._set_status(msg, THEME_SUCCESS if ok else THEME_ERROR)

        def _on_emergency_stop(self):
            hub.emergency_stop()
            self._set_status("Emergency Stop executed — all controls centered & released", THEME_ERROR)

        def _toggle_demo_telemetry(self):
            self._demo_telemetry_active = not self._demo_telemetry_active
            if self._demo_telemetry_active:
                self.btn_demo_telem.setText("Stop Demo Telemetry")
                self.btn_demo_telem.setStyleSheet(
                    f"background-color: {THEME_ACCENT}; color: white; border: none; "
                    "border-radius: 8px; padding: 7px 14px; font-weight: 700;"
                )
            else:
                self.btn_demo_telem.setText("Test Demo Telemetry")
                self.btn_demo_telem.setStyleSheet("")

        def _copy_logs(self):
            QApplication.clipboard().setText(self.txt_logs.toPlainText())
            self._set_status("Logs copied to clipboard", THEME_SUCCESS)

        def _clear_logs(self):
            self._log_buffer.clear()
            self._last_log_snapshot = ""
            self.txt_logs.clear()

        def _set_status(self, text: str, color: str = THEME_TEXT_MUTED):
            self.lbl_status.setText(text)
            self.lbl_status.setStyleSheet(f"color: {color}; font-size: 11px; background: transparent;")

        def _ui_tick(self):
            connected, badge_text, detail_text = format_connected_summary(hub._clients)
            self.lbl_phone_pill.setText(badge_text)
            self.lbl_phone_pill.setStyleSheet(
                f"background-color: {THEME_CARD}; color: {THEME_SUCCESS if connected else THEME_TEXT_SUB}; "
                f"border: 1px solid {THEME_BORDER_ACCENT if connected else THEME_BORDER}; "
                "border-radius: 10px; padding: 5px 14px; font-size: 11px; font-weight: 600;"
            )
            self.lbl_phone_pill.adjustSize()
            self.lbl_device_detail.setText(detail_text)

            st = hub._state
            self.pad_left.set_axes(st.steering, st.left_stick_y)
            self.pad_right.set_axes(st.right_stick_x, st.right_stick_y)

            thr_pct = int(max(0.0, min(1.0, st.throttle)) * 100)
            brk_pct = int(max(0.0, min(1.0, st.brake)) * 100)
            clt_pct = int(max(0.0, min(1.0, st.clutch)) * 100)
            self.bar_throttle.setValue(thr_pct)
            self.lbl_thr_val.setText(f"{thr_pct}%")
            self.bar_brake.setValue(brk_pct)
            self.lbl_brk_val.setText(f"{brk_pct}%")
            self.bar_clutch.setValue(clt_pct)
            self.lbl_clt_val.setText(f"{clt_pct}%")

            for key, lbl in self._btn_widgets.items():
                active = is_button_active(st.buttons, key)
                if active != self._btn_active_cache.get(key):
                    self._btn_active_cache[key] = active
                    if active:
                        lbl.setStyleSheet(
                            f"background-color: {THEME_ACCENT}; color: #FFFFFF; "
                            f"border: 1px solid {THEME_ACCENT_DARK}; border-radius: 7px; "
                            "font-size: 11px; font-weight: 700;"
                        )
                    else:
                        lbl.setStyleSheet(
                            f"background-color: {THEME_SURFACE}; color: {THEME_TEXT_MUTED}; "
                            f"border: 1px solid {THEME_BORDER}; border-radius: 7px; "
                            "font-size: 11px; font-weight: 700;"
                        )

            if self._demo_telemetry_active:
                hub.broadcast_simulated_telemetry(time.monotonic())

            t = hub._combined_telemetry
            if t:
                self.lbl_telem_summary.setText(format_telemetry_summary(t))

            snapshot = self._log_buffer.get_text()
            if snapshot != self._last_log_snapshot:
                self._last_log_snapshot = snapshot
                self.txt_logs.setPlainText(snapshot)
                sb = self.txt_logs.verticalScrollBar()
                sb.setValue(sb.maximum())

    return PySideHubWindow
