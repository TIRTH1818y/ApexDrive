// test/steering_input_priority_and_gear_test.dart
// Automated tests for steering input priority, joystick independence,
// gyro isolation, and F1 25 UDP gear telemetry parsing/display.

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:apexdrive_f1/core/models/app_settings.dart';
import 'package:apexdrive_f1/core/models/control_type.dart';
import 'package:apexdrive_f1/core/models/layout_model.dart';
import 'package:apexdrive_f1/core/models/telemetry_model.dart';
import 'package:apexdrive_f1/core/providers.dart';
import 'package:apexdrive_f1/core/services/steering_input_manager.dart';
import 'package:apexdrive_f1/features/controls/widgets/central_dashboard_widget.dart';
import 'package:apexdrive_f1/features/gameplay/gameplay_screen.dart';
import 'package:apexdrive_f1/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('1. SteeringInputManager Priority & Isolation Tests', () {
    late SteeringInputManager manager;
    late LayoutModel gyroLayout;
    late LayoutModel joystickLayout;

    setUp(() {
      manager = SteeringInputManager();
      gyroLayout = LayoutModel.f1GyroMotion();
      joystickLayout = LayoutModel.f1Automatic();
    });

    test('Gyro is disabled by default and outputs 0.0 steering', () {
      manager.configureForLayout(gyroLayout);
      expect(manager.gyroEnabled, isFalse);
      expect(manager.hasGyroControl, isTrue);

      // Gyro sensor update while disabled has no effect
      manager.onGyroUpdate(0.75);
      expect(manager.currentSteering, equals(0.0));
      expect(manager.activeSource, equals(SteeringInputSource.none));
    });

    test('Joystick operates independently when gyro is disabled', () {
      manager.configureForLayout(joystickLayout);
      manager.setGyroEnabled(false);

      // User moves joystick to 0.85
      manager.onJoystickMove(0.85, isTouching: true);
      expect(manager.isJoystickActive, isTrue);
      expect(manager.currentSteering, closeTo(0.85, 0.001));
      expect(manager.activeSource, equals(SteeringInputSource.joystick));

      // User releases joystick - springs to center
      manager.onJoystickMove(0.0, isTouching: false);
      expect(manager.isJoystickActive, isFalse);
      expect(manager.currentSteering, equals(0.0));
      expect(manager.activeSource, equals(SteeringInputSource.none));
    });

    test('Input Priority: Touch Joystick overrides active Gyro steering', () {
      manager.configureForLayout(gyroLayout);
      manager.setGyroEnabled(true);

      // Gyro actively provides 0.60 steering
      manager.onGyroUpdate(0.60);
      expect(manager.currentSteering, closeTo(0.60, 0.001));
      expect(manager.activeSource, equals(SteeringInputSource.gyro));

      // User touches analogue joystick to -0.40 -> MUST override gyro immediately
      manager.onJoystickMove(-0.40, isTouching: true);
      expect(manager.isJoystickActive, isTrue);
      expect(manager.currentSteering, closeTo(-0.40, 0.001));
      expect(manager.activeSource, equals(SteeringInputSource.joystick));

      // Sensor continues updating while joystick is touched -> MUST NOT overwrite joystick
      manager.onGyroUpdate(0.95);
      expect(manager.currentSteering, closeTo(-0.40, 0.001));
      expect(manager.activeSource, equals(SteeringInputSource.joystick));

      // User releases joystick -> gyro resumes smoothly
      manager.onJoystickMove(0.0, isTouching: false);
      expect(manager.isJoystickActive, isFalse);
      expect(manager.currentSteering, closeTo(0.95, 0.001));
      expect(manager.activeSource, equals(SteeringInputSource.gyro));
    });

    test('Input Priority: Touch Steering Wheel overrides active Gyro', () {
      manager.configureForLayout(gyroLayout);
      manager.setGyroEnabled(true);

      manager.onGyroUpdate(0.50);
      expect(manager.currentSteering, closeTo(0.50, 0.001));

      // User touches wheel to -0.30
      manager.onWheelMove(-0.30, isTouching: true);
      expect(manager.currentSteering, closeTo(-0.30, 0.001));
      expect(manager.activeSource, equals(SteeringInputSource.wheel));

      // Gyro update blocked
      manager.onGyroUpdate(0.80);
      expect(manager.currentSteering, closeTo(-0.30, 0.001));

      // Release wheel
      manager.onWheelMove(0.0, isTouching: false);
      expect(manager.currentSteering, closeTo(0.80, 0.001));
      expect(manager.activeSource, equals(SteeringInputSource.gyro));
    });

    test(
        'Gyro Isolation: Only controls configured for gyro receive sensor input',
        () {
      manager.configureForLayout(gyroLayout);
      manager.setGyroEnabled(true);
      manager.onGyroUpdate(0.45);

      final gyroWheelDef =
          gyroLayout.controls.firstWhere((c) => c.id == 'wheel_gyro');
      final otherButtonDef =
          gyroLayout.controls.firstWhere((c) => c.id == 'btn_lb_gyro');

      // Gyro wheel gets external steer
      expect(
          manager.externalSteerForControl(gyroWheelDef), closeTo(0.45, 0.001));

      // Other controls (buttons, joysticks without gyro) get null
      expect(manager.externalSteerForControl(otherButtonDef), isNull);

      // Normal joystick in auto preset gets null
      final joystickDef =
          joystickLayout.controls.firstWhere((c) => c.id == 'stick_auto');
      expect(manager.externalSteerForControl(joystickDef), isNull);

      // When gyro is disabled, even the gyro wheel gets null
      manager.setGyroEnabled(false);
      expect(manager.externalSteerForControl(gyroWheelDef), isNull);
    });

    test('Touch on Gyro Wheel suppresses externalSteer visual conflict', () {
      manager.configureForLayout(gyroLayout);
      manager.setGyroEnabled(true);
      manager.onGyroUpdate(0.50);

      final gyroWheelDef =
          gyroLayout.controls.firstWhere((c) => c.id == 'wheel_gyro');

      // Before touch: externalSteer is active
      expect(
          manager.externalSteerForControl(gyroWheelDef), closeTo(0.50, 0.001));

      // During direct user touch on wheel: externalSteer is suppressed (returns null)
      manager.onWheelMove(0.20, isTouching: true);
      expect(manager.externalSteerForControl(gyroWheelDef), isNull);

      // After user releases wheel: externalSteer resumes
      manager.onWheelMove(0.0, isTouching: false);
      expect(
          manager.externalSteerForControl(gyroWheelDef), closeTo(0.50, 0.001));
    });

    test('Reset centers all inputs cleanly', () {
      manager.configureForLayout(gyroLayout);
      manager.setGyroEnabled(true);
      manager.onJoystickMove(0.8, isTouching: true);
      manager.onGyroUpdate(0.5);

      manager.reset();
      expect(manager.isJoystickActive, isFalse);
      expect(manager.joystickSteer, equals(0.0));
      expect(manager.isWheelActive, isFalse);
      expect(manager.wheelSteer, equals(0.0));
      expect(manager.gyroSteer, equals(0.0));
      expect(manager.currentSteering, equals(0.0));
    });
  });

  group('2. F1 25 UDP Gear Telemetry Parsing and Formatting Tests', () {
    test(
        'TelemetryState formats Reverse (-1), Neutral (0), Forward gears (1..8)',
        () {
      // Missing data -> '-'
      final missingTelem =
          TelemetryState(receivedAt: DateTime.fromMillisecondsSinceEpoch(0));
      expect(missingTelem.gearString, equals('-'));
      expect(missingTelem.hasValidGear, isFalse);

      // Reverse: -1 -> 'R'
      final reverseTelem = TelemetryState(gear: -1, receivedAt: DateTime.now());
      expect(reverseTelem.gearString, equals('R'));
      expect(reverseTelem.hasValidGear, isTrue);

      // Neutral: 0 -> 'N'
      final neutralTelem = TelemetryState(gear: 0, receivedAt: DateTime.now());
      expect(neutralTelem.gearString, equals('N'));
      expect(neutralTelem.hasValidGear, isTrue);

      // Forward gears: 1..8 -> '1'..'8'
      for (int g = 1; g <= 8; g++) {
        final fwdTelem = TelemetryState(gear: g, receivedAt: DateTime.now());
        expect(fwdTelem.gearString, equals('$g'));
      }
    });

    test('TelemetryState parses signed gear directly from JSON', () {
      final jsonRev = {'speed': 10.0, 'gear': -1};
      final parsedRev = TelemetryState.fromJson(jsonRev);
      expect(parsedRev.gear, equals(-1));
      expect(parsedRev.gearString, equals('R'));

      final jsonNeutral = {'speed': 0.0, 'gear': 0};
      final parsedNeutral = TelemetryState.fromJson(jsonNeutral);
      expect(parsedNeutral.gear, equals(0));
      expect(parsedNeutral.gearString, equals('N'));

      final jsonGear7 = {'speed': 285.0, 'gear': 7};
      final parsedGear7 = TelemetryState.fromJson(jsonGear7);
      expect(parsedGear7.gear, equals(7));
      expect(parsedGear7.gearString, equals('7'));
    });

    testWidgets(
        'CentralDashboardWidget displays actual gears including R, N, and numbers',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      const def = ControlDefinition(
        id: 'dash_test',
        type: ControlType.centralDashboard,
        nx: 0,
        ny: 0,
        nw: 1,
        nh: 1,
        appearance: ControlAppearance(),
        behaviour: ControlBehaviour(),
      );

      // 1. Missing gear -> '-'
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.dark,
            home: Scaffold(
              body: CentralDashboardWidget(
                def: def,
                telemetry: TelemetryState(receivedAt: DateTime.now()),
              ),
            ),
          ),
        ),
      );
      expect(find.text('-'), findsOneWidget);

      // 2. Reverse gear -> 'R'
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.dark,
            home: Scaffold(
              body: CentralDashboardWidget(
                def: def,
                telemetry: TelemetryState(gear: -1, receivedAt: DateTime.now()),
              ),
            ),
          ),
        ),
      );
      expect(find.text('R'), findsOneWidget);

      // 3. Neutral gear -> 'N'
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.dark,
            home: Scaffold(
              body: CentralDashboardWidget(
                def: def,
                telemetry: TelemetryState(gear: 0, receivedAt: DateTime.now()),
              ),
            ),
          ),
        ),
      );
      expect(find.text('N'), findsOneWidget);

      // 4. 7th gear -> '7'
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.dark,
            home: Scaffold(
              body: CentralDashboardWidget(
                def: def,
                telemetry: TelemetryState(gear: 7, receivedAt: DateTime.now()),
              ),
            ),
          ),
        ),
      );
      expect(find.text('7'), findsOneWidget);
    });
  });

  group('3. UI Gyro Setting Toggle & Preset Independence Tests', () {
    testWidgets(
        'Gyro is OFF by default and user can toggle ON/OFF independently of preset',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      SharedPreferences.setMockInitialValues({
        'app_settings': jsonEncode(
            const AppSettings(gyroSteeringEnabled: false, autoReconnect: false)
                .toJson()),
      });
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp(
            theme: AppTheme.dark,
            home: const GameplayScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Toggle gyro via Quick Settings drawer cleanly
      expect(find.byIcon(Icons.screen_rotation_rounded), findsOneWidget);

      // Tap quick HUD gyro toggle ON
      await tester.tap(find.byIcon(Icons.screen_rotation_rounded));
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(
        tester.element(find.byType(GameplayScreen)),
      );
      expect(container.read(settingsProvider).gyroSteeringEnabled, isTrue);

      // Tap quick HUD gyro toggle OFF
      await tester.tap(find.byIcon(Icons.screen_rotation_rounded));
      await tester.pumpAndSettle();

      expect(container.read(settingsProvider).gyroSteeringEnabled, isFalse);
    });
  });
}
