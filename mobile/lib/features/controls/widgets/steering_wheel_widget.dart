// lib/features/controls/widgets/steering_wheel_widget.dart
// Professional F1 virtual steering wheel with racing cockpit appearance,
// supporting touch drag and gyro motion steering.

import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/models/layout_model.dart';

class SteeringWheelWidget extends StatefulWidget {
  final ControlDefinition def;
  final bool editMode;
  final bool isSelected;
  final double?
      maxAngleDegrees; // total lock-to-lock angle (180, 360, 540, 720)
  final double? externalSteer; // -1..1 (from gyro motion sensor)
  final ValueListenable<double?>? externalSteerListenable;
  final int? gear;
  final double? speed;
  final double? rpmFraction; // 0..1
  final bool drsAvailable;
  final bool drsEngaged;
  final bool speedInMph;
  final void Function(double steer)? onSteer; // -1..1
  final void Function(bool isInteracting)? onInteractionChanged;

  const SteeringWheelWidget({
    super.key,
    required this.def,
    this.editMode = false,
    this.isSelected = false,
    this.maxAngleDegrees,
    this.externalSteer,
    this.externalSteerListenable,
    this.gear,
    this.speed,
    this.rpmFraction,
    this.drsAvailable = false,
    this.drsEngaged = false,
    this.speedInMph = false,
    this.onSteer,
    this.onInteractionChanged,
  });

  @override
  State<SteeringWheelWidget> createState() => _SteeringWheelWidgetState();
}

