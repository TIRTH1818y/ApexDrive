// lib/features/controls/control_renderer.dart
// Maps ControlDefinition → the correct widget. Used by both editor and gameplay.

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../core/models/control_type.dart';
import '../../core/models/layout_model.dart';
import '../../core/models/telemetry_model.dart';
import 'widgets/steering_wheel_widget.dart';
import 'widgets/joystick_widget.dart';
import 'widgets/dpad_widget.dart';
import 'widgets/pedal_widget.dart';
import 'widgets/action_button_widget.dart';
import 'widgets/button_cluster_widget.dart';
import 'widgets/dashboard_widget.dart';
import 'widgets/central_dashboard_widget.dart';

class ControlRenderer extends StatelessWidget {
  final ControlDefinition def;
  final bool editMode;
  final bool isSelected;
  final TelemetryState telemetry;
  final bool speedInMph;
  final double? externalSteer;
  final ValueListenable<double?>? externalSteerListenable;
  final double? maxAngleDegrees;
  final void Function(double)? onAnalogue;
  final void Function(double x, double y)? onVector;
  final void Function(bool)? onButton;
  final void Function(String direction, bool pressed)? onDpad;
  final void Function(String action, bool pressed)? onButtonAction;
  final void Function(bool isInteracting)? onInteractionChanged;

  const ControlRenderer({
    super.key,
    required this.def,
    this.editMode = false,
    this.isSelected = false,
    required this.telemetry,
    this.speedInMph = false,
    this.externalSteer,
    this.externalSteerListenable,
    this.maxAngleDegrees,
    this.onAnalogue,
    this.onVector,
    this.onButton,
    this.onDpad,
    this.onButtonAction,
    this.onInteractionChanged,
  });

  @override
  Widget build(BuildContext context) {
    if (def.type == ControlType.centralDashboard) {
      return CentralDashboardWidget(
        def: def,
        telemetry: telemetry,
        isSelected: isSelected,
        speedInMph: speedInMph,
      );
    }

    if (def.type.isDashboard) {
      return DashboardWidget(
        def: def,
        telemetry: telemetry,
        isSelected: isSelected,
        speedInMph: speedInMph,
      );
    }

    switch (def.type) {
      case ControlType.steeringWheel:
        return SteeringWheelWidget(
          def: def,
          editMode: editMode,
          isSelected: isSelected,
          maxAngleDegrees: maxAngleDegrees,
          externalSteer: externalSteer,
          externalSteerListenable: externalSteerListenable,
          gear: telemetry.gear,
          speed: telemetry.speedKmh,
          rpmFraction: telemetry.rpmPercent,
          drsAvailable: telemetry.drsAvailable,
          drsEngaged: telemetry.drsEngaged,
          speedInMph: speedInMph,
          onSteer: onAnalogue,
          onInteractionChanged: onInteractionChanged,
        );

      case ControlType.virtualJoystick:
      case ControlType.joystickLeft:
      case ControlType.joystickRight:
        return JoystickWidget(
          def: def,
          editMode: editMode,
          isSelected: isSelected,
          onVectorChanged: onVector,
          onSteer: onAnalogue,
          onClick: onButton,
          onInteractionChanged: onInteractionChanged,
        );

      case ControlType.dpadGroup:
      case ControlType.dpadSteering:
        return DpadWidget(
          def: def,
          editMode: editMode,
          isSelected: isSelected,
          onDirection: onDpad,
        );

      case ControlType.abxyGroup:
      case ControlType.psFaceGroup:
        return ButtonClusterWidget(
          def: def,
          editMode: editMode,
          isSelected: isSelected,
          onButtonAction: onButtonAction,
        );

      case ControlType.throttlePedalV:
      case ControlType.brakePedalV:
      case ControlType.throttleSliderH:
      case ControlType.brakeSliderH:
      case ControlType.clutchPedal:
      case ControlType.combinedPedal:
        return PedalWidget(
          def: def,
          editMode: editMode,
          isSelected: isSelected,
          onValue: onAnalogue,
        );

      default:
        return ActionButtonWidget(
          def: def,
          editMode: editMode,
          isSelected: isSelected,
          onButton: onButton,
        );
    }
  }
}

// ── Layout canvas ─────────────────────────────────────────────────────────────
// Renders all controls in a layout at their normalised positions.
class LayoutCanvas extends StatelessWidget {
  final List<ControlDefinition> controls;
  final bool editMode;
  final String? selectedId;
  final TelemetryState telemetry;
  final bool speedInMph;
  final double? Function(ControlDefinition def)? externalSteerProvider;
  final ValueListenable<double?>? Function(ControlDefinition def)?
      externalSteerNotifierProvider;
  final double? externalSteer;
  final double? maxAngleDegrees;
  final void Function(String id, double val)? onAnalogue;
  final void Function(String id, double x, double y)? onVector;
  final void Function(String id, bool pressed)? onButton;
  final void Function(String id, String direction, bool pressed)? onDpad;
  final void Function(String id, String action, bool pressed)? onButtonAction;
  final void Function(String id, bool isInteracting)? onInteractionChanged;
  // Editor callbacks
  final void Function(String id, Offset offset)? onDragUpdate;
  final void Function(String id, double dNw, double dNh)? onResizeUpdate;
  final void Function(String id)? onTap;

