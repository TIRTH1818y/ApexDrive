// lib/core/providers.dart
// All global Riverpod providers.

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'models/app_settings.dart';
import 'models/layout_model.dart';
import 'models/telemetry_model.dart';
import '../network/ws_client.dart';

// ── SharedPreferences singleton ────────────────────────────────────────────────
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError(
      'Override in main with SharedPreferences.getInstance()');
});

// ── Settings ───────────────────────────────────────────────────────────────────
class SettingsNotifier extends Notifier<AppSettings> {
  static const _key = 'app_settings';

  @override
  AppSettings build() {
    final prefs = ref.read(sharedPreferencesProvider);
    final raw = prefs.getString(_key);
    if (raw == null) return const AppSettings();
    try {
      return AppSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const AppSettings();
    }
  }

  void update(AppSettings settings) {
    state = settings;
    _persist();
  }

  void _persist() {
    final prefs = ref.read(sharedPreferencesProvider);
    prefs.setString(_key, jsonEncode(state.toJson()));
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);

// ── Layout storage ─────────────────────────────────────────────────────────────
class LayoutStoreNotifier extends Notifier<Map<String, LayoutModel>> {
  static const _key = 'layouts';
  static const _deletedKey = 'deleted_layout_ids';
  final _uuid = const Uuid();

  Map<String, LayoutModel> _getSeeds() => {
        'classic_gamepad': LayoutModel.classicGamepad(),
        'racing_controller': LayoutModel.racingController(),
        'fps_controller': LayoutModel.fpsController(),
        'custom_layout': LayoutModel.customLayout(),
        // Legacy preserved presets for returning users & backwards compatibility
        'f1_manual': LayoutModel.f1Manual(),
        'f1_gyro': LayoutModel.f1GyroMotion(),
        'f1_auto': LayoutModel.f1Automatic(),
        'f1_pro_cockpit': LayoutModel.f1ProCockpit(),
        'xbox_classic': LayoutModel.xboxClassic(),
        'ps5_classic': LayoutModel.ps5Classic(),
        'minimal_racing': LayoutModel.minimalRacing(),
        'left_handed': LayoutModel.leftHanded(),
      };

  @override
  Map<String, LayoutModel> build() {
    final prefs = ref.read(sharedPreferencesProvider);
    final raw = prefs.getString(_key);
    final seeds = _getSeeds();
    if (raw == null) {
      try {
        prefs.setString(
          _key,
          jsonEncode(seeds.values.map((l) => l.toJson()).toList()),
        );
      } catch (_) {}
      return seeds;
    }
    try {
      final list = jsonDecode(raw) as List;
      final layouts = <String, LayoutModel>{};
      for (final j in list) {
        try {
          if (j is Map<String, dynamic>) {
            final l = LayoutModel.fromJson(j);
            layouts[l.id] = l;
          }
        } catch (_) {
          // ignore corrupted individual layout
        }
      }
      final deleted = prefs.getStringList(_deletedKey) ?? [];
      // Populate any seed that does not yet exist and hasn't been explicitly deleted
      for (final entry in seeds.entries) {
        if (!deleted.contains(entry.key) && !layouts.containsKey(entry.key)) {
          layouts[entry.key] = entry.value;
        }
      }
      // Guarantee Default Controllers remain immutable and clean
      for (final defId in LayoutModel.defaultControllerIds) {
        final factory = seeds[defId];
        if (factory == null) continue;
        final existing = layouts[defId];
        if (existing != null &&
            (existing.controls.length != factory.controls.length ||
                existing.name != factory.name)) {
          // Preserve prior customizations safely under a separate custom ID
          final migratedId = _uuid.v4();
          layouts[migratedId] = existing.copyWith(
            id: migratedId,
            name: '${existing.name} (Custom)',
            isDefault: false,
            templateId: defId,
          );
        }
        layouts[defId] = factory;
      }
      return layouts.isNotEmpty ? layouts : seeds;
    } catch (_) {
      return seeds;
    }
  }

  /// True for user-created / customized controllers shown under "My Custom Controllers".
  static bool isUserCustomLayout(LayoutModel layout) {
    if (layout.isBuiltInDefault) return false;
    if (!layout.isLegacyPreset) return true;
    return layout.updatedAt.difference(layout.createdAt).inSeconds.abs() >= 2;
  }

  /// Saves a layout persistently. Attempting to save a Default controller
  /// automatically forks it into a separate Custom copy so Defaults stay intact.
  LayoutModel saveLayout(LayoutModel layout) {
    final updated = Map<String, LayoutModel>.from(state);
    if (layout.isBuiltInDefault) {
      final newId = _uuid.v4();
      final now = DateTime.now();
      final baseName = layout.name.replaceAll(' (Custom)', '').trim();
      final customCopy = LayoutModel(
        id: newId,
        name: '$baseName Custom',
        description: layout.description ?? 'Custom layout from $baseName',
        isDefault: false,
        templateId: layout.id,
        controls:
            layout.controls.map((c) => c.copyWith(id: _uuid.v4())).toList(),
        createdAt: now,
        updatedAt: now,
      );
      updated[newId] = customCopy;
      state = updated;
      _unmarkDeleted(newId);
      _persist();
      return customCopy;
    }

    final saved = layout.copyWith(
      isDefault: false,
      updatedAt: DateTime.now(),
    );
    updated[saved.id] = saved;
    state = updated;
    _unmarkDeleted(saved.id);
    _persist();
    return saved;
  }

