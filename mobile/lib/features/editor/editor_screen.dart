// lib/features/editor/editor_screen.dart
// Redesigned beginner-friendly Controller Layout Editor:
// - ALL editing tools reside in a compact top overlay toolbar (zero side panels)
// - Full controller preview canvas stays completely unobstructed
// - Essential tools: Add Control (Visual Library), Select, Move, Resize,
//   Button Mapping, Delete, Undo, Redo, Save, Reset, plus expandable Advanced menu
// - Default layouts are never overwritten (editing a Default saves as Custom Copy)

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../core/models/control_type.dart';
import '../../core/models/layout_model.dart';
import '../../core/models/telemetry_model.dart';
import '../../core/providers.dart';
import '../../theme/app_theme.dart';
import '../controls/control_renderer.dart';
import 'control_library_panel.dart';
import 'editor_state.dart';
import 'property_inspector.dart';

enum EditorToolMode { select, move, resize }

// ── Provider ───────────────────────────────────────────────────────────────────
final editorStateProvider = StateNotifierProvider.autoDispose
    .family<EditorNotifier, EditorState, String?>(
  (ref, explicitLayoutId) {
    final layoutId = explicitLayoutId ?? ref.read(activeLayoutIdProvider);
    final layouts = ref.read(layoutStoreProvider);
    final layout = layouts[layoutId] ??
        LayoutModel.factoryById(layoutId) ??
        LayoutModel.defaultLayout();
    return EditorNotifier(EditorState(
      layoutId: layout.id,
      controls: List.from(layout.controls),
    ));
  },
);

class EditorNotifier extends StateNotifier<EditorState> {
  final _uuid = const Uuid();
  EditorNotifier(super.state);

  void selectControl(String? id) => state = state.selectControl(id);
  void undo() => state = state.undo();
  void redo() => state = state.redo();

  void addControl(ControlType type) {
    final id = _uuid.v4();
    // Stagger position slightly if multiple new controls are added sequentially
    final stagger = (state.controls.length % 5) * 0.025;
    final def = _defaultControl(type, id, stagger: stagger);
    state = state.addControl(def).selectControl(id);
  }

  void updateControl(ControlDefinition updated) =>
      state = state.updateControl(updated);

  void deleteControl(String id) => state = state.deleteControl(id);

  void duplicateControl(String id) =>
      state = state.duplicateControl(id, _uuid.v4());

  void moveControl(String id, double dx, double dy, double cw, double ch) =>
      state = state.moveControl(id, dx, dy, cw, ch);

  void bringForward(String id) => state = state.bringForward(id);
  void sendBackward(String id) => state = state.sendBackward(id);
  void toggleLock(String id) => state = state.toggleLock(id);
  void toggleGrid() => state = state.copyWith(gridEnabled: !state.gridEnabled);
  void toggleSnap() => state = state.copyWith(snapToGrid: !state.snapToGrid);

  void resizeControl(String id, double dNw, double dNh) =>
      state = state.resizeControl(id, dNw, dNh);

  void resetControl(String id) {
    final def = state.controls.where((c) => c.id == id).firstOrNull;
    if (def != null) {
      state = state.resetControl(id, _defaultControl(def.type, id));
    }
  }

  void resetLayout([List<ControlDefinition>? templateControls]) {
    if (templateControls != null) {
      state = state.resetLayout(templateControls);
      return;
    }
    final factoryLayout =
        LayoutModel.factoryById(state.layoutId) ?? LayoutModel.defaultLayout();
    state = state.resetLayout(factoryLayout.controls);
  }

  void markSaved({String? savedLayoutId}) => state = state.copyWith(
        layoutId: savedLayoutId ?? state.layoutId,
        isDirty: false,
      );

