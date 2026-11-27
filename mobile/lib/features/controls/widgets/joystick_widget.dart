// lib/features/controls/widgets/joystick_widget.dart
// Precision virtual analogue joystick with continuous [-1.0, 1.0] output and L3/R3 click.

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/models/layout_model.dart';

class JoystickWidget extends StatefulWidget {
  final ControlDefinition def;
  final bool editMode;
  final bool isSelected;
  final double? sensitivity;
  final void Function(double x, double y)? onVectorChanged;
  final void Function(double steer)? onSteer;
  final void Function(bool pressed)? onClick;
  final void Function(bool isInteracting)? onInteractionChanged;

  const JoystickWidget({
    super.key,
    required this.def,
    this.editMode = false,
    this.isSelected = false,
    this.sensitivity,
    this.onVectorChanged,
    this.onSteer,
    this.onClick,
    this.onInteractionChanged,
  });

  @override
  State<JoystickWidget> createState() => _JoystickWidgetState();
}

class _JoystickWidgetState extends State<JoystickWidget>
    with SingleTickerProviderStateMixin {
  Offset _thumbPosition = Offset.zero;
  bool _isDragging = false;
  bool _isClickPressed = false;
  late AnimationController _springController;
  late Animation<Offset> _springAnimation;
  double _currentMaxTravel = 40.0;

  @override
  void initState() {
    super.initState();
    _springController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 110),
    )
      ..addListener(() {
        setState(() {
          _thumbPosition = _springAnimation.value;
        });
        _emitValues();
      })
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _thumbPosition = Offset.zero;
          _emitValues();
          widget.onInteractionChanged?.call(false);
        }
      });
  }

  @override
  void dispose() {
    _springController.dispose();
    super.dispose();
  }

  void _onPanStart(DragStartDetails details, Offset center, double maxTravel) {
    if (widget.editMode) return;
    _springController.stop();
    _isDragging = true;
    widget.onInteractionChanged?.call(true);
    _currentMaxTravel = maxTravel;
    _updateOffset(details.localPosition, center, maxTravel);
    if (widget.def.behaviour.hapticFeedback) {
      HapticFeedback.selectionClick();
    }
  }

  void _onPanUpdate(
      DragUpdateDetails details, Offset center, double maxTravel) {
    if (widget.editMode) return;
    _currentMaxTravel = maxTravel;
    _updateOffset(details.localPosition, center, maxTravel);
  }

  void _onPanEnd(DragEndDetails details) {
    if (widget.editMode) return;
    _isDragging = false;
    widget.onInteractionChanged?.call(false);
    _springAnimation = Tween<Offset>(
      begin: _thumbPosition,
      end: Offset.zero,
    ).animate(
        CurvedAnimation(parent: _springController, curve: Curves.easeOutCubic));
    _springController.forward(from: 0.0);

    if (_isClickPressed) {
      _isClickPressed = false;
      widget.onClick?.call(false);
    }
  }

  void _updateOffset(Offset localPos, Offset center, double maxTravel) {
    final delta = localPos - center;
    final dist = delta.distance;

    if (dist <= maxTravel) {
      _thumbPosition = delta;
    } else if (dist > 0) {
      _thumbPosition = Offset(
        (delta.dx / dist) * maxTravel,
        (delta.dy / dist) * maxTravel,
      );
    }

    setState(() {});
    _emitValues();
  }

  void _emitValues() {
    final b = widget.def.behaviour;
    final maxTravel = _currentMaxTravel > 0 ? _currentMaxTravel : 1.0;

    // True normalized coordinates [-1.0, 1.0] across full physical stick travel
    var nx = (_thumbPosition.dx / maxTravel).clamp(-1.0, 1.0);
    var ny = (_thumbPosition.dy / maxTravel).clamp(-1.0, 1.0);

    // Dead zone handling with smooth re-scaling
    final mag = math.sqrt(nx * nx + ny * ny);
    if (mag < b.deadZone) {
      nx = 0.0;
      ny = 0.0;
    } else {
      final scale = (mag - b.deadZone) / (1.0 - b.deadZone);
      nx = (nx / mag) * scale;
      ny = (ny / mag) * scale;
    }

    // Apply sensitivity (from widget or control behaviour)
    final sens = widget.sensitivity ?? b.sensitivity;
    nx = (nx * sens).clamp(-1.0, 1.0);
    ny = (ny * sens).clamp(-1.0, 1.0);

    // Invert if configured
    if (b.inverted) {
      nx = -nx;
      ny = -ny;
    }

    widget.onVectorChanged?.call(nx, ny);
    widget.onSteer?.call(nx);
  }

  void _onCenterClick() {
    if (widget.editMode) return;
    _isClickPressed = !_isClickPressed;
    HapticFeedback.mediumImpact();
    widget.onClick?.call(_isClickPressed);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.def.appearance;

    return LayoutBuilder(
      builder: (ctx, constraints) {
        final size = math.min(constraints.maxWidth, constraints.maxHeight);
        final radius = size / 2;
        final stickRadius = radius * 0.38;
        final maxTravel = radius - stickRadius - 3;
        _currentMaxTravel = maxTravel;

        final center =
            Offset(constraints.maxWidth / 2, constraints.maxHeight / 2);
        final thumbOffset = center + _thumbPosition;

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanStart:
              widget.editMode ? null : (d) => _onPanStart(d, center, maxTravel),
          onPanUpdate: widget.editMode
              ? null
              : (d) => _onPanUpdate(d, center, maxTravel),
          onPanEnd: widget.editMode ? null : _onPanEnd,
          onDoubleTap: widget.editMode ? null : _onCenterClick,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Outer Ring & Housing
              Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: a.backgroundColor.withValues(alpha: a.opacity),
                  border: Border.all(
                    color:
                        widget.isSelected ? Colors.blueAccent : a.borderColor,
                    width: widget.isSelected ? 2.5 : a.borderWidth,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.6),
                      blurRadius: 10,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: CustomPaint(
                  painter: _JoystickBackgroundPainter(
                    accentColor: a.foregroundColor.withValues(alpha: 0.25),
                    borderColor: a.borderColor,
                  ),
                ),
              ),

              // Stick Thumb
              Positioned(
                left: thumbOffset.dx - stickRadius,
                top: thumbOffset.dy - stickRadius,
                child: Container(
                  width: stickRadius * 2,
                  height: stickRadius * 2,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        _isClickPressed
                            ? a.foregroundColor
                            : const Color(0xFF2E2E36),
                        const Color(0xFF141418),
                      ],
                      center: const Alignment(-0.2, -0.2),
                      radius: 0.85,
                    ),
                    border: Border.all(
                      color: _isDragging ? a.foregroundColor : Colors.white24,
                      width: 2.0,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: (_isDragging ? a.foregroundColor : Colors.black)
                            .withValues(alpha: 0.4),
                        blurRadius: 8,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: Center(
                    child: Container(
                      width: stickRadius * 0.75,
                      height: stickRadius * 0.75,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.black38,
                        border: Border.all(color: Colors.white12, width: 1.0),
                      ),
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            widget.def.appearance.label ?? 'L3',
                            style: TextStyle(
                              color: a.foregroundColor,
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _JoystickBackgroundPainter extends CustomPainter {
  final Color accentColor;
  final Color borderColor;

  _JoystickBackgroundPainter(
      {required this.accentColor, required this.borderColor});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;

    final paintLine = Paint()
      ..color = borderColor.withValues(alpha: 0.6)
      ..strokeWidth = 1.0;

    // Crosshairs
    canvas.drawLine(Offset(cx - 20, cy), Offset(cx + 20, cy), paintLine);
    canvas.drawLine(Offset(cx, cy - 20), Offset(cx, cy + 20), paintLine);

    // Inner guide circle
    final paintCircle = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    canvas.drawCircle(Offset(cx, cy), size.width * 0.28, paintCircle);
  }

  @override
  bool shouldRepaint(_JoystickBackgroundPainter old) => false;
}
