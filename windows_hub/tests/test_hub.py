"""Unit and integration tests for ApexDrive F1 Windows Hub."""

import asyncio
import json
import os
import socket
import struct
import sys
import unittest

# Ensure hub is in import path
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "hub"))

import websockets
from server import ControllerState, VirtualGamepad, F125TelemetryParser, ApexDriveHub


class TestControllerState(unittest.TestCase):
    def test_default_values(self):
        state = ControllerState()
        self.assertEqual(state.steering, 0.0)
        self.assertEqual(state.throttle, 0.0)
        self.assertEqual(state.brake, 0.0)
        self.assertEqual(state.clutch, 0.0)
        self.assertEqual(len(state.buttons), 0)

    def test_reset(self):
        state = ControllerState(
            steering=0.5,
            left_stick_y=0.7,
            right_stick_x=-0.3,
            right_stick_y=0.4,
            throttle=1.0,
            brake=0.8,
            clutch=0.2,
            buttons={"btn_drs": True, "btn_gear_up": True},
        )
        state.reset()
        self.assertEqual(state.steering, 0.0)
        self.assertEqual(state.left_stick_y, 0.0)
        self.assertEqual(state.right_stick_x, 0.0)
        self.assertEqual(state.right_stick_y, 0.0)
        self.assertEqual(state.throttle, 0.0)
        self.assertEqual(state.brake, 0.0)
        self.assertEqual(state.clutch, 0.0)
        self.assertEqual(len(state.buttons), 0)


class TestVirtualGamepad(unittest.TestCase):
    def test_simulated_mode(self):
        gamepad = VirtualGamepad()
        self.assertIn(gamepad.is_real, [True, False])
        state = ControllerState(steering=0.2, throttle=0.7)
        # Should not raise exception
        gamepad.apply(state)
        gamepad.reset()

    def test_dual_stick_and_digital_trigger_aliases_apply(self):
        from unittest.mock import MagicMock

        gamepad = VirtualGamepad()
        mock_ctrl = MagicMock()
        gamepad._controller = mock_ctrl
        gamepad._active = True

        state = ControllerState(
            steering=0.5,
            left_stick_y=-0.5,
            right_stick_x=1.0,
            right_stick_y=0.25,
            buttons={
                "axis_throttle": True,
                "axis_brake": True,
                "btn_jump": True,
            },
        )
        gamepad.apply(state)

        mock_ctrl.left_joystick.assert_called_once_with(
            x_value=int(0.5 * 32767),
            y_value=int(-0.5 * 32767),
        )
        mock_ctrl.right_joystick.assert_called_once_with(
            x_value=32767,
            y_value=int(0.25 * 32767),
        )
        mock_ctrl.right_trigger.assert_called_once_with(value=255)
        mock_ctrl.left_trigger.assert_called_once_with(value=255)
        mock_ctrl.update.assert_called_once()


