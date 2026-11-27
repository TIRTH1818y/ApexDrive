// test/settings_screen_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:apexdrive_f1/core/providers.dart';
import 'package:apexdrive_f1/features/settings/settings_screen.dart';
import 'package:apexdrive_f1/theme/app_theme.dart';

void main() {
  testWidgets(
      'SettingsScreen displays 4 clean tabs (General, Connection, Controller, Help)',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 720);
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
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const SettingsScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify all 4 simplified tabs exist
    expect(find.widgetWithText(Tab, 'General'), findsOneWidget);
    expect(find.widgetWithText(Tab, 'Connection'), findsOneWidget);
    expect(find.widgetWithText(Tab, 'Controller'), findsOneWidget);
    expect(find.widgetWithText(Tab, 'Help'), findsOneWidget);

    // General tab content
    expect(find.text('Color Accent'), findsOneWidget);

    // Tap Connection tab
    await tester.tap(find.widgetWithText(Tab, 'Connection'));
    await tester.pumpAndSettle();
    expect(find.text('PC Address'), findsOneWidget);

    // Tap Controller tab
    await tester.tap(find.widgetWithText(Tab, 'Controller'));
    await tester.pumpAndSettle();
    expect(find.text('Enable Tilt Steering'), findsOneWidget);

    // Tap Help tab
    await tester.tap(find.widgetWithText(Tab, 'Help'));
    await tester.pumpAndSettle();
    expect(find.text('Open First-Time Tutorial'), findsOneWidget);
  });
}
