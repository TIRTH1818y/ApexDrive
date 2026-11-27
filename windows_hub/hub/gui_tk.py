"""Zero-dependency Tkinter fallback GUI for ApexDrive Universal PC Controller Hub."""

import logging
import threading
import time
from typing import Any, Dict, Optional

from ui_helpers import (
    MONITOR_BUTTONS,
    THEME_ACCENT,
    THEME_BG,
    THEME_BORDER,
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

log = logging.getLogger("hub.gui.tk")


class TkSimpleHubGui:
    """Clean, beginner-friendly Tkinter desktop GUI matching the Hub layout."""

    def __init__(self, hub, ws_port: int, udp_port: int, token: Optional[str] = None):
        import tkinter as tk
        from tkinter import ttk

        self.hub = hub
        self.ws_port = ws_port
        self.udp_port = udp_port
        self.token = token
        self._running = True
        self._demo_telemetry_active = False
        self._log_buffer = ensure_log_buffer()
        self._last_log_snapshot = ""

        self.interfaces = detect_network_interfaces()
        self.selected_ip = self.interfaces[0][1] if self.interfaces else "127.0.0.1"

        self.root = tk.Tk()
        self.root.title("ApexDrive — Universal PC Controller Hub")
        icon_png = find_hub_asset("apexdrive_icon.png")
        if icon_png:
            try:
                self._tk_icon_img = tk.PhotoImage(file=icon_png)
                self.root.iconphoto(True, self._tk_icon_img)
            except Exception:
                pass
        ico_path = find_hub_asset("apexdrive.ico")
        if ico_path:
            try:
                self.root.iconbitmap(ico_path)
            except Exception:
                pass
        self.root.geometry("940x620")
        self.root.minsize(820, 560)
        self.root.configure(bg=THEME_BG)

        self.style = ttk.Style()
        self.style.theme_use("clam")
        self.style.configure(".", background=THEME_BG, foreground=THEME_TEXT_MAIN, font=("Segoe UI", 9))
        self.style.configure("TNotebook", background=THEME_BG, borderwidth=0)
        self.style.configure(
            "TNotebook.Tab",
            background=THEME_SURFACE,
            foreground=THEME_TEXT_SUB,
            padding=[16, 7],
            font=("Segoe UI", 9, "bold"),
        )
        self.style.map(
            "TNotebook.Tab",
            background=[("selected", THEME_ACCENT)],
            foreground=[("selected", "#FFFFFF")],
        )

        self._build_header()
        self._build_tabs()
        self._build_footer()

        self.root.after(50, self._ui_tick)
        self.root.protocol("WM_DELETE_WINDOW", self._on_close)

    def _build_header(self):
        import tkinter as tk

        hdr = tk.Frame(self.root, bg=THEME_SURFACE, height=58, padx=16, pady=10)
        hdr.pack(fill=tk.X, side=tk.TOP)

        banner_path = find_hub_asset("apexdrive_banner.png")
        self._tk_banner_img = None
        if banner_path:
            try:
                self._tk_banner_img = tk.PhotoImage(file=banner_path).subsample(2, 2)
            except Exception:
                self._tk_banner_img = None

        if self._tk_banner_img is not None:
            t_col = tk.Frame(hdr, bg=THEME_SURFACE)
            t_col.pack(side=tk.LEFT)
            tk.Label(t_col, image=self._tk_banner_img, bg=THEME_SURFACE).pack(anchor="w")
            tk.Label(t_col, text="Universal PC Controller Hub", font=("Segoe UI", 8),
                     fg=THEME_TEXT_SUB, bg=THEME_SURFACE).pack(anchor="w")
        else:
            logo = tk.Label(
                hdr, text="A", font=("Segoe UI", 13, "bold"),
                fg="#FFFFFF", bg=THEME_ACCENT, width=3, pady=3
            )
            logo.pack(side=tk.LEFT, padx=(0, 10))

            t_col = tk.Frame(hdr, bg=THEME_SURFACE)
            t_col.pack(side=tk.LEFT)
            tk.Label(t_col, text="ApexDrive", font=("Segoe UI", 13, "bold"),
                     fg=THEME_TEXT_MAIN, bg=THEME_SURFACE).pack(anchor="w")
            tk.Label(t_col, text="Universal PC Controller Hub", font=("Segoe UI", 8),
                     fg=THEME_TEXT_SUB, bg=THEME_SURFACE).pack(anchor="w")

        tk.Button(
            hdr, text="Stop All", bg=THEME_ERROR, fg="#FFFFFF",
            font=("Segoe UI", 9, "bold"), relief=tk.FLAT, padx=14, pady=6,
            cursor="hand2", command=self._on_emergency_stop
        ).pack(side=tk.RIGHT, padx=(6, 0))

        tk.Button(
            hdr, text="QR Code", bg=THEME_ACCENT, fg="#FFFFFF",
            font=("Segoe UI", 9, "bold"), relief=tk.FLAT, padx=14, pady=6,
            cursor="hand2", command=self._show_qr_dialog
        ).pack(side=tk.RIGHT, padx=6)

        vc_ok = self.hub._gamepad.is_real
        self.lbl_vc = tk.Label(
            hdr,
            text="Xbox Controller Ready" if vc_ok else "Simulated Only",
            font=("Segoe UI", 8, "bold"),
            fg=THEME_SUCCESS if vc_ok else THEME_WARNING,
            bg=THEME_CARD, padx=10, pady=5
        )
        self.lbl_vc.pack(side=tk.RIGHT, padx=4)

        self.lbl_phone = tk.Label(
            hdr, text="Waiting for Phone", font=("Segoe UI", 8, "bold"),
            fg=THEME_TEXT_SUB, bg=THEME_CARD, padx=10, pady=5
        )
        self.lbl_phone.pack(side=tk.RIGHT, padx=4)

    def _build_tabs(self):
        import tkinter as tk
        from tkinter import ttk

        self.notebook = ttk.Notebook(self.root)
        self.notebook.pack(fill=tk.BOTH, expand=True, padx=14, pady=10)

        self.tab_connect = tk.Frame(self.notebook, bg=THEME_BG, padx=6, pady=8)
        self.notebook.add(self.tab_connect, text="  Connect  ")
        self._init_connect_tab()

        self.tab_monitor = tk.Frame(self.notebook, bg=THEME_BG, padx=6, pady=8)
        self.notebook.add(self.tab_monitor, text="  Live Monitor  ")
        self._init_monitor_tab()

        self.tab_logs = tk.Frame(self.notebook, bg=THEME_BG, padx=6, pady=8)
        self.notebook.add(self.tab_logs, text="  Logs  ")
        self._init_logs_tab()

    def _init_connect_tab(self):
        import tkinter as tk
        from tkinter import ttk

        container = tk.Frame(self.tab_connect, bg=THEME_BG)
        container.pack(fill=tk.BOTH, expand=True)

        left = tk.Frame(container, bg=THEME_CARD, padx=16, pady=14,
                        highlightthickness=1, highlightbackground=THEME_BORDER)
        left.pack(side=tk.LEFT, fill=tk.BOTH, expand=True, padx=(0, 8))

        tk.Label(left, text="Scan QR to Connect", font=("Segoe UI", 12, "bold"),
                 fg=THEME_TEXT_MAIN, bg=THEME_CARD).pack(anchor="w")
        tk.Label(left, text="Same Wi-Fi, Hotspot, or USB Tethering works automatically.",
                 font=("Segoe UI", 8), fg=THEME_TEXT_SUB, bg=THEME_CARD).pack(anchor="w", pady=(2, 8))

        ad_row = tk.Frame(left, bg=THEME_CARD)
        ad_row.pack(fill=tk.X, pady=(0, 8))
        self.combo_adapter = ttk.Combobox(
            ad_row, values=[f"{n} ({ip})" for n, ip in self.interfaces], state="readonly"
        )
        if self.interfaces:
            self.combo_adapter.current(0)
        self.combo_adapter.pack(side=tk.LEFT, fill=tk.X, expand=True)
        self.combo_adapter.bind("<<ComboboxSelected>>", self._on_adapter_changed)

        tk.Button(
            ad_row, text="Refresh", font=("Segoe UI", 8, "bold"),
            bg=THEME_ELEVATED, fg=THEME_TEXT_MAIN, relief=tk.FLAT, padx=10, pady=4,
            command=self._refresh_adapters
        ).pack(side=tk.LEFT, padx=(6, 0))

        qr_box = tk.Frame(left, bg="#FFFFFF", padx=10, pady=10)
        qr_box.pack(pady=8)
        self.cv_qr = tk.Canvas(qr_box, width=188, height=188, bg="#FFFFFF", highlightthickness=0)
        self.cv_qr.pack()

        self.lbl_qr_url = tk.Label(
            left, text=build_ws_url(self.selected_ip, self.ws_port),
            font=("Consolas", 9, "bold"), fg=THEME_CYAN, bg=THEME_SURFACE, padx=8, pady=6
        )
        self.lbl_qr_url.pack(fill=tk.X, pady=(4, 8))

        btn_row = tk.Frame(left, bg=THEME_CARD)
        btn_row.pack(fill=tk.X)
        tk.Button(
            btn_row, text="Copy URL", font=("Segoe UI", 8, "bold"),
            bg=THEME_ELEVATED, fg=THEME_TEXT_MAIN, relief=tk.FLAT, padx=10, pady=6,
            command=self._copy_connection_url
        ).pack(side=tk.LEFT, fill=tk.X, expand=True, padx=(0, 4))
        tk.Button(
            btn_row, text="Enlarge QR", font=("Segoe UI", 8, "bold"),
            bg=THEME_ACCENT, fg="#FFFFFF", relief=tk.FLAT, padx=10, pady=6,
            command=self._show_qr_dialog
        ).pack(side=tk.LEFT, fill=tk.X, expand=True, padx=(4, 0))

        self._render_qr()

        right = tk.Frame(container, bg=THEME_BG)
        right.pack(side=tk.RIGHT, fill=tk.BOTH, expand=True, padx=(8, 0))

        steps_card = tk.Frame(right, bg=THEME_CARD, padx=16, pady=12,
                              highlightthickness=1, highlightbackground=THEME_BORDER)
        steps_card.pack(fill=tk.X, pady=(0, 10))
        tk.Label(steps_card, text="Quick Start (3 Easy Steps)", font=("Segoe UI", 11, "bold"),
                 fg=THEME_TEXT_MAIN, bg=THEME_CARD).pack(anchor="w", pady=(0, 6))
        for step_txt in (
            "1. Connect phone & PC to the same Wi-Fi, Hotspot, or USB Tethering.",
            "2. Open ApexDrive on phone -> Settings -> Connection -> Scan QR.",
            "3. Tap Classic, Racing, FPS, or your Custom controller to play!",
        ):
            tk.Label(steps_card, text=step_txt, font=("Segoe UI", 8),
                     fg=THEME_TEXT_SUB, bg=THEME_CARD, anchor="w", justify=tk.LEFT).pack(anchor="w", pady=2)

        dev_card = tk.Frame(right, bg=THEME_CARD, padx=16, pady=12,
                            highlightthickness=1, highlightbackground=THEME_BORDER)
        dev_card.pack(fill=tk.BOTH, expand=True, pady=(0, 10))
        tk.Label(dev_card, text="Connected Phone", font=("Segoe UI", 11, "bold"),
                 fg=THEME_TEXT_MAIN, bg=THEME_CARD).pack(anchor="w", pady=(0, 6))

        self.lbl_device_detail = tk.Label(
            dev_card,
            text="No phone connected yet. Scan the QR code from the ApexDrive mobile app.",
            font=("Segoe UI", 8), fg=THEME_TEXT_SUB, bg=THEME_SURFACE,
            padx=10, pady=8, anchor="w", justify=tk.LEFT, wraplength=400
        )
        self.lbl_device_detail.pack(fill=tk.X, pady=(0, 8))

        ip_row = tk.Frame(dev_card, bg=THEME_CARD)
        ip_row.pack(fill=tk.X)
        self.ent_phone_ip = tk.Entry(
            ip_row, font=("Segoe UI", 9), bg=THEME_SURFACE, fg=THEME_TEXT_MAIN,
            insertbackground="#FFFFFF", relief=tk.FLAT, highlightthickness=1, highlightbackground=THEME_BORDER
        )
        self.ent_phone_ip.pack(side=tk.LEFT, fill=tk.X, expand=True, ipady=4, padx=(0, 6))
        tk.Button(
            ip_row, text="Check IP", font=("Segoe UI", 8, "bold"),
            bg=THEME_ELEVATED, fg=THEME_TEXT_MAIN, relief=tk.FLAT, padx=12, pady=5,
            command=self._test_phone_ip
        ).pack(side=tk.LEFT)

        self.lbl_ping_res = tk.Label(dev_card, text="", font=("Segoe UI", 8),
                                     fg=THEME_TEXT_MUTED, bg=THEME_CARD)
        self.lbl_ping_res.pack(anchor="w", pady=(4, 0))

        drv_card = tk.Frame(right, bg=THEME_CARD, padx=16, pady=12,
                            highlightthickness=1, highlightbackground=THEME_BORDER)
        drv_card.pack(fill=tk.X)
        vc_ok = self.hub._gamepad.is_real
        tk.Label(
            drv_card,
            text="Virtual Xbox 360 Controller Active" if vc_ok else "Virtual Controller Driver Needed",
            font=("Segoe UI", 10, "bold"),
            fg=THEME_SUCCESS if vc_ok else THEME_WARNING,
            bg=THEME_CARD
        ).pack(anchor="w")
        tk.Label(
            drv_card,
            text=(
                "ViGEmBus is active — games receive real Xbox 360 input."
                if vc_ok
                else "Running in preview mode only. Install ViGEmBus driver for real input."
            ),
            font=("Segoe UI", 8), fg=THEME_TEXT_SUB, bg=THEME_CARD
        ).pack(anchor="w", pady=(2, 0))
        if not vc_ok:
            tk.Button(
                drv_card, text="Install Driver", font=("Segoe UI", 8, "bold"),
                bg=THEME_WARNING, fg="#000000", relief=tk.FLAT, padx=12, pady=5,
                command=self._install_driver
            ).pack(anchor="e", pady=(6, 0))

    def _init_monitor_tab(self):
        import tkinter as tk

        top = tk.Frame(self.tab_monitor, bg=THEME_BG)
        top.pack(fill=tk.X, pady=(0, 10))

        sticks = tk.Frame(top, bg=THEME_CARD, padx=12, pady=10,
                          highlightthickness=1, highlightbackground=THEME_BORDER)
        sticks.pack(side=tk.LEFT, fill=tk.BOTH, expand=True, padx=(0, 6))

        l_col = tk.Frame(sticks, bg=THEME_CARD)
        l_col.pack(side=tk.LEFT, expand=True, padx=6)
        tk.Label(l_col, text="Left Stick (LX / LY)", font=("Segoe UI", 8, "bold"),
                 fg=THEME_TEXT_SUB, bg=THEME_CARD).pack()
        self.cv_left_stick = tk.Canvas(l_col, width=128, height=128, bg=THEME_CARD, highlightthickness=0)
        self.cv_left_stick.pack(pady=4)
        self.lbl_left_xy = tk.Label(l_col, text="X:+0.00  Y:+0.00", font=("Consolas", 8),
                                    fg=THEME_TEXT_MUTED, bg=THEME_CARD)
        self.lbl_left_xy.pack()

        r_col = tk.Frame(sticks, bg=THEME_CARD)
        r_col.pack(side=tk.LEFT, expand=True, padx=6)
        tk.Label(r_col, text="Right Stick (RX / RY)", font=("Segoe UI", 8, "bold"),
                 fg=THEME_TEXT_SUB, bg=THEME_CARD).pack()
        self.cv_right_stick = tk.Canvas(r_col, width=128, height=128, bg=THEME_CARD, highlightthickness=0)
        self.cv_right_stick.pack(pady=4)
        self.lbl_right_xy = tk.Label(r_col, text="X:+0.00  Y:+0.00", font=("Consolas", 8),
                                     fg=THEME_TEXT_MUTED, bg=THEME_CARD)
        self.lbl_right_xy.pack()

        axes = tk.Frame(top, bg=THEME_CARD, padx=14, pady=12,
                        highlightthickness=1, highlightbackground=THEME_BORDER)
        axes.pack(side=tk.RIGHT, fill=tk.BOTH, expand=True, padx=(6, 0))
        tk.Label(axes, text="Triggers & Steering", font=("Segoe UI", 10, "bold"),
                 fg=THEME_TEXT_MAIN, bg=THEME_CARD).pack(anchor="w", pady=(0, 8))

        self.lbl_thr_val, self.cv_throttle = self._make_bar(axes, "Throttle (RT)", THEME_SUCCESS)
        self.lbl_brk_val, self.cv_brake = self._make_bar(axes, "Brake (LT)", THEME_ERROR)
        self.lbl_clt_val, self.cv_clutch = self._make_bar(axes, "Clutch", THEME_CYAN)

        btns_card = tk.Frame(self.tab_monitor, bg=THEME_CARD, padx=14, pady=12,
                             highlightthickness=1, highlightbackground=THEME_BORDER)
        btns_card.pack(fill=tk.BOTH, expand=True, pady=(0, 8))
        tk.Label(btns_card, text="Buttons & Actions", font=("Segoe UI", 10, "bold"),
                 fg=THEME_TEXT_MAIN, bg=THEME_CARD).pack(anchor="w", pady=(0, 8))

        grid_frame = tk.Frame(btns_card, bg=THEME_CARD)
        grid_frame.pack(fill=tk.BOTH, expand=True)
        self.btn_labels: Dict[str, Any] = {}
        for idx, (code, title) in enumerate(MONITOR_BUTTONS):
            lbl = tk.Label(
                grid_frame, text=title, font=("Segoe UI", 8, "bold"),
                fg=THEME_TEXT_MUTED, bg=THEME_SURFACE, pady=6,
                highlightthickness=1, highlightbackground=THEME_BORDER
            )
            lbl.grid(row=idx // 5, column=idx % 5, padx=3, pady=3, sticky="nsew")
            grid_frame.grid_columnconfigure(idx % 5, weight=1)
            self.btn_labels[code] = lbl

        tele = tk.Frame(self.tab_monitor, bg=THEME_CARD, padx=14, pady=8,
                        highlightthickness=1, highlightbackground=THEME_BORDER)
        tele.pack(fill=tk.X)
        self.lbl_telem_summary = tk.Label(
            tele, text=format_telemetry_summary({}),
            font=("Segoe UI", 8, "bold"), fg=THEME_TEXT_SUB, bg=THEME_CARD
        )
        self.lbl_telem_summary.pack(side=tk.LEFT)
        self.btn_demo_telem = tk.Button(
            tele, text="Test Demo Telemetry", font=("Segoe UI", 8, "bold"),
            bg=THEME_ELEVATED, fg=THEME_TEXT_MAIN, relief=tk.FLAT, padx=10, pady=4,
            command=self._toggle_demo_telemetry
        )
        self.btn_demo_telem.pack(side=tk.RIGHT)

    def _make_bar(self, parent, title: str, color: str):
        import tkinter as tk

        row = tk.Frame(parent, bg=THEME_CARD)
        row.pack(fill=tk.X)
        tk.Label(row, text=title, font=("Segoe UI", 8, "bold"),
                 fg=THEME_TEXT_SUB, bg=THEME_CARD).pack(side=tk.LEFT)
        lbl = tk.Label(row, text="0%", font=("Consolas", 8, "bold"), fg=color, bg=THEME_CARD)
        lbl.pack(side=tk.RIGHT)
        cv = tk.Canvas(parent, height=12, bg=THEME_SURFACE, highlightthickness=1, highlightbackground=THEME_BORDER)
        cv.pack(fill=tk.X, pady=(2, 8))
        return lbl, cv

    def _init_logs_tab(self):
        import tkinter as tk

        top = tk.Frame(self.tab_logs, bg=THEME_CARD, padx=12, pady=8,
                       highlightthickness=1, highlightbackground=THEME_BORDER)
        top.pack(fill=tk.X, pady=(0, 8))
        tok_txt = self.token if self.token else "Open Local Wi-Fi"
        tk.Label(
            top,
            text=f"WS: 0.0.0.0:{self.ws_port}/apex  |  UDP: {self.udp_port}  |  Token: {tok_txt}",
            font=("Consolas", 8), fg=THEME_TEXT_SUB, bg=THEME_CARD
        ).pack(side=tk.LEFT)
        tk.Button(
            top, text="Clear", font=("Segoe UI", 8, "bold"),
            bg=THEME_ELEVATED, fg=THEME_TEXT_MAIN, relief=tk.FLAT, padx=10, pady=4,
            command=self._clear_logs
        ).pack(side=tk.RIGHT, padx=(6, 0))
        tk.Button(
            top, text="Copy Logs", font=("Segoe UI", 8, "bold"),
            bg=THEME_ELEVATED, fg=THEME_TEXT_MAIN, relief=tk.FLAT, padx=10, pady=4,
            command=self._copy_logs
        ).pack(side=tk.RIGHT)

        card = tk.Frame(self.tab_logs, bg=THEME_CARD, padx=10, pady=10,
                        highlightthickness=1, highlightbackground=THEME_BORDER)
        card.pack(fill=tk.BOTH, expand=True)
        self.txt_logs = tk.Text(card, bg=THEME_SURFACE, fg=THEME_TEXT_SUB,
                                font=("Consolas", 8), relief=tk.FLAT, padx=8, pady=8)
        self.txt_logs.pack(fill=tk.BOTH, expand=True)

    def _build_footer(self):
        import tkinter as tk

        ftr = tk.Frame(self.root, bg=THEME_SURFACE, height=28, padx=16, pady=5)
        ftr.pack(fill=tk.X, side=tk.BOTTOM)
        self.lbl_status = tk.Label(
            ftr, text="Hub ready — scan QR code from ApexDrive on your phone.",
            font=("Segoe UI", 8), fg=THEME_TEXT_MUTED, bg=THEME_SURFACE
        )
        self.lbl_status.pack(side=tk.LEFT)
        tk.Label(ftr, text="ApexDrive Hub v1.0.0", font=("Segoe UI", 8),
                 fg=THEME_TEXT_MUTED, bg=THEME_SURFACE).pack(side=tk.RIGHT)

    def _draw_stick_pad(self, canvas, x: float, y: float, accent: str):
        canvas.delete("all")
        w = canvas.winfo_width() or 128
        h = canvas.winfo_height() or 128
        cx, cy = w / 2.0, h / 2.0
        r = min(w, h) / 2.0 - 6.0
        canvas.create_oval(cx - r, cy - r, cx + r, cy + r, fill=THEME_SURFACE, outline=THEME_BORDER, width=1.5)
        canvas.create_line(cx - r + 5, cy, cx + r - 5, cy, fill=THEME_BORDER, dash=(3, 3))
        canvas.create_line(cx, cy - r + 5, cx, cy + r - 5, fill=THEME_BORDER, dash=(3, 3))
        travel = max(4.0, r - 9.0)
        px = cx + max(-1.0, min(1.0, x)) * travel
        py = cy - max(-1.0, min(1.0, y)) * travel
        canvas.create_line(cx, cy, px, py, fill=accent, width=2)
        canvas.create_oval(px - 6, py - 6, px + 6, py + 6, fill=accent, outline="#FFFFFF", width=1.5)

    def _draw_bar(self, canvas, val: float, color: str):
        canvas.delete("all")
        w = canvas.winfo_width()
        h = canvas.winfo_height()
        if w < 10:
            return
        bar_w = int(w * max(0.0, min(1.0, val)))
        if bar_w > 0:
            canvas.create_rectangle(0, 0, bar_w, h, fill=color, outline="")

    def _render_qr(self, target_canvas=None, size: int = 188):
        canvas = target_canvas or getattr(self, "cv_qr", None)
        if not canvas:
            return
        payload = build_qr_payload(self.selected_ip, self.ws_port, self.token)
        if hasattr(self, "lbl_qr_url") and target_canvas is None:
            self.lbl_qr_url.config(text=build_ws_url(self.selected_ip, self.ws_port))
        try:
            canvas.delete("all")
            matrix = build_qr_matrix(payload)
            n = len(matrix)
            box_px = max(1, size // max(1, n))
            total_px = box_px * n
            canvas.config(width=total_px, height=total_px, bg="#FFFFFF")
            for r, row in enumerate(matrix):
                for c, dark in enumerate(row):
                    if dark:
                        canvas.create_rectangle(
                            c * box_px, r * box_px, (c + 1) * box_px, (r + 1) * box_px,
                            fill="#0B0E14", outline=""
                        )
        except Exception as exc:
            log.warning("QR render error: %s", exc)

    def _refresh_adapters(self):
        self.interfaces = detect_network_interfaces()
        self.combo_adapter["values"] = [f"{n} ({ip})" for n, ip in self.interfaces]
        if self.interfaces:
            self.combo_adapter.current(0)
            self.selected_ip = self.interfaces[0][1]
            self._render_qr()

    def _on_adapter_changed(self, event=None):
        idx = self.combo_adapter.current()
        if 0 <= idx < len(self.interfaces):
            self.selected_ip = self.interfaces[idx][1]
            self._render_qr()

    def _copy_connection_url(self):
        url = build_ws_url(self.selected_ip, self.ws_port)
        self.root.clipboard_clear()
        self.root.clipboard_append(url)
        self.lbl_status.config(text=f"Copied {url} to clipboard", fg=THEME_SUCCESS)

    def _show_qr_dialog(self):
        import tkinter as tk

        dlg = tk.Toplevel(self.root)
        dlg.title("ApexDrive — Scan QR to Connect")
        dlg.geometry("400x460")
        dlg.resizable(False, False)
        dlg.configure(bg=THEME_BG)
        dlg.transient(self.root)
        dlg.grab_set()

        tk.Label(dlg, text="Scan QR Code on Your Phone", font=("Segoe UI", 12, "bold"),
                 fg=THEME_TEXT_MAIN, bg=THEME_BG).pack(pady=(16, 4))
        tk.Label(dlg, text="ApexDrive App -> Settings -> Connection -> Scan QR",
                 font=("Segoe UI", 8), fg=THEME_TEXT_SUB, bg=THEME_BG).pack(pady=(0, 12))

        qr_box = tk.Frame(dlg, bg="#FFFFFF", padx=12, pady=12)
        qr_box.pack(pady=4)
        cv = tk.Canvas(qr_box, width=230, height=230, bg="#FFFFFF", highlightthickness=0)
        cv.pack()
        self._render_qr(target_canvas=cv, size=230)

        tk.Label(dlg, text=build_ws_url(self.selected_ip, self.ws_port),
                 font=("Consolas", 9, "bold"), fg=THEME_CYAN, bg=THEME_CARD,
                 padx=10, pady=6).pack(pady=12)

        tk.Button(dlg, text="Close", bg=THEME_ACCENT, fg="#FFFFFF",
                  font=("Segoe UI", 9, "bold"), relief=tk.FLAT, padx=18, pady=7,
                  command=dlg.destroy).pack()

    def _test_phone_ip(self):
        ip = self.ent_phone_ip.get().strip()
        if not ip:
            return
        self.lbl_ping_res.config(text=f"Checking route to {ip}...", fg=THEME_WARNING)

        def _check():
            ok, msg = probe_local_route(ip)
            color = THEME_SUCCESS if ok else (THEME_ERROR if msg.startswith("Could not") else THEME_TEXT_SUB)
            self.root.after(0, lambda: self.lbl_ping_res.config(text=msg, fg=color))

        threading.Thread(target=_check, daemon=True).start()

    def _install_driver(self):
        ok, msg = launch_vigembus_installer()
        self.lbl_status.config(text=msg, fg=THEME_SUCCESS if ok else THEME_ERROR)

    def _on_emergency_stop(self):
        self.hub.emergency_stop()
        self.lbl_status.config(text="Emergency Stop executed — all controls centered & released", fg=THEME_ERROR)

    def _toggle_demo_telemetry(self):
        self._demo_telemetry_active = not self._demo_telemetry_active
        self.btn_demo_telem.config(
            text="Stop Demo Telemetry" if self._demo_telemetry_active else "Test Demo Telemetry",
            bg=THEME_ACCENT if self._demo_telemetry_active else THEME_ELEVATED,
        )

    def _copy_logs(self):
        self.root.clipboard_clear()
        self.root.clipboard_append(self.txt_logs.get("1.0", "end"))
        self.lbl_status.config(text="Logs copied to clipboard", fg=THEME_SUCCESS)

    def _clear_logs(self):
        self._log_buffer.clear()
        self._last_log_snapshot = ""
        self.txt_logs.delete("1.0", "end")

    def _ui_tick(self):
        if not self._running:
            return
        try:
            connected, badge_text, detail_text = format_connected_summary(self.hub._clients)
            self.lbl_phone.config(
                text=badge_text,
                fg=THEME_SUCCESS if connected else THEME_TEXT_SUB,
            )
            self.lbl_device_detail.config(text=detail_text)

            st = self.hub._state
            self._draw_stick_pad(self.cv_left_stick, st.steering, st.left_stick_y, THEME_ACCENT)
            self.lbl_left_xy.config(text=f"X:{st.steering:+.2f}  Y:{st.left_stick_y:+.2f}")
            self._draw_stick_pad(self.cv_right_stick, st.right_stick_x, st.right_stick_y, THEME_CYAN)
            self.lbl_right_xy.config(text=f"X:{st.right_stick_x:+.2f}  Y:{st.right_stick_y:+.2f}")

            self.lbl_thr_val.config(text=f"{int(st.throttle * 100)}%")
            self._draw_bar(self.cv_throttle, st.throttle, THEME_SUCCESS)
            self.lbl_brk_val.config(text=f"{int(st.brake * 100)}%")
            self._draw_bar(self.cv_brake, st.brake, THEME_ERROR)
            self.lbl_clt_val.config(text=f"{int(st.clutch * 100)}%")
            self._draw_bar(self.cv_clutch, st.clutch, THEME_CYAN)

            for code, lbl in self.btn_labels.items():
                if is_button_active(st.buttons, code):
                    lbl.config(bg=THEME_ACCENT, fg="#FFFFFF")
                else:
                    lbl.config(bg=THEME_SURFACE, fg=THEME_TEXT_MUTED)

            if self._demo_telemetry_active:
                self.hub.broadcast_simulated_telemetry(time.monotonic())

            t = self.hub._combined_telemetry
            if t:
                self.lbl_telem_summary.config(text=format_telemetry_summary(t))

            snapshot = self._log_buffer.get_text()
            if snapshot != self._last_log_snapshot:
                self._last_log_snapshot = snapshot
                self.txt_logs.delete("1.0", "end")
                self.txt_logs.insert("1.0", snapshot)
                self.txt_logs.see("end")
        except Exception:
            pass
        self.root.after(50, self._ui_tick)

    def run(self):
        self.root.mainloop()

    def _on_close(self):
        self._running = False
        self.root.destroy()
