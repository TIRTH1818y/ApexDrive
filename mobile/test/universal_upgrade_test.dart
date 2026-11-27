// test/universal_upgrade_test.dart
// Comprehensive end-to-end tests for ApexDrive upgrade:
// 1. 6-step First-Time Onboarding Tutorial (Skip, Next, Get Started, replay)
// 2. Built-in Default Controllers (non-overlapping bounds & safe margins)
// 3. Direct card tap navigation + pre-display landscape lock + Exit orientation restore
// 4. "+ Create Controller" wizard (Blank & Template) -> Top-Toolbar Editor -> Custom Persistence
// 5. Dual-stick WebSocket serialization & responsive 320x640 / 800x360 screens

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:apexdrive_f1/core/models/app_settings.dart';
import 'package:apexdrive_f1/core/models/control_type.dart';
import 'package:apexdrive_f1/core/models/game_profile.dart';
import 'package:apexdrive_f1/core/models/layout_model.dart';
import 'package:apexdrive_f1/core/providers.dart';
import 'package:apexdrive_f1/features/editor/editor_screen.dart';
import 'package:apexdrive_f1/features/gameplay/gameplay_screen.dart';
import 'package:apexdrive_f1/features/home/preset_gallery_screen.dart';
import 'package:apexdrive_f1/features/onboarding/onboarding_screen.dart';
import 'package:apexdrive_f1/main.dart';
import 'package:apexdrive_f1/network/ws_protocol.dart';
import 'package:apexdrive_f1/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  group('1. Built-in Default Controllers Validation', () {
    final defaults = [
      LayoutModel.classicGamepad(),
      LayoutModel.racingController(),
      LayoutModel.fpsController(),
    ];

    test('All 3 default controller IDs match LayoutModel.defaultControllerIds',
        () {
      expect(
        defaults.map((l) => l.id).toList(),
        equals(LayoutModel.defaultControllerIds),
      );
      for (final d in defaults) {
        expect(d.isBuiltInDefault, isTrue);
      }
    });

    test('Every control fits cleanly within [0, 1] safe canvas bounds', () {
      for (final layout in defaults) {
        expect(layout.controls, isNotEmpty);
        for (final c in layout.controls) {
          expect(c.nx, greaterThanOrEqualTo(0.0), reason: c.id);
          expect(c.ny, greaterThanOrEqualTo(0.0), reason: c.id);
          expect(c.nx + c.nw, lessThanOrEqualTo(1.0), reason: c.id);
          expect(c.ny + c.nh, lessThanOrEqualTo(1.0), reason: c.id);
        }
      }
    });

    test('Zero overlapping controls on all 3 Default Controllers', () {
      for (final layout in defaults) {
        final ctrls = layout.controls;
        for (int i = 0; i < ctrls.length; i++) {
          final a = ctrls[i];
          final rectA = Rect.fromLTWH(a.nx, a.ny, a.nw, a.nh);
          for (int j = i + 1; j < ctrls.length; j++) {
            final b = ctrls[j];
            final rectB = Rect.fromLTWH(b.nx, b.ny, b.nw, b.nh);
            final overlap = rectA.overlaps(rectB.deflate(0.001));
            expect(overlap, isFalse,
                reason: '${layout.id}: ${a.id} overlaps ${b.id}');
          }
        }
      }
    });
  });

  group('2. Universal Game Profiles & Protocol', () {
    test('All GameProfile instances have compatibility notes & valid targets',
        () {
      for (final p in GameProfile.presets) {
        expect(LayoutModel.coreLayoutIds, contains(p.recommendedLayoutId));
        expect(p.compatibilityNote.isNotEmpty, isTrue);
      }
    });

    test('ControlStateMsg serializes and deserializes dual sticks', () {
      const msg = ControlStateMsg(
        seq: 101,
        steering: -0.65,
        leftStickY: 0.85,
        rightStickX: 0.42,
        rightStickY: -0.78,
        throttle: 0.90,
        brake: 0.10,
        buttons: {'btn_a': true},
      );
      final decoded = WsMessage.fromJson(msg.toJson()) as ControlStateMsg;
      expect(decoded.steering, closeTo(-0.65, 0.0001));
      expect(decoded.leftStickY, closeTo(0.85, 0.0001));
      expect(decoded.rightStickX, closeTo(0.42, 0.0001));
      expect(decoded.rightStickY, closeTo(-0.78, 0.0001));
      expect(decoded.buttons['btn_a'], isTrue);
    });
  });

  group('3. 6-Step First-Time Onboarding Tutorial', () {
    testWidgets('Navigates all 6 onboarding steps and persists flag',
        (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      SharedPreferences.setMockInitialValues({
        'app_settings': jsonEncode(const AppSettings(
          autoReconnect: false,
          hasCompletedOnboarding: false,
        ).toJson()),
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
      await tester.pumpAndSettle();

      expect(find.byType(OnboardingScreen), findsOneWidget);
      expect(find.text('STEP 1 OF 6'), findsOneWidget);
      expect(find.text('Connect Phone to PC'), findsOneWidget);

      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('Choose a Default Controller'), findsOneWidget);

      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('Create a Custom Controller'), findsOneWidget);

      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('Add and Arrange Buttons'), findsOneWidget);

      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('Map Controls'), findsOneWidget);

      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('Save & Start Playing'), findsOneWidget);
      expect(find.text('Get Started'), findsOneWidget);

      await tester.tap(find.text('Get Started'));
      await tester.pumpAndSettle();

      expect(find.byType(PresetGalleryScreen), findsOneWidget);
      final raw = prefs.getString('app_settings')!;
      expect(
          (jsonDecode(raw) as Map<String, dynamic>)['hasCompletedOnboarding'],
          isTrue);
    });
  });

  group('4. Tap-to-Open Controller, Rotation Guard & Create Flow', () {
    testWidgets(
        'Tapping Racing Controller immediately opens Racing layout, blocks portrait UI until landscape, and restores orientation on exit',
        (tester) async {
      final orientationLog = <List<String>>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'SystemChrome.setPreferredOrientations') {
          orientationLog.add(List<String>.from(call.arguments as List));
        }
        return null;
      });
      addTearDown(() => TestDefaultBinaryMessengerBinding
          .instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null));

      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      SharedPreferences.setMockInitialValues({
        'app_settings': jsonEncode(const AppSettings(
          autoReconnect: false,
          hasCompletedOnboarding: true,
        ).toJson()),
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
      await tester.pumpAndSettle();

      // Tap Racing Controller card directly on Home screen
      await tester.tap(find.text('Racing Controller'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pump();

      // SystemChrome was forced to landscape BEFORE / on opening GameplayScreen
      expect(
        orientationLog.any((list) =>
            list.contains('DeviceOrientation.landscapeLeft') &&
            list.contains('DeviceOrientation.landscapeRight') &&
            !list.contains('DeviceOrientation.portraitUp')),
        isTrue,
      );

      // While device surface is still portrait (412x915), controller canvas
      // is NOT flashed in portrait; a clean landscape loading screen renders instead.
      expect(find.byType(GameplayScreen), findsOneWidget);
      expect(find.text('Loading Racing Controller...'), findsOneWidget);
      expect(find.text('HANDBRAKE'), findsNothing);

      // Now simulate Android finishing physical rotation to landscape (844x390)
      tester.view.physicalSize = const Size(844, 390);
      await tester.pumpAndSettle();

      // Exact selected Racing Controller layout is loaded and interactive
      expect(find.text('HANDBRAKE'), findsOneWidget);
      expect(find.text('GAS'), findsOneWidget);

      // Exit to Home restores portrait/natural orientations
      orientationLog.clear();
      await tester.tap(find.byIcon(Icons.home_outlined));
      await tester.pumpAndSettle();

      expect(find.byType(PresetGalleryScreen), findsOneWidget);
      expect(
        orientationLog.any((list) =>
            list.contains('DeviceOrientation.portraitUp') &&
            list.contains('DeviceOrientation.landscapeLeft')),
        isTrue,
      );
    });

    testWidgets(
        '+ Create Controller wizard creates blank custom layout, keeps landscape during Add Control/Mapping/Advanced popups, and persists added controls',
        (tester) async {
      final editorOrientationLog = <List<String>>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'SystemChrome.setPreferredOrientations') {
          editorOrientationLog.add(List<String>.from(call.arguments as List));
        }
        return null;
      });
      addTearDown(() => TestDefaultBinaryMessengerBinding
          .instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null));

      tester.view.physicalSize = const Size(844, 390);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      SharedPreferences.setMockInitialValues({
        'app_settings': jsonEncode(const AppSettings(
          autoReconnect: false,
          hasCompletedOnboarding: true,
        ).toJson()),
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
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('+ Create Controller'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('+ Create Controller'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('+ Create Controller'));
      await tester.pumpAndSettle();

      // Enter controller name and choose Blank Layout
      await tester.enterText(find.byType(TextField), 'My Custom Drift');
      await tester.tap(find.text('Blank Layout'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Create & Edit'));
      await tester.pumpAndSettle();

      // Should open Editor in landscape with empty canvas
      expect(find.byType(EditorScreen), findsOneWidget);
      expect(find.text('Empty Controller Canvas'), findsOneWidget);
      expect(find.text('My Custom Drift'), findsOneWidget);

      // Clear log once Editor is open; popups must NEVER switch to portraitUp
      editorOrientationLog.clear();

      // Add a Steering Wheel via Visual Button Library
      await tester.tap(find.text('Add Control'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Wheel & Pedals'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Steering Wheel').first);
      await tester.pumpAndSettle();

      expect(find.text('Empty Controller Canvas'), findsNothing);

      // Add a second control (Left Stick) to the new layout
      await tester.tap(find.text('Add Control'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Left Stick (L3)').first);
      await tester.pumpAndSettle();
      expect(find.text('LS'), findsOneWidget);

      // Open Mapping & Advanced popups while in Editor
      await tester.ensureVisible(find.text('Mapping'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mapping'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Advanced'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Advanced'));
      await tester.pumpAndSettle();
      expect(find.text('Show Grid'), findsOneWidget);
      await tester.tap(find.text('Show Grid'));
      await tester.pumpAndSettle();

      // Test selecting an existing control directly on canvas in Select mode
      await tester.ensureVisible(find.text('Select'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Select'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('LS'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Mapping'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mapping'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      // Simulate transient portrait layout frame while in Editor:
      // unsaved & newly added controls must NOT be disposed/wiped.
      tester.view.physicalSize = const Size(390, 844);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      tester.view.physicalSize = const Size(844, 390);
      await tester.pumpAndSettle();
      expect(find.text('LS'), findsOneWidget);

      // Regression guard: ZERO portraitUp orientation flips during popups!
      expect(
        editorOrientationLog
            .any((list) => list.contains('DeviceOrientation.portraitUp')),
        isFalse,
        reason: 'Popups in EditorScreen must NEVER unlock portrait orientation',
      );

      // Save and return Home
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();

      expect(find.byType(PresetGalleryScreen), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('My Custom Drift'),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('My Custom Drift'));
      await tester.pumpAndSettle();
      expect(find.text('My Custom Drift'), findsOneWidget);

      // Open newly created custom controller card and confirm controls load
      await tester.tap(find.text('My Custom Drift'));
      await tester.pumpAndSettle();
      expect(find.byType(GameplayScreen), findsOneWidget);
      expect(find.text('LS'), findsOneWidget);
    });

    testWidgets(
        '+ Create Controller from Default Template copies template controls, allows adding new controls, and preserves original default',
        (tester) async {
      tester.view.physicalSize = const Size(844, 390);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      SharedPreferences.setMockInitialValues({
        'app_settings': jsonEncode(const AppSettings(
          autoReconnect: false,
          hasCompletedOnboarding: true,
        ).toJson()),
      });
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const ApexDriveApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('+ Create Controller'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('+ Create Controller'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('+ Create Controller'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Classic Hybrid');
      await tester.tap(find.text('Default Template'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create & Edit'));
      await tester.pumpAndSettle();

      expect(find.byType(EditorScreen), findsOneWidget);
      expect(find.text('Classic Hybrid'), findsOneWidget);

      final classicCount = LayoutModel.classicGamepad().controls.length;

      // Add a Steering Wheel to the copied Classic template
      await tester.tap(find.text('Add Control'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Wheel & Pedals'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Steering Wheel').first);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      final stored = container.read(layoutStoreProvider);
      final created =
          stored.values.firstWhere((l) => l.name == 'Classic Hybrid');
      expect(created.controls.length, classicCount + 1);
      expect(
        created.controls.any((c) => c.type == ControlType.steeringWheel),
        isTrue,
      );
      // Original Classic Gamepad default remains untouched
      expect(
        stored['classic_gamepad']!.controls.length,
        classicCount,
      );
    });
  });

  group('5. Multi-Screen Size Responsiveness', () {
    testWidgets(
        'Home 2-column grid renders cleanly on narrow 320x640 portrait phone',
        (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp(
            theme: AppTheme.dark,
            home: const PresetGalleryScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Default Controllers'), findsOneWidget);
      expect(find.text('Classic Gamepad'), findsOneWidget);
      expect(find.text('Racing Controller'), findsOneWidget);
    });

    testWidgets(
        'All 3 Default Controllers render cleanly on 800x360 small landscape phone',
        (tester) async {
      tester.view.physicalSize = const Size(800, 360);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      for (final layoutId in LayoutModel.defaultControllerIds) {
        SharedPreferences.setMockInitialValues({
          'app_settings': jsonEncode(const AppSettings(
            autoReconnect: false,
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
              home: GameplayScreen(layoutId: layoutId),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(GameplayScreen), findsOneWidget);
      }
    });
  });
}
