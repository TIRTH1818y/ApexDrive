// test/preset_persistence_and_lbrb_test.dart
// Comprehensive tests for:
// 1. Default protection & custom layout save/load/duplicate/rename/delete persistence
// 2. LB/RB menu controls for racing
// 3. Two-section Home screen (Default Controllers + My Custom Controllers)

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:apexdrive_f1/core/models/control_type.dart';
import 'package:apexdrive_f1/core/models/layout_model.dart';
import 'package:apexdrive_f1/core/providers.dart';
import 'package:apexdrive_f1/features/home/preset_gallery_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('1. Preset Save/Load Persistence & Default Immutability Tests', () {
    test('User edits to legacy preset (e.g. f1_manual) survive app restarts',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final container1 = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
      );

      final initialLayouts = container1.read(layoutStoreProvider);
      expect(initialLayouts.containsKey('f1_manual'), isTrue);
      final originalF1 = initialLayouts['f1_manual']!;

      const customControl = ControlDefinition(
        id: 'user_added_button',
        type: ControlType.customButton,
        nx: 0.5,
        ny: 0.5,
        nw: 0.1,
        nh: 0.1,
        appearance: ControlAppearance(label: 'CUSTOM_TEST'),
        behaviour: ControlBehaviour(gamepadAction: 'btn_a'),
      );
      final modifiedF1 = originalF1.copyWith(
        name: 'My Custom F1 Manual Rig',
        controls: [...originalF1.controls, customControl],
      );

      container1.read(layoutStoreProvider.notifier).saveLayout(modifiedF1);
      container1.dispose();

      final container2 = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
      );

      final reloadedF1 = container2.read(layoutStoreProvider)['f1_manual'];
      expect(reloadedF1, isNotNull);
      expect(reloadedF1!.name, 'My Custom F1 Manual Rig');
      expect(
          reloadedF1.controls.any((c) => c.id == 'user_added_button'), isTrue);
      container2.dispose();
    });

    test('Default Controllers cannot be overwritten or deleted directly',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
      );
      final notifier = container.read(layoutStoreProvider.notifier);

      final origClassic =
          container.read(layoutStoreProvider)['classic_gamepad']!;
      final saved = notifier.saveLayout(origClassic.copyWith(controls: []));
      expect(saved.id, isNot('classic_gamepad'));
      expect(saved.isBuiltInDefault, isFalse);
      expect(
        container.read(layoutStoreProvider)['classic_gamepad']!.controls.length,
        equals(origClassic.controls.length),
      );

      notifier.deleteLayout('classic_gamepad');
      expect(
        container.read(layoutStoreProvider).containsKey('classic_gamepad'),
        isTrue,
      );
      container.dispose();
    });

    test(
        'Custom layout creation, rename, duplication, and deletion survive restarts',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final container1 = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
      );

      final created = container1
          .read(layoutStoreProvider.notifier)
          .createCustomLayout(
              name: 'Endurance GT3', templateId: 'racing_controller');
      expect(created.id, isNotEmpty);
      expect(created.name, 'Endurance GT3');
      expect(created.isDefault, isFalse);

      container1
          .read(layoutStoreProvider.notifier)
          .renameLayout(created.id, 'GT3 Sprint');

      final duplicated = container1
          .read(layoutStoreProvider.notifier)
          .duplicateLayout(created.id);
      expect(duplicated.name, 'GT3 Sprint Copy');

      container1.dispose();

      final container2 = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
      );

      expect(
          container2.read(layoutStoreProvider)[created.id]?.name, 'GT3 Sprint');
      expect(container2.read(layoutStoreProvider).containsKey(duplicated.id),
          isTrue);

      container2.read(layoutStoreProvider.notifier).deleteLayout(created.id);
      expect(container2.read(layoutStoreProvider).containsKey(created.id),
          isFalse);
      container2.dispose();

      final container3 = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
      );
      expect(container3.read(layoutStoreProvider).containsKey(created.id),
          isFalse);
      expect(container3.read(layoutStoreProvider).containsKey(duplicated.id),
          isTrue);
      container3.dispose();
    });

    test('Deleted seed presets do NOT resurrect unless user resets to defaults',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final container1 = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
      );

      container1.read(layoutStoreProvider.notifier).deleteLayout('ps5_classic');
      expect(container1.read(layoutStoreProvider).containsKey('ps5_classic'),
          isFalse);
      container1.dispose();

      final container2 = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
      );

      expect(container2.read(layoutStoreProvider).containsKey('ps5_classic'),
          isFalse);

      container2.read(layoutStoreProvider.notifier).resetToFactoryDefaults();
      expect(container2.read(layoutStoreProvider).containsKey('ps5_classic'),
          isTrue);
      container2.dispose();
    });
  });

  group('2. LB/RB Shoulder Controls for Racing Tests', () {
    test('f1Manual includes dedicated, visible LB and RB shoulder controls',
        () {
      final layout = LayoutModel.f1Manual();
      final lb = layout.controls.firstWhere((c) => c.type == ControlType.btnLb);
      final rb = layout.controls.firstWhere((c) => c.type == ControlType.btnRb);

      expect(lb.behaviour.gamepadAction, 'btn_lb');
      expect(rb.behaviour.gamepadAction, 'btn_rb');
      expect(lb.appearance.label, 'LB');
      expect(rb.appearance.label, 'RB');
    });

    test('xboxClassic maps LB and RB directly to btn_lb and btn_rb', () {
      final layout = LayoutModel.xboxClassic();
      final lb = layout.controls.firstWhere((c) => c.id == 'xbox_lb');
      final rb = layout.controls.firstWhere((c) => c.id == 'xbox_rb');
      expect(lb.behaviour.gamepadAction, 'btn_lb');
      expect(rb.behaviour.gamepadAction, 'btn_rb');
    });
  });

  group('3. Two-Section 2-Column Home Screen Tests', () {
    testWidgets(
        'Home displays Default Controllers, My Custom Controllers empty state, and Create Controller CTA',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: const MaterialApp(
            home: PresetGalleryScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Connection bar & section headings
      expect(find.text('ApexDrive'), findsOneWidget);
      expect(find.text('Not Connected'), findsOneWidget);
      expect(find.text('Default Controllers'), findsOneWidget);
      expect(find.text('My Custom Controllers'), findsOneWidget);

      // All 3 default controllers shown cleanly in 2-column grid
      expect(find.text('Classic Gamepad', skipOffstage: false), findsOneWidget);
      expect(
          find.text('Racing Controller', skipOffstage: false), findsOneWidget);
      expect(find.text('FPS Controller', skipOffstage: false), findsOneWidget);

      // Empty state & Create Controller button when no custom controllers exist
      expect(find.text('No Custom Controllers Yet', skipOffstage: false),
          findsOneWidget);
      expect(find.text('+ Create Controller', skipOffstage: false),
          findsOneWidget);
      // No extra Select / Start Controller dock buttons required
      expect(find.textContaining('Start Controller'), findsNothing);
    });

    test('Selecting a preset persists selected ID to SharedPreferences',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
      );

      container.read(activeLayoutIdProvider.notifier).state = 'fps_controller';
      final s = container.read(settingsProvider);
      container
          .read(settingsProvider.notifier)
          .update(s.copyWith(defaultLayoutId: 'fps_controller'));

      final rawSettings = prefs.getString('app_settings');
      expect(rawSettings, isNotNull);
      final decoded = jsonDecode(rawSettings!) as Map<String, dynamic>;
      expect(decoded['defaultLayoutId'], 'fps_controller');
      container.dispose();

      final container2 = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
      );
      expect(container2.read(activeLayoutIdProvider), 'fps_controller');
      container2.dispose();
    });
  });
}
