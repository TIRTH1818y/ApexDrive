// lib/core/services/steering_input_manager.dart
// Centralized steering input priority manager.
// Ensures independent joystick, steering wheel, D-pad, and gyro operations.

import '../models/control_type.dart';
import '../models/layout_model.dart';

enum SteeringInputSource {
  none,
  joystick,
  wheel,
  dpad,
  gyro,
}

class SteeringInputManager {
  // Gyro configuration
  bool _gyroEnabled = false;
  bool _hasGyroControl = false;
  String? _gyroControlId;

  // Steering source states
  bool _isJoystickActive = false;
  double _joystickSteer = 0.0;

  bool _isWheelActive = false;
  double _wheelSteer = 0.0;

  bool _isDpadActive = false;
  double _dpadSteer = 0.0;

  double _gyroSteer = 0.0;

  // Getters
  bool get gyroEnabled => _gyroEnabled;
  bool get hasGyroControl => _hasGyroControl;
  String? get gyroControlId => _gyroControlId;

  bool get isJoystickActive => _isJoystickActive;
  double get joystickSteer => _joystickSteer;

  bool get isWheelActive => _isWheelActive;
  double get wheelSteer => _wheelSteer;

  bool get isDpadActive => _isDpadActive;
  double get dpadSteer => _dpadSteer;

  double get gyroSteer => _gyroSteer;

  SteeringInputSource get activeSource {
    if (_isJoystickActive) return SteeringInputSource.joystick;
    if (_isWheelActive) return SteeringInputSource.wheel;
    if (_isDpadActive) return SteeringInputSource.dpad;
    if (_gyroEnabled) return SteeringInputSource.gyro;
    return SteeringInputSource.none;
  }

  /// Configure manager for active layout
  void configureForLayout(LayoutModel? layout) {
    _hasGyroControl = false;
    _gyroControlId = null;

    if (layout == null) return;

    for (final control in layout.controls) {
      if (control.behaviour.useGyro ||
          control.id == 'wheel_gyro' ||
          control.type == ControlType.steeringWheel ||
          control.id.contains('wheel')) {
        _hasGyroControl = true;
        _gyroControlId = control.id;
        break;
      }
    }

    if (layout.id.contains('gyro')) {
      _hasGyroControl = true;
    }
  }

  /// Enable or disable gyroscope steering
  void setGyroEnabled(bool enabled) {
    _gyroEnabled = enabled;
    if (!enabled) {
      _gyroSteer = 0.0;
    }
  }

  /// Update joystick steering value and touch state
  void onJoystickMove(double x, {required bool isTouching}) {
    _joystickSteer = x.clamp(-1.0, 1.0);
    _isJoystickActive = isTouching;
    if (!isTouching || x.abs() < 0.001) {
      if (!isTouching) _joystickSteer = 0.0;
    }
  }

  /// Update steering wheel value and touch state
  void onWheelMove(double steer, {required bool isTouching}) {
    _wheelSteer = steer.clamp(-1.0, 1.0);
    _isWheelActive = isTouching;
    if (!isTouching || steer.abs() < 0.001) {
      if (!isTouching) _wheelSteer = 0.0;
    }
  }

  /// Update D-pad steering value and press state
  void onDpadMove(double steer, {required bool isPressed}) {
    _dpadSteer = steer.clamp(-1.0, 1.0);
    _isDpadActive = isPressed;
    if (!isPressed) {
      _dpadSteer = 0.0;
    }
  }

  /// Update gyro sensor value
  void onGyroUpdate(double steer) {
    if (!_gyroEnabled) {
      _gyroSteer = 0.0;
      return;
    }
    _gyroSteer = steer.clamp(-1.0, 1.0);
  }

  /// Evaluates current steering output based on strict input priority:
  /// 1. Direct Touch Joystick (Highest Priority)
  /// 2. Direct Touch Steering Wheel
  /// 3. D-Pad Steering
  /// 4. Gyro Motion (When enabled and no touch is overriding)
  /// 5. Center (0.0)
  double get currentSteering {
    if (_isJoystickActive) {
      return _joystickSteer;
    }
    if (_isWheelActive) {
      return _wheelSteer;
    }
    if (_isDpadActive) {
      return _dpadSteer;
    }
    if (_gyroEnabled) {
      return _gyroSteer;
    }
    // Touch released and not actively driven by gyro
    if (_joystickSteer.abs() > 0.001) {
      return _joystickSteer;
    }
    if (_wheelSteer.abs() > 0.001) {
      return _wheelSteer;
    }
    return 0.0;
  }

  /// Returns external steer for a specific control definition.
  /// Returns gyro steer if gyro is enabled and the control is a steering wheel or explicitly configured for gyro.
  /// If the control is actively being touched, returns null so touch has full control.
  double? externalSteerForControl(ControlDefinition def) {
    if (!_gyroEnabled) return null;

    final isConfiguredForGyro = def.behaviour.useGyro ||
        def.id == _gyroControlId ||
        def.id == 'wheel_gyro' ||
        def.type == ControlType.steeringWheel ||
        def.id.contains('wheel');
    if (!isConfiguredForGyro) return null;

    // If user is actively touching this wheel, let touch dictate angle
    if (_isWheelActive) return null;

    // If a joystick or other control is actively overriding steering, don't rotate gyro wheel
    if (_isJoystickActive || _isDpadActive) return null;

    return _gyroSteer;
  }

  /// Reset all inputs to center neutral
  void reset() {
    _isJoystickActive = false;
    _joystickSteer = 0.0;
    _isWheelActive = false;
    _wheelSteer = 0.0;
    _isDpadActive = false;
    _dpadSteer = 0.0;
    _gyroSteer = 0.0;
  }
}
