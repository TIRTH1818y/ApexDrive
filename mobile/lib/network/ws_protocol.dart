// lib/network/ws_protocol.dart
// ApexDrive F1 WebSocket protocol — version 1.0.
// All messages are JSON objects with a top-level "type" and "seq" field.

import 'dart:convert';

// ── Message types ─────────────────────────────────────────────────────────────
enum WsMsgType {
  // Phone → Hub
  controlState, // steering + pedal + button state, sent at high rate
  buttonEvent, // discrete press/release for a single button
  pairing, // initial pairing handshake
  heartbeat,
  layoutMeta, // layout id + name (not full layout)

  // Hub → Phone
  telemetry, // forwarded F1 25 UDP data
  pairingAck,
  heartbeatAck,
  error,
  connectionStatus,
}

// ── Base message ──────────────────────────────────────────────────────────────
abstract class WsMessage {
  final WsMsgType type;
  final int seq;
  final String protocolVersion;

  const WsMessage({
    required this.type,
    required this.seq,
    this.protocolVersion = '1.0',
  });

  Map<String, dynamic> toJsonMap();

  String toJson() => jsonEncode({
        'type': type.name,
        'seq': seq,
        'protocolVersion': protocolVersion,
        ...toJsonMap(),
      });

  static WsMessage fromJson(String raw) {
    final j = jsonDecode(raw) as Map<String, dynamic>;
    final typeName = j['type'] as String;
    final type = WsMsgType.values.firstWhere(
      (e) => e.name == typeName,
      orElse: () => WsMsgType.error,
    );
    final seq = (j['seq'] as num?)?.toInt() ?? 0;
    switch (type) {
      case WsMsgType.controlState:
        return ControlStateMsg.fromJsonMap(j, seq);
      case WsMsgType.buttonEvent:
        return ButtonEventMsg.fromJsonMap(j, seq);
      case WsMsgType.telemetry:
        return TelemetryMsg.fromJsonMap(j, seq);
      case WsMsgType.heartbeat:
        return HeartbeatMsg(seq: seq);
      case WsMsgType.heartbeatAck:
        return HeartbeatAckMsg(seq: seq);
      case WsMsgType.pairing:
        return PairingMsg.fromJsonMap(j, seq);
      case WsMsgType.pairingAck:
        return PairingAckMsg.fromJsonMap(j, seq);
      case WsMsgType.error:
        return ErrorMsg.fromJsonMap(j, seq);
      case WsMsgType.connectionStatus:
        return ConnectionStatusMsg.fromJsonMap(j, seq);
      case WsMsgType.layoutMeta:
        return LayoutMetaMsg.fromJsonMap(j, seq);
    }
  }
}

// ── Control state (high-frequency) ────────────────────────────────────────────
class ControlStateMsg extends WsMessage {
  final double steering; // Left Stick X / Steering (-1..1)
  final double leftStickY; // Left Stick Y (-1..1, +1 = Up/Forward)
  final double rightStickX; // Right Stick X (-1..1)
  final double rightStickY; // Right Stick Y (-1..1, +1 = Up)
  final double throttle; // Right Trigger RT / Gas (0..1)
  final double brake; // Left Trigger LT / Brake (0..1)
  final double clutch; // Clutch (0..1)
  final Map<String, bool> buttons; // action → pressed

  const ControlStateMsg({
    required super.seq,
    required this.steering,
    this.leftStickY = 0.0,
    this.rightStickX = 0.0,
    this.rightStickY = 0.0,
    required this.throttle,
    required this.brake,
    this.clutch = 0.0,
    required this.buttons,
  }) : super(type: WsMsgType.controlState);

  @override
  Map<String, dynamic> toJsonMap() => {
        'steering': steering,
        'leftStickY': leftStickY,
        'rightStickX': rightStickX,
        'rightStickY': rightStickY,
        'throttle': throttle,
        'brake': brake,
        'clutch': clutch,
        'buttons': buttons,
      };

  factory ControlStateMsg.fromJsonMap(Map<String, dynamic> j, int seq) =>
      ControlStateMsg(
        seq: seq,
        steering: (j['steering'] as num?)?.toDouble() ?? 0.0,
        leftStickY: (j['leftStickY'] as num?)?.toDouble() ?? 0.0,
        rightStickX: (j['rightStickX'] as num?)?.toDouble() ?? 0.0,
        rightStickY: (j['rightStickY'] as num?)?.toDouble() ?? 0.0,
        throttle: (j['throttle'] as num?)?.toDouble() ?? 0.0,
        brake: (j['brake'] as num?)?.toDouble() ?? 0.0,
        clutch: (j['clutch'] as num?)?.toDouble() ?? 0.0,
        buttons: (j['buttons'] as Map<String, dynamic>?)
                ?.map((k, v) => MapEntry(k, v as bool)) ??
            {},
      );
}

// ── Button event (discrete) ────────────────────────────────────────────────────
class ButtonEventMsg extends WsMessage {
  final String action;
  final bool pressed;

  const ButtonEventMsg({
    required super.seq,
    required this.action,
    required this.pressed,
  }) : super(type: WsMsgType.buttonEvent);

