// lib/network/ws_client.dart
// WebSocket client with heartbeat, reconnection, and pairing.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:web_socket_channel/io.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'ws_protocol.dart';
import '../core/models/app_settings.dart';
import '../core/providers.dart';

enum ConnectionState {
  disconnected,
  connecting,
  pairing,
  connected,
  error,
}

enum NotificationType { info, success, warning, error }

class AppNotification {
  final String title;
  final String message;
  final NotificationType type;
  final DateTime timestamp;

  AppNotification({
    required this.title,
    required this.message,
    this.type = NotificationType.info,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();
}

class WsClientState {
  final ConnectionState status;
  final String? errorMessage;
  final bool virtualControllerActive;
  final bool telemetryActive;
  final String hubVersion;
  final int latencyMs;

  const WsClientState({
    this.status = ConnectionState.disconnected,
    this.errorMessage,
    this.virtualControllerActive = false,
    this.telemetryActive = false,
    this.hubVersion = '?',
    this.latencyMs = 0,
  });

  WsClientState copyWith({
    ConnectionState? status,
    String? errorMessage,
    bool? virtualControllerActive,
    bool? telemetryActive,
    String? hubVersion,
    int? latencyMs,
  }) =>
      WsClientState(
        status: status ?? this.status,
        errorMessage: errorMessage ?? this.errorMessage,
        virtualControllerActive:
            virtualControllerActive ?? this.virtualControllerActive,
        telemetryActive: telemetryActive ?? this.telemetryActive,
        hubVersion: hubVersion ?? this.hubVersion,
        latencyMs: latencyMs ?? this.latencyMs,
      );

  bool get isConnected => status == ConnectionState.connected;
}

class WsClient extends Notifier<WsClientState> {
  WebSocketChannel? _channel;
  Timer? _heartbeatTimer;
  Timer? _reconnectTimer;
  Timer? _staleTimer;
  int _seq = 0;
  DateTime? _lastHeartbeatSent;
  AppSettings? _lastSettings;

  final _telemetryController = StreamController<TelemetryMsg>.broadcast();
  Stream<TelemetryMsg> get telemetryStream => _telemetryController.stream;

  final _notificationController = StreamController<AppNotification>.broadcast();
  Stream<AppNotification> get notificationStream =>
      _notificationController.stream;

  @override
  WsClientState build() {
    ref.onDispose(() {
      disconnect();
      _telemetryController.close();
      _notificationController.close();
    });
    return const WsClientState();
  }

  int get _nextSeq => ++_seq;

  void notify(AppNotification notification) {
    if (!_notificationController.isClosed) {
      _notificationController.add(notification);
    }
  }

  Future<void> connect(AppSettings settings) async {
    _lastSettings = settings;
    if (state.status == ConnectionState.connecting ||
        state.status == ConnectionState.connected) {
      return;
    }

    state =
        state.copyWith(status: ConnectionState.connecting, errorMessage: null);

    notify(AppNotification(
      title: 'Connecting',
      message:
          'Connecting to ApexDrive Hub at ${settings.pcAddress}:${settings.port}...',
      type: NotificationType.info,
    ));

    try {
      final host = settings.pcAddress.trim();
      final uri = Uri.parse('ws://$host:${settings.port}/apex');
      _channel = IOWebSocketChannel.connect(
        uri,
        connectTimeout: Duration(milliseconds: settings.connectionTimeoutMs),
        pingInterval: const Duration(seconds: 2),
      );

      _channel!.stream.listen(
        _onMessage,
        onError: _onError,
        onDone: _onDone,
      );

      // Send pairing handshake
      state = state.copyWith(status: ConnectionState.pairing);
      _send(PairingMsg(
        seq: _nextSeq,
        deviceName: 'ApexDrive Mobile',
        token: settings.pairingToken,
      ));

      _startStaleCheck(settings.connectionTimeoutMs);
    } catch (e) {
      final errStr = e.toString();
      state = state.copyWith(
        status: ConnectionState.error,
        errorMessage: errStr,
      );
      notify(AppNotification(
        title: 'Connection Error',
        message: 'Could not connect to ${settings.pcAddress}:${settings.port}',
        type: NotificationType.error,
      ));
      _scheduleReconnect();
    }
  }

  void disconnect({bool userInitiated = true}) {
    _cancelTimers();
    final wasConnected = state.isConnected;
    if (userInitiated) {
      _lastSettings = null;
    }
    _channel?.sink.close(WebSocketStatus.normalClosure);
    _channel = null;
    state = const WsClientState(status: ConnectionState.disconnected);

    if (wasConnected && !userInitiated) {
      notify(AppNotification(
        title: 'Disconnected',
        message: 'Lost connection to PC Hub. Reconnecting...',
        type: NotificationType.warning,
      ));
    }
  }

  void _scheduleReconnect() {
    final s = _lastSettings;
    if (s == null || !s.autoReconnect) return;
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 3), () {
      if (state.status == ConnectionState.disconnected ||
          state.status == ConnectionState.error) {
        connect(s);
      }
    });
  }

  void sendControlState(ControlStateMsg msg) {
    if (state.isConnected) _send(msg);
  }

