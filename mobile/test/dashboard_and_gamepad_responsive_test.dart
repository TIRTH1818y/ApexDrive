// test/dashboard_and_gamepad_responsive_test.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:apexdrive_f1/core/models/app_settings.dart';
import 'package:apexdrive_f1/core/providers.dart';
import 'package:apexdrive_f1/features/dashboard/dashboard_screen.dart';
import 'package:apexdrive_f1/features/gameplay/gameplay_screen.dart';
import 'package:apexdrive_f1/theme/app_theme.dart';

void main() {
  group('Dashboard UI and Internet Mode Responsive Layout Tests', () {
    testWidgets(
        'Dashboard title and Internet Mode section render without overflow on narrow portrait phone (320x640)',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            demoTelemetryActiveProvider.overrideWith((ref) => true),
          ],
          child: MaterialApp(
            theme: AppTheme.dark,
            home: const FullDashboardScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Title should be visible and not overflow
      expect(find.textContaining('TELEMETRY'), findsOneWidget);

      // Internet & Network Mode section should be visible
      expect(find.text('INTERNET & NETWORK MODE'), findsOneWidget);
      expect(find.text('Target Host: '), findsOneWidget);
      expect(find.text('QR PAIR'), findsOneWidget);
    });

    testWidgets(
        'Dashboard renders cleanly in landscape mode on small phone (640x360)',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(640, 360);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            demoTelemetryActiveProvider.overrideWith((ref) => true),
          ],
          child: MaterialApp(
            theme: AppTheme.dark,
            home: const FullDashboardScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.textContaining('TELEMETRY'), findsOneWidget);
      expect(find.text('GAS'), findsOneWidget);
      expect(find.text('BRK'), findsOneWidget);
    });

    testWidgets(
        'Dashboard telemetry truthfulness: null telemetry displays placeholder dashes, not fake race data',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            demoTelemetryActiveProvider.overrideWith((ref) => false),
          ],
          child: MaterialApp(
            theme: AppTheme.dark,
            home: const FullDashboardScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Should not find fake telemetry fallbacks
      expect(find.text('P1'), findsNothing);
      expect(find.text('+1.4L'), findsNothing);
      expect(find.text('+1.42 L'), findsNothing);
      expect(find.text('88°C'), findsNothing);
      expect(find.text('88°'), findsNothing);

      // Should display truthful dashes
      expect(find.text('--'), findsWidgets);
      expect(find.text('--°C'), findsWidgets);
    });
  });

  group('Gamepad Screen HUD Tests', () {
    testWidgets('Gamepad HUD pill is at top-center and can collapse/expand',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      SharedPreferences.setMockInitialValues({
        'app_settings':
            jsonEncode(const AppSettings(autoReconnect: false).toJson()),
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

      // Verify compact top-center HUD elements are visible
      expect(find.byIcon(Icons.keyboard_arrow_up_rounded), findsOneWidget);
      expect(find.byIcon(Icons.home_outlined), findsOneWidget);
      expect(find.byIcon(Icons.settings), findsOneWidget);

      final homeCenter = tester.getCenter(find.byIcon(Icons.home_outlined));
      expect(homeCenter.dy, lessThan(60.0));

      // Collapse top HUD pill
      await tester.tap(find.byIcon(Icons.keyboard_arrow_up_rounded));
      await tester.pumpAndSettle();

      // Collapsed pill with arrow down should now be visible at top
      expect(find.byIcon(Icons.keyboard_arrow_down_rounded), findsOneWidget);
      final pillCenter =
          tester.getCenter(find.byIcon(Icons.keyboard_arrow_down_rounded));
      expect(pillCenter.dy, lessThan(60.0));

      // Tap collapsed pill to expand again
      await tester.tap(find.byIcon(Icons.keyboard_arrow_down_rounded));
      await tester.pumpAndSettle();

      // Expanded HUD pill is restored
      expect(find.byIcon(Icons.keyboard_arrow_up_rounded), findsOneWidget);
    });
  });
}