class TestF1TelemetryParser(unittest.TestCase):
    def setUp(self):
        self.parser = F125TelemetryParser()

    def test_short_packet_returns_none(self):
        self.assertIsNone(self.parser.parse(b"too_short"))

    def test_unknown_packet_returns_none(self):
        header = struct.pack(
            F125TelemetryParser.PACKET_HEADER_FMT_2025,
            2025,  # packetFormat
            25,    # gameYear
            1,     # gameMajor
            0,     # gameMinor
            1,     # packetVersion
            99,    # unknown packet ID
            123456789,
            10.5,
            100,
            1000,
            0,
            255,
        )
        self.assertIsNone(self.parser.parse(header))

    def test_car_telemetry_packet(self):
        player_idx = 0
        header = struct.pack(
            F125TelemetryParser.PACKET_HEADER_FMT_2025,
            2025,  # packetFormat
            25,    # gameYear
            1,     # gameMajor
            0,     # gameMinor
            1,     # packetVersion
            F125TelemetryParser.PKT_CAR_TELEMETRY,
            123456789,
            10.5,
            100,
            1000,
            player_idx,
            255,
        )
        car_entry_fmt = "<HfffBbHBBH4H4B4BH4f4B"
        car_entry = struct.pack(
            car_entry_fmt,
            285,   # speed
            0.95,  # throttle
            -0.15, # steer
            0.0,   # brake
            0,     # clutch
            6,     # gear (6th gear)
            11500, # rpm
            1,     # drs allowed
            0,     # revLightsPercent
            0,     # revLightsBitValue
            100, 100, 100, 100,
            90, 90, 90, 90,
            95, 95, 95, 95,
            105,
            23.0, 23.0, 23.0, 23.0,
            0, 0, 0, 0,
        )
        packet = header + car_entry * 22
        result = self.parser.parse(packet)
        self.assertIsNotNone(result)
        self.assertEqual(result["speed"], 285.0)
        self.assertAlmostEqual(result["throttle"], 0.95)
        self.assertAlmostEqual(result["steering"], -0.15)
        self.assertEqual(result["gear"], 6)  # Actual 6th gear
        self.assertEqual(result["rpm"], 11500.0)
        self.assertTrue(result["drsAllowed"])

    def test_f1_25_reverse_and_neutral_gear(self):
        """Verify reverse (-1) and neutral (0) gears parse accurately per F1 25 spec."""
        for expected_gear in (-1, 0, 1, 8):
            header = struct.pack(
                F125TelemetryParser.PACKET_HEADER_FMT_2025,
                2025, 25, 1, 0, 1,
                F125TelemetryParser.PKT_CAR_TELEMETRY,
                999999, 5.0, 10, 100, 0, 255,
            )
            car_entry_fmt = "<HfffBbHBBH4H4B4BH4f4B"
            car_entry = struct.pack(
                car_entry_fmt,
                150, 0.5, 0.0, 0.0, 0, expected_gear, 8000, 0,
                0, 0, 100, 100, 100, 100, 90, 90, 90, 90,
                95, 95, 95, 95, 105, 23.0, 23.0, 23.0, 23.0, 0, 0, 0, 0,
            )
            packet = header + car_entry * 22
            result = self.parser.parse(packet)
            self.assertIsNotNone(result)
            self.assertEqual(result["gear"], expected_gear)

    def test_f1_25_invalid_player_car_index(self):
        """Verify player index 255 (spectator/none) is safely handled without errors."""
        header = struct.pack(
            F125TelemetryParser.PACKET_HEADER_FMT_2025,
            2025, 25, 1, 0, 1,
            F125TelemetryParser.PKT_CAR_TELEMETRY,
            999999, 5.0, 10, 100, 255, 255,  # player_car_idx = 255
        )
        car_entry_fmt = "<HfffBbHBBH4H4B4BH4f4B"
        car_entry = struct.pack(
            car_entry_fmt,
            150, 0.5, 0.0, 0.0, 0, 1, 8000, 0,
            0, 0, 100, 100, 100, 100, 90, 90, 90, 90,
            95, 95, 95, 95, 105, 23.0, 23.0, 23.0, 23.0, 0, 0, 0, 0,
        )
        packet = header + car_entry * 22
        result = self.parser.parse(packet)
        self.assertIsNone(result)