class _SteeringWheelWidgetState extends State<SteeringWheelWidget>
    with SingleTickerProviderStateMixin {
  double _angle = 0.0; // radians
  bool _isTouched = false;
  Offset? _lastTouch;
  Offset? _centre;
  late AnimationController _returnCtrl;
  late Animation<double> _returnAnim;

  double get maxAngleDegrees =>
      widget.maxAngleDegrees ?? widget.def.behaviour.steeringMaxAngle ?? 360.0;

  double get maxAngleRad => (maxAngleDegrees / 2.0) * math.pi / 180.0;

  @override
  void initState() {
    super.initState();
    _returnCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
    _returnAnim = Tween<double>(begin: 0, end: 0).animate(
        CurvedAnimation(parent: _returnCtrl, curve: Curves.easeOutCubic));
    _returnCtrl.addListener(() {
      setState(() => _angle = _returnAnim.value);
      widget.onSteer?.call(_steerValue);
    });
    widget.externalSteerListenable?.addListener(_onExternalSteerChanged);
  }

  void _onExternalSteerChanged() {
    if (!_isTouched && !widget.editMode && mounted) {
      final ext = widget.externalSteerListenable?.value ?? widget.externalSteer;
      if (ext != null) {
        final targetAngle =
            (ext * maxAngleRad).clamp(-maxAngleRad, maxAngleRad);
        if ((_angle - targetAngle).abs() > 0.001) {
          setState(() => _angle = targetAngle);
        }
      }
    }
  }

  @override
  void didUpdateWidget(SteeringWheelWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.externalSteerListenable != widget.externalSteerListenable) {
      oldWidget.externalSteerListenable
          ?.removeListener(_onExternalSteerChanged);
      widget.externalSteerListenable?.addListener(_onExternalSteerChanged);
    }
    // If not actively touched by the user and gyro externalSteer is provided, follow it
    if (!_isTouched && widget.externalSteer != null && !widget.editMode) {
      final targetAngle = (widget.externalSteer! * maxAngleRad)
          .clamp(-maxAngleRad, maxAngleRad);
      _angle = targetAngle;
    }
  }

  @override
  void dispose() {
    widget.externalSteerListenable?.removeListener(_onExternalSteerChanged);
    _returnCtrl.dispose();
    super.dispose();
  }

  double get _steerValue => (_angle / maxAngleRad).clamp(-1.0, 1.0);

  void _onPanStart(DragStartDetails d) {
    if (widget.editMode) return;
    _isTouched = true;
    _returnCtrl.stop();
    _lastTouch = d.localPosition;
    widget.onInteractionChanged?.call(true);
    HapticFeedback.selectionClick();
  }

  void _onPanUpdate(DragUpdateDetails d) {
    if (widget.editMode || _centre == null) return;
    final cur = d.localPosition;
    final prev = _lastTouch ?? cur;

    final cToPrev = prev - _centre!;
    final cToCur = cur - _centre!;

    final prevA = math.atan2(cToPrev.dy, cToPrev.dx);
    final curA = math.atan2(cToCur.dy, cToCur.dx);

    double delta = curA - prevA;
    while (delta > math.pi) {
      delta -= 2 * math.pi;
    }
    while (delta < -math.pi) {
      delta += 2 * math.pi;
    }

    setState(() {
      _angle = (_angle + delta).clamp(-maxAngleRad, maxAngleRad);
    });
    _lastTouch = cur;
    widget.onSteer?.call(_steerValue);
  }

  void _onPanEnd(DragEndDetails _) {
    if (widget.editMode) return;
    _isTouched = false;
    _lastTouch = null;
    widget.onInteractionChanged?.call(false);

    final ext = widget.externalSteerListenable?.value ?? widget.externalSteer;
    final targetEnd = ext != null
        ? (ext * maxAngleRad).clamp(-maxAngleRad, maxAngleRad)
        : 0.0;

    _returnAnim = Tween<double>(begin: _angle, end: targetEnd).animate(
      CurvedAnimation(parent: _returnCtrl, curve: Curves.easeOutCubic),
    );
    _returnCtrl.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.def.appearance;
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;

    return LayoutBuilder(
      builder: (ctx, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        _centre = Offset(w / 2, h / 2);

        return GestureDetector(
          onPanStart: widget.editMode ? null : _onPanStart,
          onPanUpdate: widget.editMode ? null : _onPanUpdate,
          onPanEnd: widget.editMode ? null : _onPanEnd,
          onPanCancel: () {
            _isTouched = false;
            _lastTouch = null;
          },
          child: Opacity(
            opacity: a.opacity,
            child: Container(
              decoration: BoxDecoration(
                color: a.backgroundColor.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(a.cornerRadius),
                border: Border.all(
                  color: widget.isSelected
                      ? Colors.blueAccent
                      : Colors.transparent,
                  width: widget.isSelected ? 2.5 : 0.0,
                ),
              ),
              child: Center(
                child: Transform.rotate(
                  angle: _angle,
                  child: CustomPaint(
                    size: Size(w * 0.96, h * 0.96),
                    painter: _F1WheelPainter(
                      accentColor: accent,
                      steer: _steerValue,
                      gear: widget.gear,
                      speed: widget.speed ?? 0.0,
                      rpmFraction: widget.rpmFraction ?? 0.0,
                      drsAvailable: widget.drsAvailable,
                      drsEngaged: widget.drsEngaged,
                      speedInMph: widget.speedInMph,
                      isGyroActive: widget.externalSteer != null ||
                          widget.externalSteerListenable != null,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _F1WheelPainter extends CustomPainter {
  final Color accentColor;
  final double steer;
  final int? gear;
  final double speed;
  final double rpmFraction;
  final bool drsAvailable;
  final bool drsEngaged;
  final bool speedInMph;
  final bool isGyroActive;

  _F1WheelPainter({
    required this.accentColor,
    required this.steer,
    required this.gear,
    required this.speed,
    required this.rpmFraction,
    required this.drsAvailable,
    required this.drsEngaged,
    required this.speedInMph,
    required this.isGyroActive,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final w = size.width;
    final h = size.height;

    // ── 1. F1 Butterfly Body (Carbon Fiber Chassis) ───────────────────────────
    final bodyPath = Path();
    // Contour with thumb rests & open top/bottom
    final left = w * 0.06;
    final right = w * 0.94;
    final top = h * 0.12;
    final bottom = h * 0.88;

    bodyPath.moveTo(w * 0.24, top);
    bodyPath.lineTo(w * 0.76, top); // Top bridge (where RPM LEDs sit)
    bodyPath.lineTo(w * 0.82, top + h * 0.06);
    bodyPath.lineTo(right, top + h * 0.18); // Right upper wing
    bodyPath.lineTo(right, bottom - h * 0.18); // Right grip
    bodyPath.lineTo(w * 0.82, bottom - h * 0.06);
    bodyPath.lineTo(w * 0.72, bottom); // Bottom right
    bodyPath.lineTo(w * 0.28, bottom); // Bottom cut-out
    bodyPath.lineTo(w * 0.18, bottom - h * 0.06);
    bodyPath.lineTo(left, bottom - h * 0.18); // Left grip
    bodyPath.lineTo(left, top + h * 0.18); // Left upper wing
    bodyPath.lineTo(w * 0.18, top + h * 0.06);
    bodyPath.close();

    // Chassis drop shadow
    canvas.drawShadow(
        bodyPath, Colors.black.withValues(alpha: 0.7), 10.0, true);

    // Carbon composite fill
    final chassisPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF262626), Color(0xFF141414), Color(0xFF0A0A0A)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawPath(bodyPath, chassisPaint);

    // Chassis bevel border
    final borderPaint = Paint()
      ..color = const Color(0xFF383838)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawPath(bodyPath, borderPaint);

    // ── 2. Ergonomic Rubberized Grips (Left & Right) ─────────────────────────
    final gripPaint = Paint()..color = const Color(0xFF181818);
    final gripDetailPaint = Paint()
      ..color = const Color(0xFF2E2E2E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    // Left grip
    final leftGripRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(left + 2, top + h * 0.18, w * 0.12, h * 0.52),
      const Radius.circular(8),
    );
    canvas.drawRRect(leftGripRect, gripPaint);
    canvas.drawRRect(leftGripRect, gripDetailPaint);
    // Left grip texture lines
    for (double y = top + h * 0.24; y < bottom - h * 0.22; y += h * 0.05) {
      canvas.drawLine(
        Offset(left + 5, y),
        Offset(left + w * 0.11, y),
        Paint()
          ..color = const Color(0xFF2B2B2B)
          ..strokeWidth = 1.2,
      );
    }

    // Right grip
    final rightGripRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(right - w * 0.12 - 2, top + h * 0.18, w * 0.12, h * 0.52),
      const Radius.circular(8),
    );
    canvas.drawRRect(rightGripRect, gripPaint);
    canvas.drawRRect(rightGripRect, gripDetailPaint);
    // Right grip texture lines
    for (double y = top + h * 0.24; y < bottom - h * 0.22; y += h * 0.05) {
      canvas.drawLine(
        Offset(right - w * 0.11, y),
        Offset(right - 5, y),
        Paint()
          ..color = const Color(0xFF2B2B2B)
          ..strokeWidth = 1.2,
      );
    }

    // ── 3. Top RPM Shift Light Bar (15 LEDs) ──────────────────────────────────
    final ledY = top + h * 0.045;
    const totalLeds = 15;
    final ledSpacing = (w * 0.44) / totalLeds;
    final startX = cx - (w * 0.22) + (ledSpacing / 2);

    for (int i = 0; i < totalLeds; i++) {
      final lx = startX + i * ledSpacing;
      final threshold = (i + 1) / totalLeds;
      final bool lit = rpmFraction >= threshold || rpmFraction > 0.98;

      Color ledColor;
      if (i < 5) {
        ledColor = const Color(0xFF00E676); // Green
      } else if (i < 10) {
        ledColor = const Color(0xFFFF1744); // Red
      } else {
        ledColor = const Color(0xFF2979FF); // Blue shift point
      }

      final ledPaint = Paint()
        ..color = lit ? ledColor : const Color(0xFF1E1E1E)
        ..style = PaintingStyle.fill;

      canvas.drawCircle(Offset(lx, ledY), math.min(w, h) * 0.016, ledPaint);

      if (lit) {
        // Glow effect
        final glowPaint = Paint()
          ..color = ledColor.withValues(alpha: 0.5)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
        canvas.drawCircle(Offset(lx, ledY), math.min(w, h) * 0.022, glowPaint);
      }
    }

    // ── 4. Center Telemetry LCD Display ───────────────────────────────────────
    final lcdW = w * 0.42;
    final lcdH = h * 0.38;
    final lcdRect = Rect.fromCenter(
        center: Offset(cx, cy - h * 0.03), width: lcdW, height: lcdH);
    final lcdRRect = RRect.fromRectAndRadius(lcdRect, const Radius.circular(8));

    // Screen bezel & glass
    canvas.drawRRect(lcdRRect, Paint()..color = const Color(0xFF080D12));
    canvas.drawRRect(
      lcdRRect,
      Paint()
        ..color = accentColor.withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // Screen details: Gear readout
    final gearStr = gear == null
        ? '-'
        : gear == 0
            ? 'N'
            : gear! < 0
                ? 'R'
                : '$gear';

    final gearColor = gear == null
        ? Colors.white38
        : gear == 0
            ? Colors.greenAccent
            : gear! < 0
                ? const Color(0xFFFF5252)
                : Colors.white;

    final gearSpan = TextSpan(
      text: gearStr,
      style: TextStyle(
        color: gearColor,
        fontSize: lcdH * 0.52,
        fontWeight: FontWeight.w900,
        fontFamily: 'Rajdhani',
      ),
    );
    final gearPainter = TextPainter(
      text: gearSpan,
      textDirection: TextDirection.ltr,
    )..layout();
    gearPainter.paint(
      canvas,
      Offset(cx - gearPainter.width / 2,
          cy - h * 0.03 - gearPainter.height / 2 - 2),
    );

    // Speed readout
    final speedUnit = speedInMph ? 'MPH' : 'KM/H';
    final speedSpan = TextSpan(
      text: '${speed.round()} $speedUnit',
      style: TextStyle(
        color: Colors.white70,
        fontSize: lcdH * 0.18,
        fontWeight: FontWeight.w700,
        fontFamily: 'Rajdhani',
      ),
    );
    final speedPainter = TextPainter(
      text: speedSpan,
      textDirection: TextDirection.ltr,
    )..layout();
    speedPainter.paint(
      canvas,
      Offset(cx - speedPainter.width / 2, cy - h * 0.03 + lcdH * 0.24),
    );

    // Top status badges in LCD (DRS & Mode)
    final badgeText = drsEngaged
        ? 'DRS ACTIVE'
        : drsAvailable
            ? 'DRS READY'
            : (isGyroActive ? 'GYRO ON' : 'APEX F1');
    final badgeColor = drsEngaged
        ? const Color(0xFF00E676)
        : drsAvailable
            ? const Color(0xFFFFD600)
            : accentColor;

    final badgeSpan = TextSpan(
      text: badgeText,
      style: TextStyle(
        color: badgeColor,
        fontSize: lcdH * 0.14,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.2,
      ),
    );
    final badgePainter = TextPainter(
      text: badgeSpan,
      textDirection: TextDirection.ltr,
    )..layout();
    badgePainter.paint(
      canvas,
      Offset(cx - badgePainter.width / 2, cy - h * 0.03 - lcdH * 0.44),
    );

    // ── 5. Cockpit Faceplate Buttons & Rotary Dials ───────────────────────────
    final btnRadius = math.min(w, h) * 0.032;

    void drawF1Button(double bx, double by, Color col, String label) {
      canvas.drawCircle(Offset(bx, by), btnRadius, Paint()..color = col);
      canvas.drawCircle(
        Offset(bx, by),
        btnRadius,
        Paint()
          ..color = Colors.black45
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
      final p = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            color: Colors.white,
            fontSize: btnRadius * 0.75,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      p.paint(canvas, Offset(bx - p.width / 2, by - p.height / 2));
    }

    // Left buttons (Radio, Pit)
    drawF1Button(
        cx - lcdW * 0.65, cy - lcdH * 0.35, const Color(0xFF1976D2), 'RAD');
    drawF1Button(
        cx - lcdW * 0.65, cy + lcdH * 0.30, const Color(0xFFE53935), 'PIT');

    // Right buttons (DRS, Neutral)
    drawF1Button(
        cx + lcdW * 0.65, cy - lcdH * 0.35, const Color(0xFF00C853), 'DRS');
    drawF1Button(
        cx + lcdW * 0.65, cy + lcdH * 0.30, const Color(0xFFFFA000), 'N');

    // Rotary dials at bottom
    final rotaryR = math.min(w, h) * 0.04;
    void drawRotary(double rx, double ry, String label) {
      canvas.drawCircle(
          Offset(rx, ry), rotaryR, Paint()..color = const Color(0xFF222222));
      canvas.drawCircle(
        Offset(rx, ry),
        rotaryR,
        Paint()
          ..color = const Color(0xFF444444)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      canvas.drawLine(
        Offset(rx, ry - rotaryR * 0.8),
        Offset(rx, ry),
        Paint()
          ..color = accentColor
          ..strokeWidth = 2.5,
      );
      final p = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            color: Colors.white54,
            fontSize: rotaryR * 0.6,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      p.paint(canvas, Offset(rx - p.width / 2, ry + rotaryR + 2));
    }

    drawRotary(cx - w * 0.12, bottom - h * 0.10, 'DIFF');
    drawRotary(cx + w * 0.12, bottom - h * 0.10, 'BB');

    // ── 6. Steering Angle Curved Gauge ────────────────────────────────────────
    final arcRect = Rect.fromCircle(center: Offset(cx, cy), radius: w * 0.44);
    final arcPaint = Paint()
      ..color = Colors.white12
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    // -60° to +60° sweep at top
    canvas.drawArc(
        arcRect, -math.pi / 2 - math.pi / 4, math.pi / 2, false, arcPaint);

    // Center tick
    canvas.drawLine(
      Offset(cx, cy - w * 0.44 - 4),
      Offset(cx, cy - w * 0.44 + 4),
      Paint()
        ..color = Colors.white54
        ..strokeWidth = 2,
    );

    // Active angle tick
    final steerAngle = -math.pi / 2 + (steer * math.pi / 4);
    final tx = cx + (w * 0.44) * math.cos(steerAngle);
    final ty = cy + (w * 0.44) * math.sin(steerAngle);
    canvas.drawCircle(Offset(tx, ty), 4.5, Paint()..color = accentColor);
  }

  @override
  bool shouldRepaint(_F1WheelPainter old) =>
      old.steer != steer ||
      old.gear != gear ||
      old.speed != speed ||
      old.rpmFraction != rpmFraction ||
      old.drsAvailable != drsAvailable ||
      old.drsEngaged != drsEngaged ||
      old.accentColor != accentColor ||
      old.isGyroActive != isGyroActive;
}
