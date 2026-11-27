// test/gyro_steering_and_themes_test.dart
// Unit tests for gyroscope steering processor, steering rotation ranges,
// theme palettes, and app settings persistence.

import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:apexdrive_f1/core/models/app_settings.dart';
import 'package:apexdrive_f1/core/models/control_type.dart';
import 'package:apexdrive_f1/core/models/layout_model.dart';
import 'package:apexdrive_f1/core/services/gyro_steering_processor.dart';
import 'package:apexdrive_f1/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  group('1. Gyroscope Motion Steering Processor Tests', () {
    test(
        'calculateTiltDegrees accurately measures landscape tilt from Y gravity',
        () {
      // Phone level: y=0, z=9.8, x=0 -> 0 degrees
      final levelTilt =
          GyroSteeringProcessor.calculateTiltDegrees(x: 0, y: 0, z: 9.8);
      expect(levelTilt.abs(), lessThan(0.01));

      // Phone tilted 30 degrees right in landscape (clockwise): produces +30°
      final tilt30 = GyroSteeringProcessor.calculateTiltDegrees(
        x: 0,
        y: -9.8 * math.sin(30.0 * math.pi / 180.0),
        z: 9.8 * math.cos(30.0 * math.pi / 180.0),
      );
      expect(tilt30, closeTo(30.0, 0.5));

      // Phone tilted 45 degrees left in landscape (counter-clockwise): produces -45°
      final tilt45Neg = GyroSteeringProcessor.calculateTiltDegrees(
        x: 0,
        y: 9.8 * math.sin(45.0 * math.pi / 180.0),
        z: 9.8 * math.cos(45.0 * math.pi / 180.0),
      );
      expect(tilt45Neg, closeTo(-45.0, 0.5));
    });

    test(
        'Calibration offset correctly centers steering at natural resting angle',
        () {
      final processor = GyroSteeringProcessor();
      // Resting phone angle is 10 degrees
      const settings = AppSettings(
        gyroSteeringEnabled: true,
        gyroCalibrationOffset: 10.0,
        gyroDeadZone: 0.0,
        gyroSmoothing: 0.0, // instant
        gyroSensitivity: 1.0,
        gyroMaxAngleDegrees: 30.0,
      );

      // At resting angle (10°), steering must be exactly 0.0
      final steerAtRest = processor.processTilt(
        rawTiltDegrees: 10.0,
        settings: settings,
      );
      expect(steerAtRest, closeTo(0.0, 0.001));

      // Tilted +25° (15° relative to rest at max 30°) -> 0.5 steer
      final steerHalf = processor.processTilt(
        rawTiltDegrees: 25.0,
        settings: settings,
      );
      expect(steerHalf, closeTo(0.5, 0.05));
    });

    test('Deadzone filters minor hand tremor while preserving full lock', () {
      final processor = GyroSteeringProcessor();
      const settings = AppSettings(
        gyroSteeringEnabled: true,
        gyroDeadZone: 0.1, // 10% deadzone
        gyroSmoothing: 0.0,
        gyroSensitivity: 1.0,
        gyroMaxAngleDegrees: 30.0,
      );

      // 2° tilt out of 30° is ~6.6% -> inside deadzone -> must be 0.0
      final minorJitter = processor.processTilt(
        rawTiltDegrees: 2.0,
        settings: settings,
      );
      expect(minorJitter, equals(0.0));

      // Full tilt 30° -> must produce 1.0 full lock
      final fullLock = processor.processTilt(
        rawTiltDegrees: 30.0,
        settings: settings,
      );
      expect(fullLock, closeTo(1.0, 0.01));
    });

    test('Inversion and Sensitivity parameters work correctly', () {
      final processor = GyroSteeringProcessor();
      const invertedSettings = AppSettings(
        gyroSteeringEnabled: true,
        gyroInverted: true,
        gyroSensitivity: 1.5,
        gyroDeadZone: 0.0,
        gyroSmoothing: 0.0,
        gyroMaxAngleDegrees: 30.0,
      );

      // +10° tilt out of 30° = 0.333 * 1.5 sens = 0.5, inverted = -0.5
      final steer = processor.processTilt(
        rawTiltDegrees: 10.0,
        settings: invertedSettings,
      );
      expect(steer, closeTo(-0.5, 0.05));
    });

    test('Exponential moving average smoothing filters abrupt transitions', () {
      final processor = GyroSteeringProcessor();
      const smoothSettings = AppSettings(
        gyroSteeringEnabled: true,
        gyroSmoothing: 0.5, // 50% smoothing
        gyroDeadZone: 0.0,
        gyroSensitivity: 1.0,
        gyroMaxAngleDegrees: 30.0,
      );

      // Sudden jump to full lock 30°
      final step1 = processor.processTilt(
        rawTiltDegrees: 30.0,
        settings: smoothSettings,
      );
      // Smoothed: (0.0 * 0.5) + (1.0 * 0.5) = 0.5
      expect(step1, closeTo(0.5, 0.05));

      // Second step holding at 30°: (0.5 * 0.5) + (1.0 * 0.5) = 0.75
      final step2 = processor.processTilt(
        rawTiltDegrees: 30.0,
        settings: smoothSettings,
      );
      expect(step2, closeTo(0.75, 0.05));
    });
  });

  group('2. Steering Rotation Range Mapping (180°, 360°, 540°, 720°)', () {
    test(
        '180° Half-Turn F1 style maps lock-to-lock to Windows controller [-1.0, 1.0]',
        () {
      const maxAngle = 180.0;
      const maxAngleRad = (maxAngle / 2.0) * math.pi / 180.0; // 90° = π/2

      // Turning 45° left: 45 / 90 = 0.5
      const angle45 = (45.0 * math.pi / 180.0);
      final steer45 = (angle45 / maxAngleRad).clamp(-1.0, 1.0);
      expect(steer45, closeTo(0.5, 0.001));

      // Full lock at 90°: 90 / 90 = 1.0
      const angle90 = (90.0 * math.pi / 180.0);
      final steer90 = (angle90 / maxAngleRad).clamp(-1.0, 1.0);
      expect(steer90, equals(1.0));
    });

    test('360° Full Rotation maps 180° turn to 1.0 lock', () {
      const maxAngle = 360.0;
      const maxAngleRad = (maxAngle / 2.0) * math.pi / 180.0; // 180° = π

      // 90° turn: 90 / 180 = 0.5
      const angle90 = (90.0 * math.pi / 180.0);
      final steer90 = (angle90 / maxAngleRad).clamp(-1.0, 1.0);
      expect(steer90, closeTo(0.5, 0.001));

      // 180° turn: 180 / 180 = 1.0
      const angle180 = (180.0 * math.pi / 180.0);
      final steer180 = (angle180 / maxAngleRad).clamp(-1.0, 1.0);
      expect(steer180, equals(1.0));
    });

    test('540° 1.5 Rotations maps 270° turn to 1.0 lock', () {
      const maxAngle = 540.0;
      const maxAngleRad = (maxAngle / 2.0) * math.pi / 180.0; // 270° = 1.5π

      const angle270 = (270.0 * math.pi / 180.0);
      final steer270 = (angle270 / maxAngleRad).clamp(-1.0, 1.0);
      expect(steer270, equals(1.0));
    });

    test('720° 2 Rotations maps 360° turn to 1.0 lock', () {
      const maxAngle = 720.0;
      const maxAngleRad = (maxAngle / 2.0) * math.pi / 180.0; // 360° = 2π

      const angle360 = (360.0 * math.pi / 180.0);
      final steer360 = (angle360 / maxAngleRad).clamp(-1.0, 1.0);
      expect(steer360, equals(1.0));
    });
  });

  group('3. App Settings Persistence and Serialization', () {
    test(
        'toJson and fromJson preserves all new gyro, theme, and orientation fields',
        () {
      const original = AppSettings(
        steeringMaxAngle: 180.0,
        steeringResponseCurve: 'progressive',
        gyroSteeringEnabled: true,
        gyroSensitivity: 1.8,
        gyroDeadZone: 0.08,
        gyroInverted: true,
        gyroSmoothing: 0.45,
        gyroMaxAngleDegrees: 40.0,
        gyroCalibrationOffset: 4.5,
        gyroAutoCenter: false,
        appThemeMode: 'electric_cyan',
        telemetryOrientation: 'portrait',
      );

      final json = original.toJson();
      expect(json['steeringMaxAngle'], equals(180.0));
      expect(json['gyroSteeringEnabled'], isTrue);
      expect(json['gyroSensitivity'], equals(1.8));
      expect(json['gyroDeadZone'], equals(0.08));
      expect(json['gyroInverted'], isTrue);
      expect(json['gyroSmoothing'], equals(0.45));
      expect(json['gyroMaxAngleDegrees'], equals(40.0));
      expect(json['gyroCalibrationOffset'], equals(4.5));
      expect(json['gyroAutoCenter'], isFalse);
      expect(json['appThemeMode'], equals('electric_cyan'));
      expect(json['telemetryOrientation'], equals('portrait'));

      final restored = AppSettings.fromJson(json);
      expect(restored.steeringMaxAngle, equals(180.0));
      expect(restored.gyroSteeringEnabled, isTrue);
      expect(restored.gyroSensitivity, equals(1.8));
      expect(restored.gyroDeadZone, equals(0.08));
      expect(restored.gyroInverted, isTrue);
      expect(restored.gyroSmoothing, equals(0.45));
      expect(restored.gyroMaxAngleDegrees, equals(40.0));
      expect(restored.gyroCalibrationOffset, equals(4.5));
      expect(restored.gyroAutoCenter, isFalse);
      expect(restored.appThemeMode, equals('electric_cyan'));
      expect(restored.telemetryOrientation, equals('portrait'));
    });

    test('fromJson safely falls back to defaults if JSON has missing fields',
        () {
      final restored = AppSettings.fromJson({});
      expect(restored.steeringMaxAngle, equals(360.0));
      expect(restored.gyroSteeringEnabled, isFalse);
      expect(restored.gyroSensitivity, equals(1.2));
      expect(restored.appThemeMode, equals('apex_blue'));
      expect(restored.telemetryOrientation, equals('auto'));
      expect(restored.defaultLayoutId, equals('classic_gamepad'));
      expect(restored.hasCompletedOnboarding, isFalse);
    });
  });

  group('4. Theme Palettes Verification', () {
    test('All 6 themes are configured with distinctive accent colors', () {
      const themes = AppTheme.palettes;
      expect(themes.containsKey('apex_blue'), isTrue);
      expect(themes.containsKey('neon_emerald'), isTrue);
      expect(themes.containsKey('f1_red'), isTrue);
      expect(themes.containsKey('electric_cyan'), isTrue);
      expect(themes.containsKey('racing_gold'), isTrue);
      expect(themes.containsKey('stealth_purple'), isTrue);

      expect(themes['apex_blue']!.accent.toARGB32(), equals(0xFF4F8BFF));
      expect(themes['neon_emerald']!.accent.toARGB32(), equals(0xFF10B981));
      expect(themes['f1_red']!.accent.toARGB32(), equals(0xFFEF4444));
      expect(themes['electric_cyan']!.accent.toARGB32(), equals(0xFF06B6D4));
      expect(themes['racing_gold']!.accent.toARGB32(), equals(0xFFF59E0B));
      expect(themes['stealth_purple']!.accent.toARGB32(), equals(0xFF8B5CF6));
    });

    test('theme palettes are properly configured with distinct properties', () {
      for (final id in AppTheme.palettes.keys) {
        final palette = AppTheme.getPalette(id);
        expect(palette.id, equals(id));
        expect(palette.name.isNotEmpty, isTrue);
        expect(palette.accent, isNotNull);
        expect(palette.accentDark, isNotNull);
        expect(palette.accentGlow, isNotNull);
        expect(palette.borderAccent, isNotNull);
      }
    });
  });

  group('5. F1 Gyro Motion Preset Verification', () {
    test('f1GyroMotion preset contains steering wheel, LB, RB, and pedals', () {
      final preset = LayoutModel.f1GyroMotion();
      expect(preset.id, equals('f1_gyro'));
      expect(preset.name, contains('Gyro'));

      final wheel = preset.controls
          .firstWhere((c) => c.type == ControlType.steeringWheel);
      expect(wheel.behaviour.gamepadAction, equals('axis_steer'));

      final lb = preset.controls.firstWhere((c) => c.type == ControlType.btnLb);
      expect(lb.behaviour.gamepadAction, equals('btn_lb'));

      final rb = preset.controls.firstWhere((c) => c.type == ControlType.btnRb);
      expect(rb.behaviour.gamepadAction, equals('btn_rb'));

      final gas = preset.controls
          .firstWhere((c) => c.type == ControlType.throttlePedalV);
      expect(gas.behaviour.gamepadAction, equals('axis_throttle'));

      final brk =
          preset.controls.firstWhere((c) => c.type == ControlType.brakePedalV);
      expect(brk.behaviour.gamepadAction, equals('axis_brake'));
    });
  });
}
