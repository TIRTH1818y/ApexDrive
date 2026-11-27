// lib/features/controls/widgets/pedal_widget.dart
// Precision Throttle & Brake Pedals: 0% to 100% continuous analogue output.
// Supports Vertical Slider, Horizontal Slider, Drag Pedal, Pressure Touch,
// Hold-to-Pedal, and Analogue Trigger styles. Always returns to 0% on release.

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/models/layout_model.dart';
import '../../../core/models/control_type.dart';

class PedalWidget extends StatefulWidget {
  final ControlDefinition def;
  final bool editMode;
  final bool isSelected;
  final void Function(double value)? onValue; // 0.0 .. 1.0

  const PedalWidget({
    super.key,
    required this.def,
    this.editMode = false,
    this.isSelected = false,
    this.onValue,
  });

  @override
  State<PedalWidget> createState() => _PedalWidgetState();
}

class _PedalWidgetState extends State<PedalWidget>
    with SingleTickerProviderStateMixin {
  double _value = 0.0;
  Offset? _touchStartOffset;
  Timer? _holdTimer;

  bool get _isVertical {
    final style = widget.def.behaviour.pedalStyle;
    if (style == PedalStyle.horizontalSlider) return false;
    return widget.def.type == ControlType.throttlePedalV ||
        widget.def.type == ControlType.brakePedalV ||
        widget.def.type == ControlType.clutchPedal ||
        style == PedalStyle.verticalSlider ||
        style == PedalStyle.dragPedal ||
        style == PedalStyle.pressureTouch;
  }

  bool get _isThrottle =>
      widget.def.type == ControlType.throttlePedalV ||
      widget.def.type == ControlType.throttleSliderH ||
      widget.def.id.contains('throttle') ||
      widget.def.id.contains('gas');

  Color get _pedalColor =>
      _isThrottle ? const Color(0xFF00E676) : const Color(0xFFFF1744);

  void _onPointerDown(PointerDownEvent e, Size size) {
    if (widget.editMode) return;
    _touchStartOffset = e.localPosition;

    final style = widget.def.behaviour.pedalStyle;
    if (style == PedalStyle.holdButton) {
      _startHoldRamping();
      return;
    }

    _updateFromOffset(e.localPosition, size);
    if (widget.def.behaviour.hapticFeedback) {
      HapticFeedback.selectionClick();
    }
  }

  void _onPointerMove(PointerMoveEvent e, Size size) {
    if (widget.editMode) return;
    final style = widget.def.behaviour.pedalStyle;
    if (style == PedalStyle.holdButton) return;

    if (style == PedalStyle.pressureTouch && _touchStartOffset != null) {
      // Pressure style: distance dragged upwards from initial contact point
      final dy = (_touchStartOffset!.dy - e.localPosition.dy);
      final raw = (dy / (size.height * 0.6)).clamp(0.0, 1.0);
      _applyValue(raw);
    } else {
      _updateFromOffset(e.localPosition, size);
    }
  }

  void _onPointerUp(PointerUpEvent e) {
    if (widget.editMode) return;
    _release();
  }

  void _onPointerCancel(PointerCancelEvent e) {
    if (widget.editMode) return;
    _release();
  }

  void _updateFromOffset(Offset local, Size size) {
    double raw;
    if (_isVertical) {
      // Top is 100%, bottom is 0%
      raw = 1.0 - (local.dy / size.height).clamp(0.0, 1.0);
    } else {
      // Right is 100%, left is 0%
      raw = (local.dx / size.width).clamp(0.0, 1.0);
    }

    _applyValue(raw);
  }

  void _applyValue(double raw) {
    final b = widget.def.behaviour;

    // Apply dead zone
    double v;
    if (raw < b.deadZone) {
      v = 0.0;
    } else {
      v = (raw - b.deadZone) / (1.0 - b.deadZone);
    }

    // Apply response curve
    switch (b.responseCurve) {
      case ResponseCurve.quadratic:
        v = v * v;
        break;
      case ResponseCurve.cubic:
        v = v * v * v;
        break;
      case ResponseCurve.exponential:
        v = (v > 0) ? (v * v * 0.7 + v * 0.3) : 0.0;
        break;
      case ResponseCurve.linear:
        break;
    }

    // Invert if configured
    if (b.inverted) {
      v = 1.0 - v;
    }

    final clamped = v.clamp(0.0, 1.0);
    setState(() => _value = clamped);
    widget.onValue?.call(_value);
  }

  void _startHoldRamping() {
    _holdTimer?.cancel();
    _value = 0.1;
    widget.onValue?.call(_value);
    _holdTimer = Timer.periodic(const Duration(milliseconds: 20), (timer) {
      setState(() {
        _value = (_value + 0.05).clamp(0.0, 1.0);
      });
      widget.onValue?.call(_value);
      if (_value >= 1.0) {
        timer.cancel();
      }
    });
  }

  void _release() {
    _holdTimer?.cancel();
    _touchStartOffset = null;
    setState(() => _value = 0.0);
    widget.onValue?.call(0.0);
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.def.appearance;
    final pct = (_value * 100).toInt();

    return LayoutBuilder(
      builder: (ctx, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);

        return Listener(
          onPointerDown: (e) => _onPointerDown(e, size),
          onPointerMove: (e) => _onPointerMove(e, size),
          onPointerUp: _onPointerUp,
          onPointerCancel: _onPointerCancel,
          child: Opacity(
            opacity: a.opacity,
            child: Container(
              decoration: BoxDecoration(
                color: a.backgroundColor,
                borderRadius: BorderRadius.circular(a.cornerRadius),
                border: Border.all(
                  color: widget.isSelected ? Colors.blueAccent : a.borderColor,
                  width: widget.isSelected ? 2.5 : a.borderWidth,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.5),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(a.cornerRadius - 1),
                child: Stack(
                  children: [
                    // Dynamic Fill Bar
                    Positioned.fill(
                      child: _isVertical
                          ? Align(
                              alignment: Alignment.bottomCenter,
                              child: FractionallySizedBox(
                                heightFactor: _value,
                                child: Container(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.bottomCenter,
                                      end: Alignment.topCenter,
                                      colors: [
                                        _pedalColor.withValues(alpha: 0.4),
                                        _pedalColor,
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            )
                          : Align(
                              alignment: Alignment.centerLeft,
                              child: FractionallySizedBox(
                                widthFactor: _value,
                                child: Container(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.centerLeft,
                                      end: Alignment.centerRight,
                                      colors: [
                                        _pedalColor.withValues(alpha: 0.4),
                                        _pedalColor,
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                    ),

                    // Tread Plate Ribs
                    if (_isVertical)
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _PedalRibsPainter(
                            activeFraction: _value,
                            color: _pedalColor,
                          ),
                        ),
                      ),

                    // Label & Real-Time Percentage Readout
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Align(
                        alignment: _isVertical
                            ? Alignment.center
                            : Alignment.centerLeft,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                a.label ?? (_isThrottle ? 'GAS' : 'BRK'),
                                style: TextStyle(
                                  color: a.foregroundColor,
                                  fontSize: a.fontSize,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 2.0,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '$pct%',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontFamily: 'monospace',
                                  fontWeight: FontWeight.bold,
                                  shadows: [
                                    Shadow(
                                      color: _pedalColor.withValues(alpha: 0.8),
                                      blurRadius: 6,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PedalRibsPainter extends CustomPainter {
  final double activeFraction;
  final Color color;

  _PedalRibsPainter({required this.activeFraction, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    const count = 12;
    final step = size.height / count;
    final ribPaint = Paint()
      ..color = Colors.white12
      ..strokeWidth = 2.0;

    for (int i = 1; i < count; i++) {
      final y = i * step;
      canvas.drawLine(
          Offset(size.width * 0.15, y), Offset(size.width * 0.85, y), ribPaint);
    }
  }

  @override
  bool shouldRepaint(_PedalRibsPainter old) =>
      old.activeFraction != activeFraction;
}