  void sendButtonEvent(String action, bool pressed) {
    if (state.isConnected) {
      _send(ButtonEventMsg(seq: _nextSeq, action: action, pressed: pressed));
    }
  }

  void toggleHubDemo(bool enable) {
    if (state.isConnected) {
      try {
        _channel?.sink.add(jsonEncode({
          'type': 'toggleDemoTelemetry',
          'enable': enable,
        }));
      } catch (_) {}
    }
  }

  void _send(WsMessage msg) {
    try {
      _channel?.sink.add(msg.toJson());
    } catch (_) {}
  }

  void _onMessage(dynamic raw) {
    _resetStaleCheck();
    try {
      final String text;
      if (raw is String) {
        text = raw;
      } else if (raw is List<int>) {
        text = utf8.decode(raw);
      } else {
        text = raw.toString();
      }

      final msg = WsMessage.fromJson(text);
      switch (msg.type) {
        case WsMsgType.pairingAck:
          final ack = msg as PairingAckMsg;
          if (ack.accepted) {
            state = state.copyWith(
              status: ConnectionState.connected,
              errorMessage: null,
            );
            _startHeartbeat(_lastSettings?.heartbeatIntervalMs ?? 1000);
            notify(AppNotification(
              title: 'Hub Connected',
              message:
                  'Paired successfully with ApexDrive Hub v${state.hubVersion}',
              type: NotificationType.success,
            ));
            if (ack.token != null && ack.token!.isNotEmpty) {
              final s = _lastSettings;
              if (s != null && s.pairingToken != ack.token) {
                ref.read(settingsProvider.notifier).update(
                      s.copyWith(pairingToken: ack.token),
                    );
              }
            }
          } else {
            final reason = ack.reason ?? 'Pairing rejected by PC Hub';
            state = state.copyWith(
              status: ConnectionState.error,
              errorMessage: reason,
            );
            notify(AppNotification(
              title: 'Pairing Rejected',
              message: reason,
              type: NotificationType.error,
            ));
            disconnect(userInitiated: false);
          }
        case WsMsgType.heartbeatAck:
          final now = DateTime.now();
          if (_lastHeartbeatSent != null) {
            final latency = now.difference(_lastHeartbeatSent!).inMilliseconds;
            state = state.copyWith(latencyMs: latency);
          }
        case WsMsgType.telemetry:
          _telemetryController.add(msg as TelemetryMsg);
        case WsMsgType.connectionStatus:
          final cs = msg as ConnectionStatusMsg;
          state = state.copyWith(
            virtualControllerActive: cs.virtualControllerActive,
            telemetryActive: cs.telemetryActive,
            hubVersion: cs.hubVersion,
          );
        case WsMsgType.error:
          final err = msg as ErrorMsg;
          state = state.copyWith(errorMessage: err.message);
          notify(AppNotification(
            title: 'Hub Error',
            message: err.message,
            type: NotificationType.error,
          ));
        default:
          break;
      }
    } catch (_) {}
  }

  void _onError(Object err) {
    state = state.copyWith(
      status: ConnectionState.error,
      errorMessage: err.toString(),
    );
    notify(AppNotification(
      title: 'Connection Lost',
      message: 'Network error communicating with PC Hub',
      type: NotificationType.error,
    ));
    _cancelTimers();
    _scheduleReconnect();
  }

  void _onDone() {
    _cancelTimers();
    if (state.status != ConnectionState.disconnected) {
      state = state.copyWith(status: ConnectionState.disconnected);
      notify(AppNotification(
        title: 'Hub Disconnected',
        message: 'Connection closed by remote host',
        type: NotificationType.warning,
      ));
    }
    _scheduleReconnect();
  }

  void _startHeartbeat(int intervalMs) {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(Duration(milliseconds: intervalMs), (_) {
      _lastHeartbeatSent = DateTime.now();
      _send(HeartbeatMsg(seq: _nextSeq));
    });
  }

  void _startStaleCheck(int timeoutMs) {
    _staleTimer?.cancel();
    _staleTimer = Timer(Duration(milliseconds: timeoutMs), () {
      if (state.status == ConnectionState.connecting ||
          state.status == ConnectionState.pairing) {
        state = state.copyWith(
          status: ConnectionState.error,
          errorMessage: 'Connection timed out',
        );
        notify(AppNotification(
          title: 'Connection Timeout',
          message: 'Hub did not respond within ${timeoutMs ~/ 1000}s',
          type: NotificationType.error,
        ));
        _cancelTimers();
        _scheduleReconnect();
      }
    });
  }

  void _resetStaleCheck() {
    _staleTimer?.cancel();
  }

  void _cancelTimers() {
    _heartbeatTimer?.cancel();
    _reconnectTimer?.cancel();
    _staleTimer?.cancel();
    _heartbeatTimer = null;
    _reconnectTimer = null;
    _staleTimer = null;
  }

  void dispose() {
    disconnect();
    _telemetryController.close();
    _notificationController.close();
  }
}

final wsClientProvider =
    NotifierProvider<WsClient, WsClientState>(WsClient.new);
