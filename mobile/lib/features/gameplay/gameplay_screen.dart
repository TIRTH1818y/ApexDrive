// lib/features/gameplay/gameplay_screen.dart
// Live ergonomic landscape controller screen supporting dual analog sticks,
// analog triggers/pedals, touch & gyro wheel steering, and universal XInput buttons.

import 'dart:async';
import 'package:flutter/material.dart' hide ConnectionState;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sensors_plus/sensors_plus.dart';
import '../../core/models/app_settings.dart';
import '../../core/models/control_type.dart';
import '../../core/models/layout_model.dart';
import '../../core/providers.dart';
import '../../core/services/gyro_steering_processor.dart';
import '../../core/services/steering_input_manager.dart';
import '../../network/ws_client.dart';
import '../../network/ws_protocol.dart';
import '../../theme/app_theme.dart';
import '../controls/control_renderer.dart';
import '../qr/qr_scanner_modal.dart';

class GameplayScreen extends ConsumerStatefulWidget {
  final String? layoutId;
  const GameplayScreen({super.key, this.layoutId});

  @override
  ConsumerState<GameplayScreen> createState() => _GameplayScreenState();
}

class _GameplayScreenState extends ConsumerState<GameplayScreen>
    with WidgetsBindingObserver {
  // Controller state (Full Xbox 360 XInput axis + buttons)
  double _steering = 0.0; // Left Stick X (-1..1)
  double _leftStickY = 0.0; // Left Stick Y (-1..1, +1 = Up)
  double _rightStickX = 0.0; // Right Stick X (-1..1)
  double _rightStickY = 0.0; // Right Stick Y (-1..1, +1 = Up)
  double _throttle = 0.0; // RT (0..1)
  double _brake = 0.0; // LT (0..1)
  double _clutch = 0.0; // Clutch (0..1)
  final Map<String, bool> _buttons = {};

  // Steering Manager & Gyroscope motion steering
  final _steeringManager = SteeringInputManager();
  final _gyroProcessor = GyroSteeringProcessor();
  final _gyroWheelSteerNotifier = ValueNotifier<double?>(null);
  StreamSubscription<AccelerometerEvent>? _sensorSub;
  bool _sensorsAvailable = true;
  int _lastSensorUpdateMs = 0;

  // High-frequency send timer (60 Hz)
  Timer? _sendTimer;
  int _seq = 0;

  // UI flags
  bool _dashboardVisible = true;
  bool _quickSettingsOpen = false;
  bool _hudCollapsed = false;

  @override
  void initState() {
    super.initState();
    _enforceLandscape();
    WidgetsBinding.instance.addObserver(this);

    final settings = ref.read(settingsProvider);
    _dashboardVisible = settings.dashboardVisible;
    _steeringManager.setGyroEnabled(settings.gyroSteeringEnabled);

    final activeLayout = _resolveTargetLayout(ref.read(layoutStoreProvider));
    _steeringManager.configureForLayout(activeLayout);

    _startSendLoop();
    if (settings.gyroSteeringEnabled) {
      _startSensorStream();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _enforceLandscape();
      if (widget.layoutId != null &&
          ref.read(activeLayoutIdProvider) != widget.layoutId) {
        ref.read(activeLayoutIdProvider.notifier).state = widget.layoutId!;
      }
      final currentSettings = ref.read(settingsProvider);
      if (currentSettings.autoReconnect) {
        ref.read(wsClientProvider.notifier).connect(currentSettings);
      }
    });
  }

  LayoutModel _resolveTargetLayout(Map<String, LayoutModel> allLayouts) {
    final targetId = widget.layoutId ?? ref.read(activeLayoutIdProvider);
    return allLayouts[targetId] ??
        LayoutModel.factoryById(targetId) ??
        ref.read(activeLayoutProvider) ??
        LayoutModel.defaultLayout();
  }

  void _startSensorStream() {
    if (_sensorSub != null) return;
    try {
      _sensorSub = accelerometerEventStream().listen(
        (event) {
          final settings = ref.read(settingsProvider);
          if (!settings.gyroSteeringEnabled || !mounted) {
            _stopSensorStream();
            return;
          }

          final now = DateTime.now().millisecondsSinceEpoch;
          if (now - _lastSensorUpdateMs < 14) return; // ~60-70Hz rate limit
          _lastSensorUpdateMs = now;

          final tilt = GyroSteeringProcessor.calculateTiltDegrees(
            x: event.x,
            y: event.y,
            z: event.z,
          );
          final steer = _gyroProcessor.processTilt(
            rawTiltDegrees: tilt,
            settings: settings,
          );

          _steeringManager.onGyroUpdate(steer);
          _gyroWheelSteerNotifier.value = steer;
          _steering = _steeringManager.currentSteering;
        },
        onError: (e) {
          debugPrint('Accelerometer stream error: $e');
          _stopSensorStream();
        },
        cancelOnError: false,
      );
      _sensorsAvailable = true;
    } catch (e) {
      debugPrint('Could not start accelerometer stream: $e');
      _sensorsAvailable = false;
    }
  }

  void _stopSensorStream() {
    _sensorSub?.cancel();
    _sensorSub = null;
    _gyroWheelSteerNotifier.value = null;
    _steeringManager.onGyroUpdate(0.0);
    _steering = _steeringManager.currentSteering;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _enforceLandscape();
  }

  void _enforceLandscape() {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  void _restorePreviousOrientation() {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  @override
  void dispose() {
    _sendTimer?.cancel();
    _stopSensorStream();
    _gyroWheelSteerNotifier.dispose();
    WidgetsBinding.instance.removeObserver(this);
    _restorePreviousOrientation();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _releaseAll();
      _stopSensorStream();
    } else {
      _enforceLandscape();
      final settings = ref.read(settingsProvider);
      if (settings.gyroSteeringEnabled) {
        _startSensorStream();
      }
    }
  }

  void _startSendLoop() {
    const rateHz = 60;
    _sendTimer = Timer.periodic(
      Duration(milliseconds: (1000 / rateHz).round()),
      (_) => _sendState(),
    );
  }

  void _sendState() {
    if (!mounted) return;
    final msg = ControlStateMsg(
      seq: ++_seq,
      steering: _steering,
      leftStickY: _leftStickY,
      rightStickX: _rightStickX,
      rightStickY: _rightStickY,
      throttle: _throttle,
      brake: _brake,
      clutch: _clutch,
      buttons: Map.from(_buttons),
    );
    ref.read(wsClientProvider.notifier).sendControlState(msg);
  }

  void _releaseAll() => _resetInputs(callSetState: true);

  void _resetInputs({required bool callSetState}) {
    _steeringManager.reset();
    _gyroWheelSteerNotifier.value = null;
    if (callSetState && mounted) {
      setState(() {
        _steering = 0.0;
        _leftStickY = 0.0;
        _rightStickX = 0.0;
        _rightStickY = 0.0;
        _throttle = 0.0;
        _brake = 0.0;
        _clutch = 0.0;
        _buttons.clear();
      });
    } else {
      _steering = 0.0;
      _leftStickY = 0.0;
      _rightStickX = 0.0;
      _rightStickY = 0.0;
      _throttle = 0.0;
      _brake = 0.0;
      _clutch = 0.0;
      _buttons.clear();
    }
    _sendState();
  }

  void _onAnalogue(ControlDefinition def, double value) {
    final action = def.behaviour.gamepadAction;
    switch (action) {
      case 'axis_steer':
        _steering = value;
      case 'axis_throttle':
        _throttle = value;
      case 'axis_brake':
        _brake = value;
      case 'axis_clutch':
        _clutch = value;
    }
  }

  void _onButton(ControlDefinition def, bool pressed) {
    final action = def.behaviour.gamepadAction;
    if (action == null) return;

    if (action == 'axis_throttle') {
      _throttle = pressed ? 1.0 : 0.0;
      _buttons['btn_rt'] = pressed;
      _sendState();
      return;
    }
    if (action == 'axis_brake') {
      _brake = pressed ? 1.0 : 0.0;
      _buttons['btn_lt'] = pressed;
      _sendState();
      return;
    }
    if (action == 'axis_left_stick' || action == 'axis_steer') {
      _buttons['btn_l3'] = pressed;
      ref.read(wsClientProvider.notifier).sendButtonEvent('btn_l3', pressed);
      return;
    }
    if (action == 'axis_right_stick' || action == 'look') {
      _buttons['btn_r3'] = pressed;
      ref.read(wsClientProvider.notifier).sendButtonEvent('btn_r3', pressed);
      return;
    }

    _buttons[action] = pressed;
    ref.read(wsClientProvider.notifier).sendButtonEvent(action, pressed);
  }

  bool _isRightStick(ControlDefinition def) {
    final action = def.behaviour.gamepadAction;
    return def.type == ControlType.joystickRight ||
        action == 'axis_right_stick' ||
        action == 'look';
  }

  bool _isLeftStick(ControlDefinition def) {
    final action = def.behaviour.gamepadAction;
    return def.type == ControlType.joystickLeft ||
        def.type == ControlType.virtualJoystick ||
        action == 'axis_left_stick' ||
        (action == 'axis_steer' && def.type != ControlType.steeringWheel);
  }

  Future<void> _openEditor() async {
    final allLayouts = ref.read(layoutStoreProvider);
    final active = _resolveTargetLayout(allLayouts);
    ref.read(activeLayoutIdProvider.notifier).state = active.id;
    final settings = ref.read(settingsProvider);
    ref.read(settingsProvider.notifier).update(
          settings.copyWith(defaultLayoutId: active.id),
        );
    try {
      await Future.wait([
        SystemChrome.setPreferredOrientations([
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ]),
        SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky),
      ]).timeout(const Duration(milliseconds: 60));
    } catch (_) {}
    if (mounted) {
      context.go('/editor?layoutId=${Uri.encodeComponent(active.id)}');
    }
  }

  void _exitToHome() {
    _releaseAll();
    _stopSensorStream();
    _restorePreviousOrientation();
    if (mounted) {
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final allLayouts = ref.watch(layoutStoreProvider);
    final selectedId = widget.layoutId ?? ref.watch(activeLayoutIdProvider);
    final layout = allLayouts[selectedId] ??
        LayoutModel.factoryById(selectedId) ??
        ref.watch(activeLayoutProvider) ??
        LayoutModel.defaultLayout();

    // Prevent portrait-mode flickering: wait until landscape orientation & width are applied
    final media = MediaQuery.of(context);
    final isLandscapeReady = media.orientation == Orientation.landscape &&
        media.size.width >= media.size.height;
    if (!isLandscapeReady) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _enforceLandscape();
      });
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) _exitToHome();
        },
        child: Scaffold(
          backgroundColor: AppTheme.background,
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(color: AppTheme.accent),
                    const SizedBox(height: 18),
                    Text(
                      'Loading ${layout.name}...',
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Switching to landscape controller mode',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 13,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    TextButton.icon(
                      onPressed: _exitToHome,
                      icon: const Icon(Icons.arrow_back_rounded, size: 18),
                      label: const Text('Back to Home'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final telemetry = ref.watch(telemetryProvider);
    final settings = ref.watch(settingsProvider);
    final connState = ref.watch(wsClientProvider);
    final isDemo = ref.watch(demoTelemetryActiveProvider);

    ref.listen<AppSettings>(settingsProvider, (prev, next) {
      if (prev?.gyroSteeringEnabled != next.gyroSteeringEnabled) {
        _steeringManager.setGyroEnabled(next.gyroSteeringEnabled);
        if (next.gyroSteeringEnabled) {
          _startSensorStream();
        } else {
          _stopSensorStream();
        }
      }
    });

    ref.listen<LayoutModel?>(activeLayoutProvider, (prev, next) {
      _steeringManager.configureForLayout(next);
      if (prev?.id != next?.id) {
        _resetInputs(callSetState: false);
      }
    });

    ref.listen<WsClientState>(wsClientProvider, (prev, next) {
      if (prev?.isConnected == true && !next.isConnected) {
        _releaseAll();
      }
    });

    _steeringManager.configureForLayout(layout);
    _steeringManager.setGyroEnabled(settings.gyroSteeringEnabled);

    final showDashboard = _dashboardVisible && settings.dashboardVisible;
    final hideOptional = settings.hideOptionalControls;
    final rawControls = layout.controls;
    final controls = rawControls.where((c) {
      if (!showDashboard &&
          (c.type.isDashboard || c.type == ControlType.centralDashboard)) {
        return false;
      }
      if (hideOptional && c.type.isOptional) {
        return false;
      }
      return true;
    }).toList();

    final switcherLayouts = [
      allLayouts['classic_gamepad'] ?? LayoutModel.classicGamepad(),
      allLayouts['racing_controller'] ?? LayoutModel.racingController(),
      allLayouts['fps_controller'] ?? LayoutModel.fpsController(),
      ...allLayouts.values.where(LayoutStoreNotifier.isUserCustomLayout),
    ];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _exitToHome();
      },
      child: Scaffold(
        backgroundColor: AppTheme.background,
        body: SafeArea(
          top: false,
          bottom: false,
          left: true,
          right: true,
          child: Stack(
            children: [
              // ── Main Ergonomic Control Canvas ──────────────────────────────
              Positioned.fill(
                child: LayoutCanvas(
                  controls: controls,
                  editMode: false,
                  telemetry: telemetry,
                  speedInMph: settings.speedInMph,
                  externalSteerNotifierProvider: (def) {
                    if (settings.gyroSteeringEnabled &&
                        (def.behaviour.useGyro ||
                            def.id == 'wheel_gyro' ||
                            def.type == ControlType.steeringWheel ||
                            def.id.contains('wheel'))) {
                      return _gyroWheelSteerNotifier;
                    }
                    return null;
                  },
                  maxAngleDegrees: settings.steeringMaxAngle,
                  onAnalogue: (id, v) {
                    final def = controls.cast<ControlDefinition?>().firstWhere(
                          (c) => c?.id == id,
                          orElse: () => null,
                        );
                    if (def == null) return;
                    if (def.type == ControlType.steeringWheel) {
                      _steeringManager.onWheelMove(v, isTouching: true);
                      _steering = _steeringManager.currentSteering;
                      _sendState();
                    } else if (!_isLeftStick(def) && !_isRightStick(def)) {
                      _onAnalogue(def, v);
                    }
                  },
                  onVector: (id, vx, vy) {
                    final def = controls.cast<ControlDefinition?>().firstWhere(
                          (c) => c?.id == id,
                          orElse: () => null,
                        );
                    if (def == null) return;
                    if (_isRightStick(def)) {
                      _rightStickX = vx;
                      _rightStickY = -vy; // Upward drag -> positive XInput Y
                      _sendState();
                    } else if (_isLeftStick(def)) {
                      _steeringManager.onJoystickMove(vx, isTouching: true);
                      _steering = _steeringManager.currentSteering;
                      _leftStickY = def.behaviour.gamepadAction == 'axis_steer'
                          ? 0.0
                          : -vy;
                      _sendState();
                    }
                  },
                  onInteractionChanged: (id, isInteracting) {
                    final def = controls.cast<ControlDefinition?>().firstWhere(
                          (c) => c?.id == id,
                          orElse: () => null,
                        );
                    if (def == null) return;
                    if (def.type == ControlType.steeringWheel) {
                      _steeringManager.onWheelMove(
                        isInteracting ? _steeringManager.wheelSteer : 0.0,
                        isTouching: isInteracting,
                      );
                      _steering = _steeringManager.currentSteering;
                      _sendState();
                    } else if (_isRightStick(def)) {
                      if (!isInteracting) {
                        _rightStickX = 0.0;
                        _rightStickY = 0.0;
                        _sendState();
                      }
                    } else if (_isLeftStick(def)) {
                      _steeringManager.onJoystickMove(
                        isInteracting ? _steeringManager.joystickSteer : 0.0,
                        isTouching: isInteracting,
                      );
                      _steering = _steeringManager.currentSteering;
                      if (!isInteracting) {
                        _leftStickY = 0.0;
                      }
                      _sendState();
                    }
                  },
                  onButton: (id, pressed) {
                    final def = controls.cast<ControlDefinition?>().firstWhere(
                          (c) => c?.id == id,
                          orElse: () => null,
                        );
                    if (def == null) return;
                    _onButton(def, pressed);
                  },
                  onButtonAction: (id, action, pressed) {
                    _buttons[action] = pressed;
                    ref
                        .read(wsClientProvider.notifier)
                        .sendButtonEvent(action, pressed);
                  },
                  onDpad: (id, direction, pressed) {
                    final action = 'dpad_$direction';
                    _buttons[action] = pressed;
                    if (direction == 'left' || direction == 'right') {
                      double val = 0.0;
                      if (pressed) {
                        val = direction == 'left' ? -1.0 : 1.0;
                      }
                      _steeringManager.onDpadMove(val, isPressed: pressed);
                      _steering = _steeringManager.currentSteering;
                    }
                    ref
                        .read(wsClientProvider.notifier)
                        .sendButtonEvent(action, pressed);
                  },
                ),
              ),

              // ── Clean Unobtrusive Top-Center Floating HUD Pill ──────────────
              Positioned(
                top: 6,
                left: 0,
                right: 0,
                child: Center(
                  child: _hudCollapsed
                      ? GestureDetector(
                          onTap: () => setState(() => _hudCollapsed = false),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppTheme.surface.withValues(alpha: 0.92),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: AppTheme.border),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _ConnectionDot(state: connState),
                                const SizedBox(width: 6),
                                const Icon(Icons.keyboard_arrow_down_rounded,
                                    size: 16, color: AppTheme.textSecondary),
                              ],
                            ),
                          ),
                        )
                      : Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppTheme.surface.withValues(alpha: 0.94),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: AppTheme.border),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Exit Home
                              InkWell(
                                onTap: _exitToHome,
                                borderRadius: BorderRadius.circular(16),
                                child: const Padding(
                                  padding: EdgeInsets.all(4),
                                  child: Icon(Icons.home_outlined,
                                      size: 17, color: AppTheme.textSecondary),
                                ),
                              ),
                              const SizedBox(width: 4),
                              // Connection pill
                              GestureDetector(
                                onTap: () {
                                  if (!connState.isConnected) {
                                    final s = ref.read(settingsProvider);
                                    ref
                                        .read(wsClientProvider.notifier)
                                        .connect(s);
                                  } else {
                                    setState(() => _quickSettingsOpen =
                                        !_quickSettingsOpen);
                                  }
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: connState.isConnected
                                        ? AppTheme.success
                                            .withValues(alpha: 0.14)
                                        : AppTheme.warning
                                            .withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _ConnectionDot(state: connState),
                                      const SizedBox(width: 5),
                                      Text(
                                        connState.isConnected
                                            ? '${connState.latencyMs}ms'
                                            : 'Offline',
                                        style: TextStyle(
                                          color: connState.isConnected
                                              ? AppTheme.success
                                              : AppTheme.warning,
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),

                              // Active layout switcher popup
                              PopupMenuButton<String>(
                                tooltip: 'Switch Controller Layout',
                                color: AppTheme.surfaceCard,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  side:
                                      const BorderSide(color: AppTheme.border),
                                ),
                                onSelected: (id) {
                                  HapticFeedback.lightImpact();
                                  ref
                                      .read(activeLayoutIdProvider.notifier)
                                      .state = id;
                                  final s = ref.read(settingsProvider);
                                  ref.read(settingsProvider.notifier).update(
                                        s.copyWith(defaultLayoutId: id),
                                      );
                                  if (widget.layoutId != null &&
                                      widget.layoutId != id) {
                                    context.go(
                                        '/drive?layoutId=${Uri.encodeComponent(id)}');
                                  }
                                },
                                itemBuilder: (_) => [
                                  ...switcherLayouts.map((l) {
                                    final sel = l.id == layout.id;
                                    return PopupMenuItem<String>(
                                      value: l.id,
                                      child: Row(
                                        children: [
                                          Icon(
                                            sel
                                                ? Icons.check_circle_rounded
                                                : Icons.gamepad_outlined,
                                            size: 16,
                                            color: sel
                                                ? Theme.of(context)
                                                    .colorScheme
                                                    .primary
                                                : AppTheme.textMuted,
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            l.name,
                                            style: TextStyle(
                                              color: sel
                                                  ? AppTheme.textPrimary
                                                  : AppTheme.textSecondary,
                                              fontSize: 13,
                                              fontWeight: sel
                                                  ? FontWeight.w700
                                                  : FontWeight.normal,
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  }),
                                ],
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      layout.name,
                                      style: const TextStyle(
                                        color: AppTheme.textPrimary,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const Icon(Icons.arrow_drop_down_rounded,
                                        size: 16,
                                        color: AppTheme.textSecondary),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 4),

                              // Quick Gyro Toggle
                              InkWell(
                                onTap: () {
                                  if (!_sensorsAvailable) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                            'Motion sensors unavailable on this device'),
                                      ),
                                    );
                                    return;
                                  }
                                  final next = !settings.gyroSteeringEnabled;
                                  ref.read(settingsProvider.notifier).update(
                                        settings.copyWith(
                                            gyroSteeringEnabled: next),
                                      );
                                },
                                borderRadius: BorderRadius.circular(14),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 7, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: settings.gyroSteeringEnabled
                                        ? Theme.of(context)
                                            .colorScheme
                                            .primary
                                            .withValues(alpha: 0.2)
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    Icons.screen_rotation_rounded,
                                    size: 15,
                                    color: settings.gyroSteeringEnabled
                                        ? Theme.of(context).colorScheme.primary
                                        : AppTheme.textMuted,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 2),

                              // Quick Settings Button
                              InkWell(
                                onTap: () => setState(() =>
                                    _quickSettingsOpen = !_quickSettingsOpen),
                                borderRadius: BorderRadius.circular(14),
                                child: Padding(
                                  padding: const EdgeInsets.all(4),
                                  child: Icon(
                                    Icons.settings,
                                    size: 17,
                                    color: _quickSettingsOpen
                                        ? Theme.of(context).colorScheme.primary
                                        : AppTheme.textPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 2),

                              // Collapse HUD
                              InkWell(
                                onTap: () =>
                                    setState(() => _hudCollapsed = true),
                                borderRadius: BorderRadius.circular(14),
                                child: const Padding(
                                  padding: EdgeInsets.all(4),
                                  child: Icon(Icons.keyboard_arrow_up_rounded,
                                      size: 16, color: AppTheme.textMuted),
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
              ),

              // ── Quick Settings Side Drawer Overlay ─────────────────────────
              if (_quickSettingsOpen)
                Positioned(
                  top: 44,
                  right: 12,
                  bottom: 12,
                  child: _QuickSettingsOverlay(
                    dashboardVisible:
                        _dashboardVisible && settings.dashboardVisible,
                    gyroEnabled: settings.gyroSteeringEnabled,
                    isDemo: isDemo,
                    isConnected: connState.isConnected,
                    driverActive: connState.virtualControllerActive,
                    onToggleGyro: () {
                      final next = !settings.gyroSteeringEnabled;
                      ref.read(settingsProvider.notifier).update(
                            settings.copyWith(gyroSteeringEnabled: next),
                          );
                    },
                    onCalibrateGyro: () {
                      final offset = _gyroProcessor.lastRawTilt;
                      ref.read(settingsProvider.notifier).update(
                            settings.copyWith(gyroCalibrationOffset: offset),
                          );
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                              'Gyro zero calibrated (${offset.toStringAsFixed(1)}°)'),
                          duration: const Duration(seconds: 1),
                        ),
                      );
                    },
                    onToggleDemo: () {
                      final nextDemo = !isDemo;
                      ref.read(demoTelemetryActiveProvider.notifier).state =
                          nextDemo;
                      ref
                          .read(wsClientProvider.notifier)
                          .toggleHubDemo(nextDemo);
                    },
                    onToggleDashboard: () {
                      final next =
                          !(_dashboardVisible && settings.dashboardVisible);
                      setState(() => _dashboardVisible = next);
                      ref.read(settingsProvider.notifier).update(
                            settings.copyWith(dashboardVisible: next),
                          );
                    },
                    onClose: () => setState(() => _quickSettingsOpen = false),
                    onScanQr: () {
                      setState(() => _quickSettingsOpen = false);
                      QrScannerModal.show(context);
                    },
                    onDisconnect: () {
                      ref.read(wsClientProvider.notifier).disconnect();
                      setState(() => _quickSettingsOpen = false);
                    },
                    onConnect: () {
                      final s = ref.read(settingsProvider);
                      ref.read(wsClientProvider.notifier).connect(s);
                      setState(() => _quickSettingsOpen = false);
                    },
                    onEmergencyStop: () {
                      _releaseAll();
                      ref
                          .read(wsClientProvider.notifier)
                          .sendButtonEvent('emergency_stop', true);
                    },
                    onOpenEditor: _openEditor,
                    onExitHome: _exitToHome,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ConnectionDot extends StatelessWidget {
  final WsClientState state;
  const _ConnectionDot({required this.state});

  @override
  Widget build(BuildContext context) {
    final Color color;
    switch (state.status) {
      case ConnectionState.connected:
        color =
            state.virtualControllerActive ? AppTheme.success : AppTheme.warning;
      case ConnectionState.connecting:
      case ConnectionState.pairing:
        color = AppTheme.warning;
      case ConnectionState.error:
        color = AppTheme.error;
      case ConnectionState.disconnected:
        color = AppTheme.textMuted;
    }
    return Container(
      width: 7,
      height: 7,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _QuickSettingsOverlay extends StatelessWidget {
  final bool dashboardVisible;
  final bool gyroEnabled;
  final bool isDemo;
  final bool isConnected;
  final bool driverActive;
  final VoidCallback onToggleDashboard;
  final VoidCallback onToggleGyro;
  final VoidCallback onCalibrateGyro;
  final VoidCallback onToggleDemo;
  final VoidCallback onClose;
  final VoidCallback onScanQr;
  final VoidCallback onDisconnect;
  final VoidCallback onConnect;
  final VoidCallback onEmergencyStop;
  final VoidCallback onOpenEditor;
  final VoidCallback onExitHome;

  const _QuickSettingsOverlay({
    required this.dashboardVisible,
    required this.gyroEnabled,
    required this.isDemo,
    required this.isConnected,
    required this.driverActive,
    required this.onToggleDashboard,
    required this.onToggleGyro,
    required this.onCalibrateGyro,
    required this.onToggleDemo,
    required this.onClose,
    required this.onScanQr,
    required this.onDisconnect,
    required this.onConnect,
    required this.onEmergencyStop,
    required this.onOpenEditor,
    required this.onExitHome,
  });

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Container(
      width: 260,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Quick Settings',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onClose,
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.close, size: 18, color: AppTheme.textMuted),
                ),
              ),
            ],
          ),
          const Divider(color: AppTheme.border, height: 14),
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    const Expanded(
                      child: Text('Dashboard',
                          style: TextStyle(
                              color: AppTheme.textSecondary, fontSize: 12.5)),
                    ),
                    Switch(
                        value: dashboardVisible,
                        onChanged: (_) => onToggleDashboard()),
                  ]),
                  Row(children: [
                    const Expanded(
                      child: Text('Gyro Motion Tilt',
                          style: TextStyle(
                              color: AppTheme.textSecondary, fontSize: 12.5)),
                    ),
                    Switch(
                        value: gyroEnabled, onChanged: (_) => onToggleGyro()),
                  ]),
                  if (gyroEnabled)
                    TextButton.icon(
                      onPressed: onCalibrateGyro,
                      icon: const Icon(Icons.gps_fixed_rounded, size: 14),
                      label: const Text('Calibrate Gyro Center'),
                    ),
                  Row(children: [
                    const Expanded(
                      child: Text('Demo Telemetry',
                          style: TextStyle(
                              color: AppTheme.textSecondary, fontSize: 12.5)),
                    ),
                    Switch(value: isDemo, onChanged: (_) => onToggleDemo()),
                  ]),
                  const SizedBox(height: 6),
                  FilledButton.icon(
                    onPressed: onScanQr,
                    icon: const Icon(Icons.qr_code_scanner_rounded, size: 15),
                    label: const Text('Scan QR Code'),
                    style: FilledButton.styleFrom(
                      backgroundColor: accent,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: isConnected ? null : onConnect,
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 9),
                          ),
                          child: const Text('Connect',
                              style: TextStyle(fontSize: 12)),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: isConnected ? onDisconnect : null,
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 9),
                          ),
                          child: const Text('Disconnect',
                              style: TextStyle(fontSize: 12)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  FilledButton.icon(
                    onPressed: onEmergencyStop,
                    icon: const Icon(Icons.stop_circle_outlined, size: 15),
                    label: const Text('EMERGENCY STOP'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.error,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                  const Divider(color: AppTheme.border, height: 18),
                  OutlinedButton.icon(
                    onPressed: () {
                      onClose();
                      onOpenEditor();
                    },
                    icon: const Icon(Icons.edit_outlined, size: 15),
                    label: const Text('Customize Layout',
                        style: TextStyle(fontSize: 12)),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                  const SizedBox(height: 6),
                  OutlinedButton.icon(
                    onPressed: () => context.go('/dashboard'),
                    icon: const Icon(Icons.speed_rounded, size: 15),
                    label: const Text('Racing Telemetry',
                        style: TextStyle(fontSize: 12)),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                  const SizedBox(height: 6),
                  OutlinedButton.icon(
                    onPressed: () => context.go('/settings'),
                    icon: const Icon(Icons.settings_outlined, size: 15),
                    label: const Text('App Settings',
                        style: TextStyle(fontSize: 12)),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                  const SizedBox(height: 6),
                  OutlinedButton.icon(
                    onPressed: onExitHome,
                    icon: const Icon(Icons.home_outlined, size: 15),
                    label: const Text('Exit to Home',
                        style: TextStyle(fontSize: 12)),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