  ControlDefinition _defaultControl(ControlType type, String id,
      {double stagger = 0.0}) {
    double nw = 0.14, nh = 0.20;
    ControlShape shape = ControlShape.roundedRectangle;
    String? label = type.displayName;
    Color fg = const Color(0xFF4F8BFF);

    switch (type) {
      case ControlType.centralDashboard:
        nw = 0.36;
        nh = 0.56;
        label = null;
      case ControlType.steeringWheel:
        nw = 0.28;
        nh = 0.54;
      case ControlType.virtualJoystick:
      case ControlType.joystickLeft:
      case ControlType.joystickRight:
        nw = 0.20;
        nh = 0.36;
        shape = ControlShape.circle;
        label = type == ControlType.joystickLeft ? 'LS' : 'RS';
      case ControlType.dpadGroup:
      case ControlType.dpadSteering:
        nw = 0.18;
        nh = 0.32;
        shape = ControlShape.circle;
        label = null;
      case ControlType.steeringButtons:
        nw = 0.22;
        nh = 0.20;
        label = 'L / R';
      case ControlType.btnTriangle:
        nw = 0.09;
        nh = 0.15;
        shape = ControlShape.circle;
        label = null;
        fg = const Color(0xFF10B981);
      case ControlType.btnCircle:
        nw = 0.09;
        nh = 0.15;
        shape = ControlShape.circle;
        label = null;
        fg = const Color(0xFFEF4444);
      case ControlType.btnCross:
        nw = 0.09;
        nh = 0.15;
        shape = ControlShape.circle;
        label = null;
        fg = const Color(0xFF4F8BFF);
      case ControlType.btnSquare:
        nw = 0.09;
        nh = 0.15;
        shape = ControlShape.circle;
        label = null;
        fg = const Color(0xFFEC4899);
      case ControlType.btnL1:
      case ControlType.btnR1:
        nw = 0.13;
        nh = 0.11;
        label = type == ControlType.btnL1 ? 'L1' : 'R1';
      case ControlType.btnLb:
      case ControlType.btnRb:
        nw = 0.13;
        nh = 0.11;
        shape = ControlShape.roundedRectangle;
        label = type == ControlType.btnLb ? 'LB' : 'RB';
      case ControlType.btnL2:
      case ControlType.btnR2:
        nw = 0.14;
        nh = 0.13;
        shape = ControlShape.pill;
        label = type == ControlType.btnL2 ? 'L2 / LT' : 'R2 / RT';
      case ControlType.btnTouchpad:
        nw = 0.24;
        nh = 0.16;
        label = 'TOUCHPAD';
      case ControlType.btnOptions:
      case ControlType.btnShare:
        nw = 0.10;
        nh = 0.12;
        shape = ControlShape.circle;
        label = type == ControlType.btnOptions ? 'MENU' : 'SHARE';
      case ControlType.btnA:
      case ControlType.btnB:
      case ControlType.btnX:
      case ControlType.btnY:
        nw = 0.09;
        nh = 0.16;
        shape = ControlShape.circle;
        label = type.name.replaceFirst('btn', '').toUpperCase();
      case ControlType.btnBack:
      case ControlType.btnStart:
        nw = 0.10;
        nh = 0.11;
        shape = ControlShape.roundedRectangle;
        label = type == ControlType.btnBack ? 'VIEW' : 'MENU';
      case ControlType.abxyGroup:
      case ControlType.psFaceGroup:
        nw = 0.20;
        nh = 0.34;
        shape = ControlShape.circle;
      case ControlType.throttlePedalV:
      case ControlType.brakePedalV:
      case ControlType.clutchPedal:
        nw = 0.12;
        nh = 0.56;
        fg = type == ControlType.throttlePedalV
            ? const Color(0xFF10B981)
            : (type == ControlType.clutchPedal
                ? const Color(0xFF22D3EE)
                : const Color(0xFFEF4444));
      case ControlType.throttleSliderH:
      case ControlType.brakeSliderH:
        nw = 0.32;
        nh = 0.14;
      case ControlType.shiftLight:
        nw = 0.50;
        nh = 0.08;
      case ControlType.rpmGauge:
      case ControlType.speedGauge:
        nw = 0.18;
        nh = 0.30;
      case ControlType.lapTimer:
        nw = 0.26;
        nh = 0.14;
      case ControlType.customButton:
        nw = 0.12;
        nh = 0.16;
        label = 'CUSTOM';
      case ControlType.customAxis:
        nw = 0.14;
        nh = 0.22;
        label = 'AXIS';
      case ControlType.btnL3:
      case ControlType.btnR3:
        nw = 0.10;
        nh = 0.14;
        shape = ControlShape.circle;
        label = type == ControlType.btnL3 ? 'L3' : 'R3';
      case ControlType.gearUp:
      case ControlType.gearDown:
        nw = 0.11;
        nh = 0.14;
        label = type == ControlType.gearUp ? 'GEAR +' : 'GEAR -';
      default:
        break;
    }

    final nx = (0.38 + stagger).clamp(0.02, 1.0 - nw);
    final ny = (0.34 + stagger).clamp(0.02, 1.0 - nh);

    return ControlDefinition(
      id: id,
      type: type,
      nx: nx,
      ny: ny,
      nw: nw,
      nh: nh,
      appearance: ControlAppearance(
        label: label,
        shape: shape,
        foregroundColor: fg,
        backgroundColor: const Color(0xFF181D2B),
        borderColor: const Color(0xFF2E3850),
      ),
      behaviour: ControlBehaviour(gamepadAction: _defaultAction(type)),
    );
  }

