// test/editor_screen_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:apexdrive_f1/core/models/layout_model.dart';
import 'package:apexdrive_f1/core/providers.dart';
import 'package:apexdrive_f1/features/editor/control_library_panel.dart';
import 'package:apexdrive_f1/features/editor/editor_screen.dart';
import 'package:apexdrive_f1/features/editor/property_inspector.dart';
import 'package:apexdrive_f1/theme/app_theme.dart';

void main() {
  testWidgets(
      'EditorScreen shows top overlay toolbar, Visual Button Library, and editing tools with zero side panel',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
    );
    final custom = container
        .read(layoutStoreProvider.notifier)
        .createCustomLayout(
            name: 'Test Custom Rig', templateId: 'classic_gamepad');

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.dark,
          home: EditorScreen(layoutId: custom.id),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Side panel PropertyInspector should NOT be docked on canvas
    expect(find.byType(PropertyInspector), findsNothing);

    // Verify all essential top toolbar actions
    expect(find.text('Add Control'), findsOneWidget);
    expect(find.text('Select'), findsOneWidget);
    expect(find.text('Move'), findsOneWidget);
    expect(find.text('Resize'), findsOneWidget);
    expect(find.text('Mapping'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);
    expect(find.text('Redo'), findsOneWidget);
    expect(find.text('Reset'), findsOneWidget);
    expect(find.text('Advanced'), findsOneWidget);
    expect(find.text('Save'), findsOneWidget);
    expect(find.text('Play'), findsOneWidget);

    // Tap Add Control -> Visual Button Library opens with graphic categories
    await tester.tap(find.text('Add Control'));
    await tester.pumpAndSettle();
    expect(find.text('CONTROL LIBRARY'), findsOneWidget);
    expect(find.byType(ControlLibraryPanel), findsOneWidget);
    expect(find.text('PlayStation'), findsOneWidget);

    // Add a Custom Button from the visual library
    final beforeCount =
        container.read(layoutStoreProvider)[custom.id]!.controls.length;
    await tester.tap(find.text('Custom & Menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Custom Button').first);
    await tester.pumpAndSettle();

    // Library closed & control added/selected
    expect(find.byType(ControlLibraryPanel), findsNothing);
    expect(find.text('CUSTOM'), findsOneWidget);

    // Tap Mapping -> opens compact Button Mapping modal
    await tester.tap(find.text('Mapping'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Button Mapping'), findsOneWidget);
    expect(find.text('Display Label'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    // Resize mode toggles size stepper pill cleanly
    await tester.tap(find.text('Resize'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.add_circle_outline), findsOneWidget);

    // Delete removes the added control cleanly
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('CUSTOM'), findsNothing);

    // Undo restores the deleted control
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('CUSTOM'), findsOneWidget);

    // Save persists changes cleanly without touching Default Controllers
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(
      container.read(layoutStoreProvider)[custom.id]!.controls.length,
      equals(beforeCount + 1),
    );
    expect(
      container.read(layoutStoreProvider)['classic_gamepad']!.controls.length,
      equals(LayoutModel.classicGamepad().controls.length),
    );
  });

  testWidgets('Editing a Default controller saves as a separate Custom Copy',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const EditorScreen(layoutId: 'classic_gamepad'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Add a control then Save
    await tester.tap(find.text('Add Control'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Left Stick (L3)').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    // Classic Gamepad default stays untouched
    final all = container.read(layoutStoreProvider);
    expect(
      all['classic_gamepad']!.controls.length,
      equals(LayoutModel.classicGamepad().controls.length),
    );
    // Custom copy created under My Custom Controllers
    final customs = all.values.where(LayoutStoreNotifier.isUserCustomLayout);
    expect(customs.length, equals(1));
    expect(
      customs.first.controls.length,
      equals(LayoutModel.classicGamepad().controls.length + 1),
    );
  });
}