class TestHubServerEndToEnd(unittest.IsolatedAsyncioTestCase):
    async def asyncSetUp(self):
        self.ws_port = 19731
        self.udp_port = 30777
        self.hub = ApexDriveHub(
            ws_port=self.ws_port,
            udp_port=self.udp_port,
            pairing_token="secret123",
        )
        self.hub_task = asyncio.create_task(self.hub.run())
        # Give server time to bind
        await asyncio.sleep(0.15)

    async def asyncTearDown(self):
        self.hub_task.cancel()
        try:
            await self.hub_task
        except asyncio.CancelledError:
            pass

    async def test_full_client_lifecycle_and_telemetry(self):
        uri = f"ws://127.0.0.1:{self.ws_port}/apex"
        async with websockets.connect(uri) as ws:
            # 1. First message from hub is connectionStatus
            init_msg_raw = await asyncio.wait_for(ws.recv(), timeout=2.0)
            init_msg = json.loads(init_msg_raw)
            self.assertEqual(init_msg["type"], "connectionStatus")
            self.assertIn("hubVersion", init_msg)

            # 2. Control messages before pairing must be rejected
            await ws.send(json.dumps({
                "type": "controlState",
                "seq": 1,
                "protocolVersion": "1.0",
                "steering": 0.5,
                "throttle": 0.5,
            }))
            err_raw = await asyncio.wait_for(ws.recv(), timeout=2.0)
            err = json.loads(err_raw)
            self.assertEqual(err["type"], "error")
            self.assertEqual(err["code"], "NOT_PAIRED")

            # 3. Pairing with invalid token must be rejected
            await ws.send(json.dumps({
                "type": "pairing",
                "seq": 2,
                "protocolVersion": "1.0",
                "deviceName": "TestPhone",
                "token": "wrong_token",
            }))
            rej_raw = await asyncio.wait_for(ws.recv(), timeout=2.0)
            rej = json.loads(rej_raw)
            self.assertEqual(rej["type"], "pairingAck")
            self.assertFalse(rej["accepted"])

            # 4. Pairing with valid token succeeds
            await ws.send(json.dumps({
                "type": "pairing",
                "seq": 3,
                "protocolVersion": "1.0",
                "deviceName": "TestPhone",
                "token": "secret123",
            }))
            ack_raw = await asyncio.wait_for(ws.recv(), timeout=2.0)
            ack = json.loads(ack_raw)
            self.assertEqual(ack["type"], "pairingAck")
            self.assertTrue(ack["accepted"])

            # 5. Heartbeat round-trip
            await ws.send(json.dumps({
                "type": "heartbeat",
                "seq": 4,
                "protocolVersion": "1.0",
            }))
            hb_raw = await asyncio.wait_for(ws.recv(), timeout=2.0)
            hb = json.loads(hb_raw)
            self.assertEqual(hb["type"], "heartbeatAck")

            # 6. Send controlState and check hub state & clamping
            await ws.send(json.dumps({
                "type": "controlState",
                "seq": 5,
                "protocolVersion": "1.0",
                "steering": -0.45,
                "leftStickY": 0.65,
                "rightStickX": -0.30,
                "rightStickY": 0.25,
                "throttle": 0.88,
                "brake": 0.0,
                "clutch": 0.0,
                "buttons": {"btn_drs": True, "btn_gear_up": False},
            }))
            await asyncio.sleep(0.05)
            self.assertAlmostEqual(self.hub._state.steering, -0.45)
            self.assertAlmostEqual(self.hub._state.left_stick_y, 0.65)
            self.assertAlmostEqual(self.hub._state.right_stick_x, -0.30)
            self.assertAlmostEqual(self.hub._state.right_stick_y, 0.25)
            self.assertAlmostEqual(self.hub._state.throttle, 0.88)
            self.assertTrue(self.hub._state.buttons["btn_drs"])

            # 7. Clamping out of range values
            await ws.send(json.dumps({
                "type": "controlState",
                "seq": 6,
                "protocolVersion": "1.0",
                "steering": 5.0,  # Out of range -> should clamp to 1.0
                "leftStickY": -3.0,
                "rightStickX": 2.5,
                "rightStickY": -2.5,
                "throttle": 2.0,  # Out of range -> should clamp to 1.0
                "brake": -1.0,    # Out of range -> should clamp to 0.0
                "clutch": 0.0,
                "buttons": {},
            }))
            await asyncio.sleep(0.05)
            self.assertEqual(self.hub._state.steering, 1.0)
            self.assertEqual(self.hub._state.left_stick_y, -1.0)
            self.assertEqual(self.hub._state.right_stick_x, 1.0)
            self.assertEqual(self.hub._state.right_stick_y, -1.0)
            self.assertEqual(self.hub._state.throttle, 1.0)
            self.assertEqual(self.hub._state.brake, 0.0)

            # 8. Button event and digital trigger aliases inside buttons
            await ws.send(json.dumps({
                "type": "controlState",
                "seq": 65,
                "protocolVersion": "1.0",
                "steering": 0.0,
                "throttle": 0.0,
                "brake": 0.0,
                "clutch": 0.0,
                "buttons": {
                    "btn_drs": True,
                    "axis_throttle": True,
                    "axis_brake": True,
                },
            }))
            await asyncio.sleep(0.05)
            self.assertTrue(self.hub._state.buttons.get("axis_throttle"))
            self.assertTrue(self.hub._state.buttons.get("axis_brake"))

            await ws.send(json.dumps({
                "type": "buttonEvent",
                "seq": 7,
                "protocolVersion": "1.0",
                "action": "btn_ers",
                "pressed": True,
            }))
            await asyncio.sleep(0.05)
            self.assertTrue(self.hub._state.buttons.get("btn_ers"))

            # 9. Send UDP Telemetry packet and verify broadcast over WebSocket
            header = struct.pack(
                F125TelemetryParser.PACKET_HEADER_FMT_2025,
                2025, 25, 1, 0, 1,
                F125TelemetryParser.PKT_CAR_TELEMETRY,
                123456789, 10.5, 100, 1000, 0, 255,
            )
            car_entry_fmt = "<HfffBbHBBH4H4B4BH4f4B"
            car_entry = struct.pack(
                car_entry_fmt,
                312, 1.0, 0.0, 0.0, 0, 7, 12200, 1,
                0, 0, 100, 100, 100, 100, 90, 90, 90, 90,
                95, 95, 95, 95, 105, 23.0, 23.0, 23.0, 23.0, 0, 0, 0, 0,
            )
            udp_packet = header + car_entry * 22

            udp_sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
            udp_sock.sendto(udp_packet, ("127.0.0.1", self.udp_port))
            udp_sock.close()

            telemetry_raw = await asyncio.wait_for(ws.recv(), timeout=2.0)
            telemetry_msg = json.loads(telemetry_raw)
            self.assertEqual(telemetry_msg["type"], "telemetry")
            self.assertEqual(telemetry_msg["data"]["speed"], 312.0)
            self.assertEqual(telemetry_msg["data"]["gear"], 7)

        # 10. When WebSocket closes, hub resets state to neutral
        await asyncio.sleep(0.1)
        self.assertEqual(self.hub._state.steering, 0.0)
        self.assertEqual(self.hub._state.throttle, 0.0)
        self.assertEqual(len(self.hub._state.buttons), 0)