  String? _defaultAction(ControlType type) {
    final map = {
      ControlType.gearUp: 'btn_gear_up',
      ControlType.gearDown: 'btn_gear_down',
      ControlType.drs: 'btn_drs',
      ControlType.ers: 'btn_ers',
      ControlType.mfd: 'btn_mfd',
      ControlType.radio: 'btn_radio',
      ControlType.pitLimiter: 'btn_pit_limiter',
      ControlType.camera: 'btn_camera',
      ControlType.pauseMenu: 'btn_pause',
      ControlType.flashback: 'btn_flashback',
      ControlType.lookLeft: 'btn_look_left',
      ControlType.lookRight: 'btn_look_right',
      ControlType.steeringWheel: 'axis_steer',
      ControlType.virtualJoystick: 'axis_left_stick',
      ControlType.joystickLeft: 'axis_left_stick',
      ControlType.joystickRight: 'axis_right_stick',
      ControlType.throttlePedalV: 'axis_throttle',
      ControlType.brakePedalV: 'axis_brake',
      ControlType.throttleSliderH: 'axis_throttle',
      ControlType.brakeSliderH: 'axis_brake',
      ControlType.clutchPedal: 'axis_clutch',
      ControlType.btnTriangle: 'btn_y',
      ControlType.btnCircle: 'btn_b',
      ControlType.btnCross: 'btn_a',
      ControlType.btnSquare: 'btn_x',
      ControlType.btnL1: 'btn_lb',
      ControlType.btnL2: 'axis_brake',
      ControlType.btnR1: 'btn_rb',
      ControlType.btnR2: 'axis_throttle',
      ControlType.btnL3: 'btn_l3',
      ControlType.btnR3: 'btn_r3',
      ControlType.btnTouchpad: 'btn_touchpad',
      ControlType.btnOptions: 'btn_start',
      ControlType.btnShare: 'btn_back',
      ControlType.btnA: 'btn_a',
      ControlType.btnB: 'btn_b',
      ControlType.btnX: 'btn_x',
      ControlType.btnY: 'btn_y',
      ControlType.btnLb: 'btn_lb',
      ControlType.btnRb: 'btn_rb',
      ControlType.btnBack: 'btn_back',
      ControlType.btnStart: 'btn_start',
      ControlType.abxyGroup: 'abxy',
      ControlType.psFaceGroup: 'psface',
      ControlType.customButton: 'btn_a',
    };
    return map[type];
  }
}

// ── Screen ────────────────────────────────────────────────────────────────────
class EditorScreen extends ConsumerStatefulWidget {
  final String? layoutId;
  const EditorScreen({super.key, this.layoutId});

  @override
  ConsumerState<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends ConsumerState<EditorScreen>
    with WidgetsBindingObserver {
  EditorToolMode _toolMode = EditorToolMode.move;
  String? _activeLayoutId;
  Size _canvasSize = Size.zero;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _enforceLandscape();
    _activeLayoutId = widget.layoutId ?? ref.read(activeLayoutIdProvider);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _enforceLandscape();
  }

