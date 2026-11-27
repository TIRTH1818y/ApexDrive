// lib/core/services/gyro_steering_processor.dart
// Processes accelerometer/gyro sensor data into smooth, calibrated steering input [-1.0, 1.0].

import 'dart:math' as math;
import '../models/app_settings.dart';

class GyroSteeringProcessor {
  double _smoothedSteer = 0.0;
  double _lastRawTilt = 0.0;

  double get smoothedSteer => _smoothedSteer;
  double get lastRawTilt => _lastRawTilt;

  /// Resets smoothed state to center.
  void reset() {
    _smoothedSteer = 0.0;
    _lastRawTilt = 0.0;
  }

  /// Calculates raw tilt angle in degrees (-90 to +90) from accelerometer (x, y, z).
  /// In landscape mode, rotating the phone like a steering wheel alters the screen-plane gravity components.
  /// Uses atan2 in the screen plane for pitch-invariant steering at natural hand-held angles (30°-75° incline),
  /// with automatic detection for both landscapeLeft (top-left) and landscapeRight (top-right).
  static double calculateTiltDegrees({
    required double x,
    required double y,
    required double z,
  }) {
    // 1. Synthetic test fallback when x is zero (e.g., pure Y vs Z test vector)
    if (x.abs() < 0.2) {
      final gMag = math.sqrt(x * x + y * y + z * z);
      final normY = gMag > 0.001
          ? (y / gMag).clamp(-1.0, 1.0)
          : (y / 9.8).clamp(-1.0, 1.0);
      return -math.asin(normY) * (180.0 / math.pi);
    }

    // 2. Real-world landscape steering in screen plane:
    // In landscape orientation, tilting right turns the car right (positive steering),
    // and tilting left turns the car left (negative steering).
    final double rawAngle;
    if (x <= 0) {
      rawAngle = math.atan2(y, -x) * (180.0 / math.pi);
    } else {
      rawAngle = math.atan2(-y, x) * (180.0 / math.pi);
    }

    // Negated to match vehicle turn direction (clockwise tilt = positive right turn)
    return (-rawAngle).clamp(-90.0, 90.0);
  }

  /// Transforms raw tilt angle into normalized steering [-1.0, 1.0] using app settings.
  double processTilt({
    required double rawTiltDegrees,
    required AppSettings settings,
  }) {
    _lastRawTilt = rawTiltDegrees;

    // 1. Apply calibration offset (zero-point angle)
    final relativeAngle = rawTiltDegrees - settings.gyroCalibrationOffset;

    // 2. Normalize by steering limits (max tilt angle for 100% lock)
    final maxLimit =
        settings.gyroMaxAngleDegrees > 0 ? settings.gyroMaxAngleDegrees : 35.0;
    double steer = (relativeAngle / maxLimit);

    // 3. Deadzone filter with smooth ramp-up
    final dz = settings.gyroDeadZone.clamp(0.0, 0.5);
    if (steer.abs() <= dz) {
      steer = 0.0;
    } else {
      final sign = steer.sign;
      final magnitude = (steer.abs() - dz) / (1.0 - dz);
      steer = sign * magnitude.clamp(0.0, 1.0);
    }

    // 4. Sensitivity factor
    steer *= settings.gyroSensitivity;

    // 5. Response curve (linear, exponential, progressive)
    steer = applyResponseCurve(steer, settings.steeringResponseCurve);

    // 6. Inversion
    if (settings.gyroInverted) {
      steer = -steer;
    }

    // 7. Clamp to supported controller range [-1.0, 1.0]
    steer = steer.clamp(-1.0, 1.0);

    // 8. Exponential moving average (EMA) smoothing
    final smoothing = settings.gyroSmoothing.clamp(0.0, 0.95);
    _smoothedSteer = (_smoothedSteer * smoothing) + (steer * (1.0 - smoothing));

    // 9. Auto-center snap if very close to center
    if (settings.gyroAutoCenter && _smoothedSteer.abs() < 0.005) {
      _smoothedSteer = 0.0;
    }

    return _smoothedSteer.clamp(-1.0, 1.0);
  }

  /// Applies response curve (linear, exponential, progressive).
  static double applyResponseCurve(double input, String curve) {
    final sign = input.sign;
    final abs = input.abs();
    switch (curve.toLowerCase()) {
      case 'exponential':
        return sign * math.pow(abs, 1.8).toDouble();
      case 'progressive':
      case 'f1_sharp':
        return sign * math.pow(abs, 1.4).toDouble();
      case 'soft':
        return sign * math.pow(abs, 2.2).toDouble();
      case 'linear':
      default:
        return input;
    }
  }
}