  @override
  Map<String, dynamic> toJsonMap() => {
        'action': action,
        'pressed': pressed,
      };

  factory ButtonEventMsg.fromJsonMap(Map<String, dynamic> j, int seq) =>
      ButtonEventMsg(
        seq: seq,
        action: j['action'] as String,
        pressed: j['pressed'] as bool,
      );
}

// ── Telemetry ──────────────────────────────────────────────────────────────────
class TelemetryMsg extends WsMessage {
  final Map<String, dynamic> data;

  const TelemetryMsg({required super.seq, required this.data})
      : super(type: WsMsgType.telemetry);

  @override
  Map<String, dynamic> toJsonMap() => {'data': data};

  factory TelemetryMsg.fromJsonMap(Map<String, dynamic> j, int seq) =>
      TelemetryMsg(seq: seq, data: j['data'] as Map<String, dynamic>? ?? {});
}

// ── Heartbeat ─────────────────────────────────────────────────────────────────
class HeartbeatMsg extends WsMessage {
  const HeartbeatMsg({required super.seq}) : super(type: WsMsgType.heartbeat);
  @override
  Map<String, dynamic> toJsonMap() => {};
}

class HeartbeatAckMsg extends WsMessage {
  const HeartbeatAckMsg({required super.seq})
      : super(type: WsMsgType.heartbeatAck);
  @override
  Map<String, dynamic> toJsonMap() => {};
}

// ── Pairing ───────────────────────────────────────────────────────────────────
class PairingMsg extends WsMessage {
  final String deviceName;
  final String? token;

  const PairingMsg({required super.seq, required this.deviceName, this.token})
      : super(type: WsMsgType.pairing);

  @override
  Map<String, dynamic> toJsonMap() => {
        'deviceName': deviceName,
        'token': token,
      };

  factory PairingMsg.fromJsonMap(Map<String, dynamic> j, int seq) => PairingMsg(
        seq: seq,
        deviceName: j['deviceName'] as String? ?? 'ApexDrive Mobile',
        token: j['token'] as String?,
      );
}

class PairingAckMsg extends WsMessage {
  final bool accepted;
  final String? token;
  final String? reason;

  const PairingAckMsg({
    required super.seq,
    required this.accepted,
    this.token,
    this.reason,
  }) : super(type: WsMsgType.pairingAck);

  @override
  Map<String, dynamic> toJsonMap() => {
        'accepted': accepted,
        'token': token,
        'reason': reason,
      };

  factory PairingAckMsg.fromJsonMap(Map<String, dynamic> j, int seq) =>
      PairingAckMsg(
        seq: seq,
        accepted: j['accepted'] as bool? ?? false,
        token: j['token'] as String?,
        reason: j['reason'] as String?,
      );
}

// ── Connection status ─────────────────────────────────────────────────────────
class ConnectionStatusMsg extends WsMessage {
  final bool virtualControllerActive;
  final bool telemetryActive;
  final String hubVersion;

  const ConnectionStatusMsg({
    required super.seq,
    required this.virtualControllerActive,
    required this.telemetryActive,
    required this.hubVersion,
  }) : super(type: WsMsgType.connectionStatus);

  @override
  Map<String, dynamic> toJsonMap() => {
        'virtualControllerActive': virtualControllerActive,
        'telemetryActive': telemetryActive,
        'hubVersion': hubVersion,
      };

  factory ConnectionStatusMsg.fromJsonMap(Map<String, dynamic> j, int seq) =>
      ConnectionStatusMsg(
        seq: seq,
        virtualControllerActive: j['virtualControllerActive'] as bool? ?? false,
        telemetryActive: j['telemetryActive'] as bool? ?? false,
        hubVersion: j['hubVersion'] as String? ?? '?',
      );
}

// ── Layout meta ───────────────────────────────────────────────────────────────
class LayoutMetaMsg extends WsMessage {
  final String layoutId;
  final String layoutName;

  const LayoutMetaMsg({
    required super.seq,
    required this.layoutId,
    required this.layoutName,
  }) : super(type: WsMsgType.layoutMeta);

  @override
  Map<String, dynamic> toJsonMap() => {
        'layoutId': layoutId,
        'layoutName': layoutName,
      };

  factory LayoutMetaMsg.fromJsonMap(Map<String, dynamic> j, int seq) =>
      LayoutMetaMsg(
        seq: seq,
        layoutId: j['layoutId'] as String,
        layoutName: j['layoutName'] as String,
      );
}

// ── Error ─────────────────────────────────────────────────────────────────────
class ErrorMsg extends WsMessage {
  final String code;
  final String message;

  const ErrorMsg(
      {required super.seq, required this.code, required this.message})
      : super(type: WsMsgType.error);

  @override
  Map<String, dynamic> toJsonMap() => {'code': code, 'message': message};

  factory ErrorMsg.fromJsonMap(Map<String, dynamic> j, int seq) => ErrorMsg(
        seq: seq,
        code: j['code'] as String? ?? 'UNKNOWN',
        message: j['message'] as String? ?? '',
      );
}