  LayoutModel createCustomLayout({
    required String name,
    String? templateId,
    String? description,
  }) {
    final id = _uuid.v4();
    final now = DateTime.now();
    final template = templateId == null
        ? null
        : (state[templateId] ?? LayoutModel.factoryById(templateId));
    final copiedControls = template == null
        ? <ControlDefinition>[]
        : template.controls.map((c) => c.copyWith(id: _uuid.v4())).toList();

    final layout = LayoutModel(
      id: id,
      name: name.trim().isEmpty ? 'My Controller' : name.trim(),
      description: description ??
          (template != null
              ? 'Custom layout based on ${template.name}'
              : 'Blank custom layout (${copiedControls.length} controls)'),
      isDefault: false,
      templateId: templateId,
      controls: copiedControls,
      createdAt: now,
      updatedAt: now,
    );
    final updated = Map<String, LayoutModel>.from(state);
    updated[id] = layout;
    state = updated;
    _unmarkDeleted(id);
    _persist();
    return layout;
  }

  LayoutModel createLayout(String name) => createCustomLayout(name: name);

  void deleteLayout(String id) {
    if (LayoutModel.defaultControllerIds.contains(id)) return;
    if (state.length <= 1) return; // Keep at least one layout
    final prefs = ref.read(sharedPreferencesProvider);
    final deleted = prefs.getStringList(_deletedKey) ?? [];
    if (!deleted.contains(id)) {
      prefs.setStringList(_deletedKey, [...deleted, id]);
    }
    final updated = Map<String, LayoutModel>.from(state)..remove(id);
    state = updated;
    _persist();
  }

  void resetToFactoryDefaults() {
    final prefs = ref.read(sharedPreferencesProvider);
    prefs.remove(_deletedKey);
    final seeds = _getSeeds();
    state = seeds;
    _persist();
  }

  /// Resets a single built-in layout or template-backed layout.
  LayoutModel? resetCoreLayout(String id) {
    final existing = state[id];
    if (existing != null && !existing.isBuiltInDefault) {
      final tmpl = existing.templateId != null
          ? LayoutModel.factoryById(existing.templateId!)
          : null;
      final resetControls = tmpl == null
          ? <ControlDefinition>[]
          : tmpl.controls.map((c) => c.copyWith(id: _uuid.v4())).toList();
      final updated = existing.copyWith(
        controls: resetControls,
        updatedAt: DateTime.now(),
      );
      return saveLayout(updated);
    }
    final factory = LayoutModel.factoryById(id);
    if (factory == null) return null;
    final updated = Map<String, LayoutModel>.from(state);
    updated[id] = factory;
    state = updated;
    _persist();
    return factory;
  }

  void _unmarkDeleted(String id) {
    final prefs = ref.read(sharedPreferencesProvider);
    final deleted = prefs.getStringList(_deletedKey);
    if (deleted != null && deleted.contains(id)) {
      final updated = List<String>.from(deleted)..remove(id);
      prefs.setStringList(_deletedKey, updated);
    }
  }

  LayoutModel duplicateLayout(String id) {
    final src = state[id] ?? state.values.first;
    final newId = _uuid.v4();
    final now = DateTime.now();
    final copy = LayoutModel(
      id: newId,
      name: '${src.name} Copy',
      description: src.description,
      isDefault: false,
      templateId: src.templateId ?? (src.isBuiltInDefault ? src.id : null),
      controls: src.controls.map((c) => c.copyWith(id: _uuid.v4())).toList(),
      createdAt: now,
      updatedAt: now,
    );
    final updated = Map<String, LayoutModel>.from(state);
    updated[newId] = copy;
    state = updated;
    _unmarkDeleted(newId);
    _persist();
    return copy;
  }

  void renameLayout(String id, String newName) {
    if (LayoutModel.defaultControllerIds.contains(id)) return;
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return;
    final updated = Map<String, LayoutModel>.from(state);
    if (updated.containsKey(id)) {
      updated[id] =
          updated[id]!.copyWith(name: trimmed, updatedAt: DateTime.now());
      state = updated;
      _persist();
    }
  }

  void _persist() {
    try {
      final prefs = ref.read(sharedPreferencesProvider);
      prefs.setString(
        _key,
        jsonEncode(state.values.map((l) => l.toJson()).toList()),
      );
    } catch (_) {}
  }