  const LayoutCanvas({
    super.key,
    required this.controls,
    this.editMode = false,
    this.selectedId,
    required this.telemetry,
    this.speedInMph = false,
    this.externalSteerProvider,
    this.externalSteerNotifierProvider,
    this.externalSteer,
    this.maxAngleDegrees,
    this.onAnalogue,
    this.onVector,
    this.onButton,
    this.onDpad,
    this.onButtonAction,
    this.onInteractionChanged,
    this.onDragUpdate,
    this.onResizeUpdate,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // Sort by zOrder before rendering
    final sorted = List<ControlDefinition>.from(controls)
      ..sort((a, b) => a.zOrder.compareTo(b.zOrder));

    return LayoutBuilder(
      builder: (ctx, constraints) {
        final W = constraints.maxWidth;
        final H = constraints.maxHeight;

        return Stack(
          clipBehavior: Clip.none,
          children: sorted.map((def) {
            final x = def.nx * W;
            final y = def.ny * H;
            final w = def.nw * W;
            final h = def.nh * H;
            final selected = def.id == selectedId;
            final steerVal = externalSteerProvider != null
                ? externalSteerProvider!(def)
                : externalSteer;

            Widget child = SizedBox(
              width: w,
              height: h,
              child: ControlRenderer(
                def: def,
                editMode: editMode,
                isSelected: selected,
                telemetry: telemetry,
                speedInMph: speedInMph,
                externalSteer: steerVal,
                externalSteerListenable:
                    externalSteerNotifierProvider?.call(def),
                maxAngleDegrees: maxAngleDegrees,
                onAnalogue: (v) => onAnalogue?.call(def.id, v),
                onVector: (vx, vy) => onVector?.call(def.id, vx, vy),
                onButton: (p) => onButton?.call(def.id, p),
                onDpad: (dir, p) => onDpad?.call(def.id, dir, p),
                onButtonAction: (action, p) =>
                    onButtonAction?.call(def.id, action, p),
                onInteractionChanged: (interacting) =>
                    onInteractionChanged?.call(def.id, interacting),
              ),
            );

            if (editMode) {
              child = GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onTap?.call(def.id),
                onPanUpdate: def.locked
                    ? null
                    : (d) => onDragUpdate?.call(def.id, d.delta),
                child: child,
              );
            }

            if (editMode && selected) {
              child = Stack(
                clipBehavior: Clip.none,
                children: [
                  child,
                  // Selection border highlight
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Container(
                        decoration: BoxDecoration(
                          border: Border.all(
                              color: const Color(0xFF00E5FF), width: 1.5),
                          borderRadius: BorderRadius.circular(
                              def.appearance.cornerRadius + 2),
                        ),
                      ),
                    ),
                  ),
                  // Resize handles (top-left, top-right, bottom-left, bottom-right)
                  if (!def.locked) ...[
                    _buildHandle(
                      alignment: Alignment.topLeft,
                      offset: const Offset(-5, -5),
                    ),
                    _buildHandle(
                      alignment: Alignment.topRight,
                      offset: const Offset(5, -5),
                    ),
                    _buildHandle(
                      alignment: Alignment.bottomLeft,
                      offset: const Offset(-5, 5),
                    ),
                    // Active bottom-right resize handle kept inside hit bounds
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onPanUpdate: (d) {
                          onResizeUpdate?.call(
                              def.id, d.delta.dx / W, d.delta.dy / H);
                        },
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: const Color(0xFF4F8BFF),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                            boxShadow: const [
                              BoxShadow(
                                  color: Color(0x66000000), blurRadius: 4),
                            ],
                          ),
                          child: const Icon(Icons.open_in_full,
                              size: 12, color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ],
              );
            }

            return Positioned(
              left: x,
              top: y,
              child: child,
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildHandle({required Alignment alignment, required Offset offset}) {
    return Positioned(
      left: alignment == Alignment.topLeft || alignment == Alignment.bottomLeft
          ? offset.dx
          : null,
      right: alignment == Alignment.topRight ? -offset.dx : null,
      top: alignment == Alignment.topLeft || alignment == Alignment.topRight
          ? offset.dy
          : null,
      bottom: alignment == Alignment.bottomLeft ? -offset.dy : null,
      child: IgnorePointer(
        child: Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: const Color(0xFF00E5FF),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 1.5),
          ),
        ),
      ),
    );
  }
}
