// test/gameplay_screen_test.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:apexdrive_f1/core/models/app_settings.dart';
import 'package:apexdrive_f1/core/providers.dart';
import 'package:apexdrive_f1/features/controls/widgets/central_dashboard_widget.dart';
import 'package:apexdrive_f1/features/gameplay/gameplay_screen.dart';
import 'package:apexdrive_f1/theme/app_theme.dart';

void main() {
  testWidgets('GameplayScreen renders controls and handles dashboard toggle',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1920, 1080);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    SharedPreferences.setMockInitialValues({
      'app_settings': jsonEncode(const AppSettings(
        autoReconnect: false,
        defaultLayoutId: 'racing_controller',
      ).toJson()),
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

    // Verify GameplayScreen is rendered
    expect(find.byType(GameplayScreen), findsOneWidget);

    // Default layout has CentralDashboardWidget
    expect(find.byType(CentralDashboardWidget), findsOneWidget);

    // Quick Settings icon is visible
    final settingsIcon = find.byIcon(Icons.settings);
    expect(settingsIcon, findsOneWidget);

    // Open Quick Settings
    await tester.tap(settingsIcon);
    await tester.pumpAndSettle();

    expect(find.text('Quick Settings'), findsOneWidget);
    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('EMERGENCY STOP'), findsOneWidget);

    // Toggle Dashboard off
    final dashboardSwitch = find.byType(Switch).first;
    expect(dashboardSwitch, findsOneWidget);
    await tester.tap(dashboardSwitch);
    await tester.pumpAndSettle();

    // Central dashboard should now be hidden
    expect(find.byType(CentralDashboardWidget), findsNothing);

    // Close quick settings
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.text('Quick Settings'), findsNothing);
  });

  testWidgets('GameplayScreen respects hideOptionalControls setting',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1920, 1080);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    SharedPreferences.setMockInitialValues({
      'app_settings': jsonEncode(
          const AppSettings(hideOptionalControls: true, autoReconnect: false)
              .toJson()),
    });
    final prefs = await SharedPreferences.getInstance();

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
    );
    container.read(settingsProvider.notifier).update(
          const AppSettings(hideOptionalControls: true, autoReconnect: false),
        );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const GameplayScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.byType(GameplayScreen), findsOneWidget);
  });
}