  /// Import a layout from JSON string. Returns error string or null on success.
  String? importJson(String raw) {
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final layout = LayoutModel.fromJson(j);
      // Ensure unique id
      final id = _uuid.v4();
      final imported = LayoutModel(
        id: id,
        name: '${layout.name} (Imported)',
        controls: layout.controls,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      final updated = Map<String, LayoutModel>.from(state);
      updated[imported.id] = imported;
      state = updated;
      _persist();
      return null;
    } catch (e) {
      return 'Invalid layout: $e';
    }
  }

  String exportJson(String id) {
    final layout = state[id];
    if (layout == null) return '';
    return const JsonEncoder.withIndent('  ').convert(layout.toJson());
  }
}

final layoutStoreProvider =
    NotifierProvider<LayoutStoreNotifier, Map<String, LayoutModel>>(
  LayoutStoreNotifier.new,
);

// ── Active layout (currently selected for play) ───────────────────────────────
final activeLayoutIdProvider = StateProvider<String>((ref) {
  final settings = ref.read(settingsProvider);
  return settings.defaultLayoutId == 'default'
      ? 'classic_gamepad'
      : settings.defaultLayoutId;
});

final activeLayoutProvider = Provider<LayoutModel?>((ref) {
  final id = ref.watch(activeLayoutIdProvider);
  final layouts = ref.watch(layoutStoreProvider);
  return layouts[id] ??
      layouts['classic_gamepad'] ??
      layouts['f1_manual'] ??
      layouts['default'] ??
      layouts.values.firstOrNull;
});

// ── Telemetry ──────────────────────────────────────────────────────────────────
final demoTelemetryActiveProvider = StateProvider<bool>((ref) => false);

class TelemetryNotifier extends Notifier<TelemetryState> {
  Timer? _demoTimer;
  double _step = 0.0;

  @override
  TelemetryState build() {
    final client = ref.read(wsClientProvider.notifier);
    final sub = client.telemetryStream.listen((msg) {
      // Live UDP packets from PC hub override, smoothly merged with state
      state = state.mergeWith(msg.data);
    });

    ref.listen<bool>(demoTelemetryActiveProvider, (prev, next) {
      if (next) {
        _startDemo();
      } else {
        _stopDemo();
      }
    });

    ref.onDispose(() {
      sub.cancel();
      _stopDemo();
    });

    return TelemetryState.empty();
  }

  void _startDemo() {
    _demoTimer?.cancel();
    _step = 0.0;
    _demoTimer = Timer.periodic(const Duration(milliseconds: 33), (_) {
      _step += 0.05;
      final cycle = (_step % 20.0) / 20.0;
      double speed;
      int gearIdx;
      double rpm;
      double throttle = 0.0;
      double brake = 0.0;
      bool drs = false;

      if (cycle < 0.7) {
        final frac = cycle / 0.7;
        speed = 80.0 + frac * 245.0; // 80 -> 325 km/h
        gearIdx = 1 + (frac * 7).floor().clamp(0, 7); // 1..8
        final gearFrac = (frac * 7) - (gearIdx - 1);
        rpm = 6000.0 + gearFrac * 7000.0;
        throttle = 1.0;
        brake = 0.0;
        drs = (gearIdx >= 7);
      } else {
        final frac = (cycle - 0.7) / 0.3;
        speed = (1.0 - frac) * 325.0;
        gearIdx = (8 - (frac * 7).floor()).clamp(1, 8);
        rpm = 4500.0 + (1.0 - frac) * 5500.0;
        throttle = 0.0;
        brake = 0.95;
        drs = false;
      }

      state = TelemetryState(
        speed: speed.roundToDouble(),
        rpm: rpm.roundToDouble(),
        gear: gearIdx, // 1..8 forward gears
        throttle: throttle,
        brake: brake,
        steering: (math.sin(_step * 0.8) * 0.25),
        position: 3,
        currentLap: 5,
        totalLaps: 53,
        lastLapTime: const Duration(minutes: 1, seconds: 24, milliseconds: 350),
        currentLapTime: Duration(milliseconds: ((_step * 500).toInt() % 90000)),
        bestLapTime: const Duration(minutes: 1, seconds: 23, milliseconds: 890),
        tyreTempFl: (92.0 + math.sin(_step * 0.1) * 4).roundToDouble(),
        tyreTempFr: (94.0 + math.sin(_step * 0.1 + 1) * 4).roundToDouble(),
        tyreTempRl: (88.0 + math.cos(_step * 0.1) * 3).roundToDouble(),
        tyreTempRr: (90.0 + math.cos(_step * 0.1 + 1) * 3).roundToDouble(),
        ersDeployLevel: drs ? 0.85 : 0.40,
        drsAllowed: drs,
        fuelLevel: 45.2,
        fuelRemainingLaps: 1.4,
        receivedAt: DateTime.now(),
      );
    });
  }

  void _stopDemo() {
    _demoTimer?.cancel();
    _demoTimer = null;
    state = TelemetryState.empty();
  }
}

final telemetryProvider =
    NotifierProvider<TelemetryNotifier, TelemetryState>(TelemetryNotifier.new);