class TestEmergencyStopAndObservers(unittest.TestCase):
    def test_emergency_stop_resets_inputs(self):
        hub = ApexDriveHub(ws_port=19800, udp_port=30800)
        hub._state.steering = 0.85
        hub._state.throttle = 1.0
        hub._state.brake = 0.5
        hub._state.buttons["btn_gear_up"] = True

        observed = []
        hub.add_state_listener(lambda st: observed.append((st.steering, st.throttle)))

        hub.emergency_stop()

        self.assertEqual(hub._state.steering, 0.0)
        self.assertEqual(hub._state.throttle, 0.0)
        self.assertEqual(hub._state.brake, 0.0)
        self.assertEqual(len(hub._state.buttons), 0)
        self.assertTrue(len(observed) >= 1)
        self.assertEqual(observed[-1], (0.0, 0.0))

    def test_telemetry_listener(self):
        hub = ApexDriveHub(ws_port=19801, udp_port=30801)
        received = []
        hub.add_telemetry_listener(lambda d: received.append(d))
        hub._notify_telemetry({"speed": 290.0, "gear": 6})
        self.assertEqual(len(received), 1)
        self.assertEqual(received[0]["speed"], 290.0)


class TestUiHelpersAndRedesignedGui(unittest.TestCase):
    def test_qr_payload_and_matrix(self):
        from ui_helpers import build_qr_matrix, build_qr_payload, build_ws_url

        url = build_ws_url("192.168.1.50", 9731)
        self.assertEqual(url, "ws://192.168.1.50:9731/apex")
        payload = json.loads(build_qr_payload("192.168.1.50", 9731, "tok"))
        self.assertEqual(payload["app"], "apexdrive")
        self.assertEqual(payload["ip"], "192.168.1.50")
        self.assertEqual(payload["port"], 9731)
        self.assertEqual(payload["token"], "tok")
        self.assertEqual(payload["url"], url)
        matrix = build_qr_matrix(json.dumps(payload))
        self.assertGreater(len(matrix), 20)
        self.assertEqual(len(matrix), len(matrix[0]))

    def test_button_alias_and_summary_helpers(self):
        from ui_helpers import (
            HubLogBuffer,
            format_telemetry_summary,
            is_button_active,
        )

        self.assertTrue(is_button_active({"btn_cross": True}, "btn_a"))
        self.assertTrue(is_button_active({"btn_shoot": True}, "btn_r2"))
        self.assertFalse(is_button_active({"btn_cross": True}, "btn_b"))

        idle = format_telemetry_summary({})
        self.assertIn("Idle", idle)
        live = format_telemetry_summary({"speed": 240, "gear": -1, "rpm": 9500, "drsAllowed": True})
        self.assertIn("240 km/h", live)
        self.assertIn("Gear R", live)
        self.assertIn("DRS ON", live)

        buf = HubLogBuffer(maxlen=5)
        import logging
        rec = logging.LogRecord("hub", logging.INFO, __file__, 1, "Connected OK", (), None)
        buf.emit(rec)
        self.assertIn("Connected OK", buf.get_text())
        buf.clear()
        self.assertEqual(buf.get_text(), "")

    def test_pyside_redesigned_window_renders_all_tabs(self):
        os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
        from gui import try_create_pyside_gui

        hub = ApexDriveHub(ws_port=19802, udp_port=30802)
        qt_cls = try_create_pyside_gui(hub, 19802, 30802, None)
        if qt_cls is None:
            self.skipTest("PySide6 not installed")

        from PySide6.QtWidgets import QApplication
        app = QApplication.instance() or QApplication([])
        win = qt_cls()
        self.assertFalse(win.windowIcon().isNull())
        self.assertFalse(win.windowIcon().pixmap(48, 48).isNull())
        self.assertEqual(win.tabs.count(), 3)
        self.assertEqual(win.tabs.tabText(0), "Connect")
        self.assertEqual(win.tabs.tabText(1), "Live Monitor")
        self.assertEqual(win.tabs.tabText(2), "Logs")

        hub._state.steering = 0.75
        hub._state.left_stick_y = -0.50
        hub._state.throttle = 0.80
        hub._state.buttons["btn_cross"] = True
        win._ui_tick()

        self.assertEqual(win.bar_throttle.value(), 80)
        self.assertTrue(win._btn_active_cache["btn_a"])

        win._on_emergency_stop()
        win._ui_tick()
        self.assertEqual(win.bar_throttle.value(), 0)
        self.assertFalse(win._btn_active_cache["btn_a"])
        win.close()
        app.processEvents()

    def test_tkinter_fallback_initializes_and_ticks(self):
        from gui_tk import TkSimpleHubGui
        from ui_helpers import find_hub_asset

        self.assertIsNotNone(find_hub_asset("apexdrive_banner.png"))
        self.assertIsNotNone(find_hub_asset("apexdrive.ico"))
        hub = ApexDriveHub(ws_port=19803, udp_port=30803)
        tk_win = TkSimpleHubGui(hub, 19803, 30803, None)
        tk_win.root.update_idletasks()
        tk_win._ui_tick()
        tk_win._on_close()


if __name__ == "__main__":
    unittest.main()