  void _enforceLandscape() {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  void _restoreOrientationNow() {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _restoreOrientationNow();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _enforceLandscape();
    }
  }

  LayoutModel? _save() {
    final providerKey = widget.layoutId;
    final es = ref.read(editorStateProvider(providerKey));
    final notifier = ref.read(editorStateProvider(providerKey).notifier);
    final layouts = ref.read(layoutStoreProvider);
    final existing =
        layouts[es.layoutId] ?? LayoutModel.factoryById(es.layoutId);
    if (existing == null) return null;

    final updated = existing.copyWith(
      controls: es.controls,
      updatedAt: DateTime.now(),
    );

    // Default layouts are protected inside saveLayout -> creates a custom copy.
    final saved = ref.read(layoutStoreProvider.notifier).saveLayout(updated);
    notifier.markSaved(savedLayoutId: saved.id);
    _activeLayoutId = saved.id;
    ref.read(activeLayoutIdProvider.notifier).state = saved.id;
    final settings = ref.read(settingsProvider);
    ref
        .read(settingsProvider.notifier)
        .update(settings.copyWith(defaultLayoutId: saved.id));

    if (mounted) {
      final copiedDefault = saved.id != existing.id;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            copiedDefault
                ? 'Saved "${saved.name}" under My Custom Controllers'
                : 'Layout saved',
          ),
          backgroundColor: AppTheme.success,
          duration: const Duration(seconds: 2),
        ),
      );
    }
    return saved;
  }

  Future<void> _exitToHome() async {
    final es = ref.read(editorStateProvider(widget.layoutId));
    if (es.isDirty) {
      final choice = await showDialog<String>(
        context: context,
        builder: (dCtx) => AlertDialog(
          backgroundColor: AppTheme.surfaceCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppTheme.border),
          ),
          title: const Text('Unsaved Changes',
              style: TextStyle(color: AppTheme.textPrimary, fontSize: 16)),
          content: const Text(
            'Save your controller changes before returning home?',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dCtx, 'discard'),
              child: const Text('Discard'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dCtx, 'cancel'),
              child: const Text('Keep Editing'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dCtx, 'save'),
              child: const Text('Save & Exit'),
            ),
          ],
        ),
      );
      if (choice == 'cancel' || choice == null) return;
      if (choice == 'save') _save();
    }
    _restoreOrientationNow();
    if (mounted) {
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    // Watch EditorState BEFORE any orientation guard so transient portrait
    // frames NEVER cause autoDispose to wipe unsaved/newly added controls!
    final providerKey = widget.layoutId;
    final es = ref.watch(editorStateProvider(providerKey));
    final notifier = ref.read(editorStateProvider(providerKey).notifier);

    final media = MediaQuery.of(context);
    final isLandscapeReady = media.orientation == Orientation.landscape &&
        media.size.width >= media.size.height;
    if (!isLandscapeReady) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _enforceLandscape();
      });
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) _exitToHome();
        },
        child: Scaffold(
          backgroundColor: AppTheme.background,
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(color: AppTheme.accent),
                const SizedBox(height: 16),
                const Text(
                  'Switching to Landscape Editor...',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: _exitToHome,
                  icon: const Icon(Icons.arrow_back_rounded, size: 18),
                  label: const Text('Back to Home'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final telemetry = TelemetryState.empty();
    final layouts = ref.watch(layoutStoreProvider);
    final currentLayout = layouts[_activeLayoutId ?? es.layoutId] ??
        layouts[es.layoutId] ??
        LayoutModel.factoryById(es.layoutId);
    final accent = Theme.of(context).colorScheme.primary;
    final selected = es.selectedControl;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _exitToHome();
        }
      },
      child: Scaffold(
        backgroundColor: AppTheme.background,
        body: SafeArea(
          top: true,
          bottom: false,
          left: true,
          right: true,
          child: Stack(
            children: [
              // ── Full-Width Unobstructed Controller Preview Canvas ──────────
              Positioned(
                top: 58,
                left: 0,
                right: 0,
                bottom: 0,
                child: GestureDetector(
                  onTapDown: (d) {
                    final hit =
                        _hitTest(es.controls, d.localPosition, _canvasSize);
                    if (hit == null) notifier.selectControl(null);
                  },
                  child: LayoutBuilder(
                    builder: (ctx, constraints) {
                      _canvasSize =
                          Size(constraints.maxWidth, constraints.maxHeight);
                      return Stack(
                        children: [
                          if (es.gridEnabled)
                            CustomPaint(
                              size: _canvasSize,
                              painter: _GridPainter(gridSize: es.gridSize),
                            ),
                          if (es.controls.isEmpty)
                            Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.touch_app_outlined,
                                      size: 40,
                                      color: accent.withValues(alpha: 0.7)),
                                  const SizedBox(height: 10),
                                  const Text(
                                    'Empty Controller Canvas',
                                    style: TextStyle(
                                      color: AppTheme.textPrimary,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                    'Tap "Add Control" in the top toolbar to add sticks, D-Pad, buttons, or pedals.',
                                    style: TextStyle(
                                      color: AppTheme.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          LayoutCanvas(
                            controls: es.controls,
                            editMode: true,
                            selectedId: es.selectedId,
                            telemetry: telemetry,
                            onTap: (id) => notifier.selectControl(id),
                            onDragUpdate: (id, delta) {
                              if (es.controls
                                  .firstWhere((c) => c.id == id)
                                  .locked) {
                                return;
                              }
                              if (es.selectedId != id) {
                                notifier.selectControl(id);
                              }
                              if (_toolMode == EditorToolMode.resize) {
                                if (_canvasSize.width > 0 &&
                                    _canvasSize.height > 0) {
                                  notifier.resizeControl(
                                    id,
                                    delta.dx / _canvasSize.width,
                                    delta.dy / _canvasSize.height,
                                  );
                                }
                              } else if (_toolMode == EditorToolMode.move) {
                                notifier.moveControl(
                                  id,
                                  delta.dx,
                                  delta.dy,
                                  _canvasSize.width,
                                  _canvasSize.height,
                                );
                              }
                            },
                            onResizeUpdate: (id, dNw, dNh) {
                              if (!es.controls
                                  .firstWhere((c) => c.id == id)
                                  .locked) {
                                notifier.resizeControl(id, dNw, dNh);
                              }
                            },
                          ),

                          // Quick compact resize stepper when Resize mode or selection active
                          if (selected != null &&
                              _toolMode == EditorToolMode.resize)
                            Positioned(
                              bottom: 10,
                              left: 0,
                              right: 0,
                              child: Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: AppTheme.surface
                                        .withValues(alpha: 0.94),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: accent),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        selected.type.displayName,
                                        style: TextStyle(
                                          color: accent,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      IconButton(
                                        icon: const Icon(
                                            Icons.remove_circle_outline,
                                            size: 20),
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(
                                            minWidth: 28, minHeight: 28),
                                        tooltip: 'Smaller',
                                        onPressed: () => notifier.resizeControl(
                                            selected.id, -0.02, -0.02),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 6),
                                        child: Text(
                                          '${(selected.nw * 100).round()}%',
                                          style: const TextStyle(
                                            color: AppTheme.textPrimary,
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        icon: const Icon(
                                            Icons.add_circle_outline,
                                            size: 20),
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(
                                            minWidth: 28, minHeight: 28),
                                        tooltip: 'Larger',
                                        onPressed: () => notifier.resizeControl(
                                            selected.id, 0.02, 0.02),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ),

              // ── Top Overlay Editing Toolbar (Zero Side Panels) ─────────────
              Positioned(
                top: 4,
                left: 8,
                right: 8,
                child: _TopOverlayToolbar(
                  layout: currentLayout,
                  es: es,
                  selected: selected,
                  toolMode: _toolMode,
                  accent: accent,
                  onBack: _exitToHome,
                  onAddControl: () => ControlLibraryPanel.show(
                    context,
                    onSelect: (type) {
                      notifier.addControl(type);
                      setState(() => _toolMode = EditorToolMode.move);
                    },
                  ),
                  onSelectTool: (mode) {
                    setState(() => _toolMode = mode);
                  },
                  onMapping: selected == null
                      ? null
                      : () => PropertyInspector.showMappingModal(
                            context,
                            def: selected,
                            onChanged: notifier.updateControl,
                          ),
                  onDelete: selected == null
                      ? null
                      : () => notifier.deleteControl(selected.id),
                  onUndo: es.canUndo ? notifier.undo : null,
                  onRedo: es.canRedo ? notifier.redo : null,
                  onReset: () =>
                      _confirmReset(context, notifier, currentLayout),
                  onSave: _save,
                  onSaveAndPlay: () {
                    final saved = _save();
                    final playId = saved?.id ?? es.layoutId;
                    _enforceLandscape();
                    context
                        .go('/drive?layoutId=${Uri.encodeComponent(playId)}');
                  },
                  onAdvancedMenuAction: (action) {
                    switch (action) {
                      case 'grid':
                        notifier.toggleGrid();
                      case 'snap':
                        notifier.toggleSnap();
                      case 'inspect':
                        if (selected != null) {
                          PropertyInspector.showAdvancedModal(
                            context,
                            def: selected,
                            onChanged: notifier.updateControl,
                            onDelete: () => notifier.deleteControl(selected.id),
                            onDuplicate: () =>
                                notifier.duplicateControl(selected.id),
                            onBringForward: () =>
                                notifier.bringForward(selected.id),
                            onSendBackward: () =>
                                notifier.sendBackward(selected.id),
                            onToggleLock: () =>
                                notifier.toggleLock(selected.id),
                            onReset: () => notifier.resetControl(selected.id),
                          );
                        }
                      case 'duplicate':
                        if (selected != null) {
                          notifier.duplicateControl(selected.id);
                        }
                      case 'lock':
                        if (selected != null) notifier.toggleLock(selected.id);
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String? _hitTest(List<ControlDefinition> controls, Offset pos, Size size) {
    final hits = controls.where((c) {
      final x = c.nx * size.width;
      final y = c.ny * size.height;
      final w = c.nw * size.width;
      final h = c.nh * size.height;
      return pos.dx >= x && pos.dx <= x + w && pos.dy >= y && pos.dy <= y + h;
    }).toList();
    if (hits.isEmpty) return null;
    hits.sort((a, b) => b.zOrder.compareTo(a.zOrder));
    return hits.first.id;
  }

  void _confirmReset(
      BuildContext ctx, EditorNotifier notifier, LayoutModel? currentLayout) {
    showDialog(
      context: ctx,
      builder: (dCtx) => AlertDialog(
        backgroundColor: AppTheme.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppTheme.border),
        ),
        title: const Text('Reset Layout?'),
        content: Text(
          currentLayout?.templateId != null
              ? 'Restore original template controls for "${currentLayout!.name}"?'
              : (currentLayout != null && !currentLayout.isBuiltInDefault
                  ? 'Clear or reset "${currentLayout.name}" controls?'
                  : 'This will restore the default controls for this layout.'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dCtx),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              Navigator.pop(dCtx);
              if (currentLayout != null &&
                  !currentLayout.isBuiltInDefault &&
                  currentLayout.templateId != null) {
                final tmpl = LayoutModel.factoryById(currentLayout.templateId!);
                notifier.resetLayout(tmpl?.controls);
              } else if (currentLayout != null &&
                  !currentLayout.isBuiltInDefault &&
                  currentLayout.templateId == null) {
                notifier.resetLayout(const []);
              } else {
                notifier.resetLayout();
              }
            },
            style: FilledButton.styleFrom(backgroundColor: AppTheme.error),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }
}

// ── Top Overlay Toolbar ───────────────────────────────────────────────────────
class _TopOverlayToolbar extends StatelessWidget {
  final LayoutModel? layout;
  final EditorState es;
  final ControlDefinition? selected;
  final EditorToolMode toolMode;
  final Color accent;
  final VoidCallback onBack;
  final VoidCallback onAddControl;
  final void Function(EditorToolMode) onSelectTool;
  final VoidCallback? onMapping;
  final VoidCallback? onDelete;
  final VoidCallback? onUndo;
  final VoidCallback? onRedo;
  final VoidCallback onReset;
  final VoidCallback onSave;
  final VoidCallback onSaveAndPlay;
  final void Function(String action) onAdvancedMenuAction;

  const _TopOverlayToolbar({
    required this.layout,
    required this.es,
    required this.selected,
    required this.toolMode,
    required this.accent,
    required this.onBack,
    required this.onAddControl,
    required this.onSelectTool,
    required this.onMapping,
    required this.onDelete,
    required this.onUndo,
    required this.onRedo,
    required this.onReset,
    required this.onSave,
    required this.onSaveAndPlay,
    required this.onAdvancedMenuAction,
  });

  @override
  Widget build(BuildContext context) {
    final hasSelection = selected != null;

    return Container(
      height: 50,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: AppTheme.surface.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          // Back
          Tooltip(
            message: 'Back to Home',
            child: IconButton(
              icon: const Icon(Icons.arrow_back_rounded, size: 19),
              onPressed: onBack,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 36),
            ),
          ),
          // Layout title chip
          if (layout != null) ...[
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 90),
              child: Text(
                layout!.name,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (es.isDirty) ...[
              const SizedBox(width: 4),
              Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  color: AppTheme.warning,
                  shape: BoxShape.circle,
                ),
              ),
            ],
            const VerticalDivider(
              width: 10,
              indent: 10,
              endIndent: 10,
              color: AppTheme.border,
            ),
          ],

          // Scrollable Editing Tools Row
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  // Add Control (Primary CTA)
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: FilledButton.icon(
                      onPressed: onAddControl,
                      style: FilledButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 6),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(9)),
                      ),
                      icon: const Icon(Icons.add_rounded, size: 16),
                      label: const Text('Add Control',
                          style: TextStyle(
                              fontSize: 11, fontWeight: FontWeight.w700)),
                    ),
                  ),

                  _ToolbarToolBtn(
                    icon: Icons.near_me_outlined,
                    label: 'Select',
                    tooltip: 'Select controls without moving',
                    active: toolMode == EditorToolMode.select,
                    accent: accent,
                    onTap: () => onSelectTool(EditorToolMode.select),
                  ),
                  _ToolbarToolBtn(
                    icon: Icons.open_with_rounded,
                    label: 'Move',
                    tooltip: 'Drag controls to reposition',
                    active: toolMode == EditorToolMode.move,
                    accent: accent,
                    onTap: () => onSelectTool(EditorToolMode.move),
                  ),
                  _ToolbarToolBtn(
                    icon: Icons.aspect_ratio_rounded,
                    label: 'Resize',
                    tooltip: 'Resize selected control',
                    active: toolMode == EditorToolMode.resize,
                    accent: accent,
                    onTap: () => onSelectTool(EditorToolMode.resize),
                  ),
                  _ToolbarToolBtn(
                    icon: Icons.route_rounded,
                    label: 'Mapping',
                    tooltip: hasSelection
                        ? 'Change button mapping & label'
                        : 'Select a button first to map',
                    enabled: hasSelection,
                    accent: accent,
                    onTap: onMapping,
                  ),
                  _ToolbarToolBtn(
                    icon: Icons.delete_outline_rounded,
                    label: 'Delete',
                    tooltip: hasSelection
                        ? 'Delete selected control'
                        : 'Select a button to delete',
                    enabled: hasSelection,
                    accent: AppTheme.error,
                    onTap: onDelete,
                  ),
                  const VerticalDivider(
                    width: 10,
                    indent: 10,
                    endIndent: 10,
                    color: AppTheme.border,
                  ),
                  _ToolbarToolBtn(
                    icon: Icons.undo_rounded,
                    label: 'Undo',
                    tooltip: 'Undo last edit',
                    enabled: onUndo != null,
                    accent: accent,
                    onTap: onUndo,
                  ),
                  _ToolbarToolBtn(
                    icon: Icons.redo_rounded,
                    label: 'Redo',
                    tooltip: 'Redo edit',
                    enabled: onRedo != null,
                    accent: accent,
                    onTap: onRedo,
                  ),
                  _ToolbarToolBtn(
                    icon: Icons.restart_alt_rounded,
                    label: 'Reset',
                    tooltip: 'Reset layout controls',
                    accent: accent,
                    onTap: onReset,
                  ),

                  // Expandable Advanced Menu
                  PopupMenuButton<String>(
                    tooltip: 'Advanced Settings',
                    color: AppTheme.surfaceCard,
                    constraints:
                        const BoxConstraints(minWidth: 210, maxWidth: 280),
                    onSelected: onAdvancedMenuAction,
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'grid',
                        child: Row(
                          children: [
                            Icon(
                              es.gridEnabled
                                  ? Icons.check_box
                                  : Icons.check_box_outline_blank,
                              size: 18,
                              color: accent,
                            ),
                            const SizedBox(width: 8),
                            const Flexible(
                              child: Text('Show Grid',
                                  overflow: TextOverflow.ellipsis),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'snap',
                        child: Row(
                          children: [
                            Icon(
                              es.snapToGrid
                                  ? Icons.check_box
                                  : Icons.check_box_outline_blank,
                              size: 18,
                              color: accent,
                            ),
                            const SizedBox(width: 8),
                            const Flexible(
                              child: Text('Snap to Grid',
                                  overflow: TextOverflow.ellipsis),
                            ),
                          ],
                        ),
                      ),
                      const PopupMenuDivider(),
                      PopupMenuItem(
                        value: 'inspect',
                        enabled: hasSelection,
                        child: const Row(
                          children: [
                            Icon(Icons.tune_rounded, size: 18),
                            SizedBox(width: 8),
                            Flexible(
                              child: Text('Style & Sensitivity…',
                                  overflow: TextOverflow.ellipsis),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'duplicate',
                        enabled: hasSelection,
                        child: const Row(
                          children: [
                            Icon(Icons.copy_outlined, size: 18),
                            SizedBox(width: 8),
                            Flexible(
                              child: Text('Duplicate Selected',
                                  overflow: TextOverflow.ellipsis),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'lock',
                        enabled: hasSelection,
                        child: Row(
                          children: [
                            Icon(
                              selected?.locked == true
                                  ? Icons.lock_open_rounded
                                  : Icons.lock_outline_rounded,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                selected?.locked == true
                                    ? 'Unlock Control'
                                    : 'Lock Position',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 5, vertical: 4),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.tune_rounded,
                              size: 16, color: AppTheme.textSecondary),
                          Text('Advanced',
                              style: TextStyle(
                                  fontSize: 9.5,
                                  color: AppTheme.textSecondary,
                                  fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const VerticalDivider(
            width: 8,
            indent: 10,
            endIndent: 10,
            color: AppTheme.border,
          ),

          // Save & Save+Play
          OutlinedButton.icon(
            onPressed: onSave,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9)),
            ),
            icon: const Icon(Icons.save_outlined, size: 14),
            label: const Text('Save', style: TextStyle(fontSize: 11)),
          ),
          const SizedBox(width: 4),
          FilledButton.icon(
            onPressed: onSaveAndPlay,
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.success,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9)),
            ),
            icon: const Icon(Icons.play_arrow_rounded, size: 16),
            label: const Text('Play', style: TextStyle(fontSize: 11)),
          ),
        ],
      ),
    );
  }
}

class _ToolbarToolBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final String tooltip;
  final bool active;
  final bool enabled;
  final Color accent;
  final VoidCallback? onTap;

  const _ToolbarToolBtn({
    required this.icon,
    required this.label,
    required this.tooltip,
    this.active = false,
    this.enabled = true,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = !enabled
        ? AppTheme.textMuted.withValues(alpha: 0.45)
        : (active ? accent : AppTheme.textSecondary);

    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
          decoration: active
              ? BoxDecoration(
                  color: accent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: accent.withValues(alpha: 0.5)),
                )
              : null,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: fg),
              Text(
                label,
                style: TextStyle(
                  fontSize: 9.5,
                  color: fg,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  final double gridSize;
  _GridPainter({required this.gridSize});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppTheme.border.withValues(alpha: 0.3)
      ..strokeWidth = 0.5;
    for (double x = 0; x < size.width; x += gridSize) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += gridSize) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) => old.gridSize != gridSize;
}
