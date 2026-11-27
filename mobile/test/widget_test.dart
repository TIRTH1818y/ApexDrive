import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:apexdrive_f1/core/models/app_settings.dart';
import 'package:apexdrive_f1/core/providers.dart';
import 'package:apexdrive_f1/main.dart';

void main() {
  testWidgets('ApexDriveApp smoke test', (WidgetTester tester) async {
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
        child: const ApexDriveApp(),
      ),
    );

    // Verify app renders
    expect(find.byType(ApexDriveApp), findsOneWidget);
  });
}
