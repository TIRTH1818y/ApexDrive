// test/layout_model_test.dart
// Unit tests for the layout model, editor state, and protocol.

import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:apexdrive_f1/core/models/layout_model.dart';
import 'package:apexdrive_f1/core/models/control_type.dart';
import 'package:apexdrive_f1/features/editor/editor_state.dart';
import 'package:apexdrive_f1/network/ws_protocol.dart';

void main() {
  // ── Layout serialisation ────────────────────────────────────────────────────
  group('LayoutModel', () {
    test('serialises and deserialises correctly', () {
      final layout = LayoutModel.defaultLayout();
      final json = layout.toJson();
      final restored = LayoutModel.fromJson(json);

      expect(restored.id, equals(layout.id));
      expect(restored.name, equals(layout.name));
      expect(restored.controls.length, equals(layout.controls.length));
      expect(restored.version, equals(LayoutModel.currentVersion));
    });

    test('rejects future version numbers', () {
      final json = {
        'version': 999,
        'id': 'test',
        'name': 'Test',
        'controls': [],
        'createdAt': DateTime.now().toIso8601String(),
        'updatedAt': DateTime.now().toIso8601String(),
      };
      expect(() => LayoutModel.fromJson(json), throwsA(isA<FormatException>()));
    });

    test('default layout has at least 5 controls', () {
      final layout = LayoutModel.defaultLayout();
      expect(layout.controls.length, greaterThanOrEqualTo(5));
    });

    test('all controls have normalised coordinates', () {
      final layout = LayoutModel.defaultLayout();
      for (final c in layout.controls) {
        expect(c.nx, inInclusiveRange(0.0, 1.0));
        expect(c.ny, inInclusiveRange(0.0, 1.0));
        expect(c.nw, inInclusiveRange(0.0, 1.0));
        expect(c.nh, inInclusiveRange(0.0, 1.0));
      }
    });
  });

  // ── Control behaviour ────────────────────────────────────────────────────────
  group('ControlBehaviour', () {
    test('dead zone suppresses small values', () {
      const b = ControlBehaviour(deadZone: 0.1, sensitivity: 1.0);
      expect(b.process(0.05), equals(0.0));
      expect(b.process(-0.05), equals(0.0));
    });

    test('values outside dead zone are remapped', () {
      const b = ControlBehaviour(deadZone: 0.1, sensitivity: 1.0);
      final v = b.process(0.5);
      expect(v, greaterThan(0.0));
      expect(v, lessThanOrEqualTo(1.0));
    });

    test('inversion flips sign', () {
      const b =
          ControlBehaviour(deadZone: 0.0, inverted: true, sensitivity: 1.0);
      final pos = b.process(0.5);
      final neg =
          const ControlBehaviour(deadZone: 0.0, sensitivity: 1.0).process(0.5);
      expect(pos, equals(-neg));
    });

    test('output is clamped to minValue..maxValue', () {
      const b = ControlBehaviour(
        deadZone: 0.0,
        sensitivity: 5.0,
        minValue: 0.0,
        maxValue: 1.0,
      );
      expect(b.process(1.0), lessThanOrEqualTo(1.0));
      expect(b.process(-1.0), greaterThanOrEqualTo(0.0));
    });

    test('steering range is -1..1', () {
      const b = ControlBehaviour(deadZone: 0.0, minValue: -1.0, maxValue: 1.0);
      expect(b.process(1.5), equals(1.0));
      expect(b.process(-1.5), equals(-1.0));
    });

    test('pedal range is 0..1', () {
      const b = ControlBehaviour(deadZone: 0.0, minValue: 0.0, maxValue: 1.0);
      expect(b.process(-0.5), equals(0.0));
    });
  });

  // ── Editor state ──────────────────────────────────────────────────────────────
  group('EditorState', () {
    late EditorState state;

    setUp(() {
      state = EditorState(
        layoutId: 'test',
        controls: List.from(LayoutModel.defaultLayout().controls),
      );
    });

    test('undo/redo round-trip restores controls', () {
      final original = state.controls.length;
      final afterAdd = state.addControl(_dummyControl('a'));
      expect(afterAdd.controls.length, equals(original + 1));

      final afterUndo = afterAdd.undo();
      expect(afterUndo.controls.length, equals(original));

      final afterRedo = afterUndo.redo();
      expect(afterRedo.controls.length, equals(original + 1));
    });

    test('cannot undo beyond initial state', () {
      expect(state.canUndo, isFalse);
      final same = state.undo();
      expect(same.controls.length, equals(state.controls.length));
    });

    test('deleteControl removes the control', () {
      final id = state.controls.first.id;
      final after = state.deleteControl(id);
      expect(after.controls.any((c) => c.id == id), isFalse);
    });

    test('deleteControl deselects deleted control', () {
      final id = state.controls.first.id;
      final withSel = state.selectControl(id);
      final after = withSel.deleteControl(id);
      expect(after.selectedId, isNull);
    });

    test('duplicateControl creates a new id', () {
      final id = state.controls.first.id;
      final after = state.duplicateControl(id, 'new-id');
      expect(after.controls.any((c) => c.id == 'new-id'), isTrue);
      expect(after.controls.any((c) => c.id == id), isTrue);
    });

    test('moveControl respects canvas bounds', () {
      final def = state.controls.first;
      // Move far out of bounds
      final after = state.moveControl(def.id, -9999, -9999, 800, 400);
      final moved = after.controls.firstWhere((c) => c.id == def.id);
      expect(moved.nx, greaterThanOrEqualTo(0.0));
      expect(moved.ny, greaterThanOrEqualTo(0.0));
    });

    test('resetLayout restores defaults', () {
      final defaults = LayoutModel.defaultLayout().controls;
      final after = state.addControl(_dummyControl('extra'));
      final reset = after.resetLayout(defaults);
      expect(reset.controls.length, equals(defaults.length));
    });

    test('toggleLock flips locked state', () {
      final id = state.controls.first.id;
      final locked = state.toggleLock(id);
      expect(locked.controls.firstWhere((c) => c.id == id).locked, isTrue);
      final unlocked = locked.toggleLock(id);
      expect(unlocked.controls.firstWhere((c) => c.id == id).locked, isFalse);
    });

    test('bringForward increases zOrder', () {
      final def = state.controls.first;
      final original = def.zOrder;
      final after = state.bringForward(def.id);
      final updated = after.controls.firstWhere((c) => c.id == def.id);
      expect(updated.zOrder, greaterThan(original));
    });
  });

  // ── WebSocket protocol ────────────────────────────────────────────────────────
  group('WsProtocol', () {
    test('ControlStateMsg serialises and deserialises', () {
      const msg = ControlStateMsg(
        seq: 42,
        steering: -0.5,
        throttle: 0.8,
        brake: 0.0,
        buttons: {'btn_drs': true},
      );
      final json = msg.toJson();
      final restored = WsMessage.fromJson(json) as ControlStateMsg;
      expect(restored.seq, equals(42));
      expect(restored.steering, closeTo(-0.5, 0.001));
      expect(restored.throttle, closeTo(0.8, 0.001));
      expect(restored.buttons['btn_drs'], isTrue);
    });

    test('ButtonEventMsg round-trip', () {
      const msg = ButtonEventMsg(seq: 1, action: 'btn_gear_up', pressed: true);
      final restored = WsMessage.fromJson(msg.toJson()) as ButtonEventMsg;
      expect(restored.action, equals('btn_gear_up'));
      expect(restored.pressed, isTrue);
    });

    test('HeartbeatMsg type is correct', () {
      const msg = HeartbeatMsg(seq: 7);
      final j = jsonDecode(msg.toJson()) as Map;
      expect(j['type'], equals('heartbeat'));
      expect(j['seq'], equals(7));
    });

    test('PairingMsg includes deviceName', () {
      const msg = PairingMsg(seq: 1, deviceName: 'TestPhone', token: 'tok123');
      final j = jsonDecode(msg.toJson()) as Map;
      expect(j['deviceName'], equals('TestPhone'));
      expect(j['token'], equals('tok123'));
    });

    test('TelemetryMsg preserves data map', () {
      const msg = TelemetryMsg(seq: 5, data: {'speed': 200.5, 'gear': 6});
      final restored = WsMessage.fromJson(msg.toJson()) as TelemetryMsg;
      expect(restored.data['speed'], closeTo(200.5, 0.001));
      expect(restored.data['gear'], equals(6));
    });

    test('Unknown type defaults to error', () {
      const raw = '{"type":"unknownXYZ","seq":1,"protocolVersion":"1.0"}';
      final msg = WsMessage.fromJson(raw);
      expect(msg.type, equals(WsMsgType.error));
    });
  });

  // ── Control types ─────────────────────────────────────────────────────────────
  group('ControlType', () {
    test('all types have a displayName', () {
      for (final t in ControlType.values) {
        expect(t.displayName, isNotEmpty);
      }
    });

    test('analogue controls are flagged correctly', () {
      expect(ControlType.steeringWheel.isAnalogue, isTrue);
      expect(ControlType.drs.isAnalogue, isFalse);
      expect(ControlType.throttlePedalV.isAnalogue, isTrue);
    });

    test('dashboard controls are flagged correctly', () {
      expect(ControlType.speedGauge.isDashboard, isTrue);
      expect(ControlType.gearUp.isDashboard, isFalse);
    });
  });
}

// ── Helpers ────────────────────────────────────────────────────────────────────
ControlDefinition _dummyControl(String id) => ControlDefinition(
      id: id,
      type: ControlType.customButton,
      nx: 0.5,
      ny: 0.5,
      nw: 0.1,
      nh: 0.1,
      appearance: const ControlAppearance(),
      behaviour: const ControlBehaviour(),
    );
