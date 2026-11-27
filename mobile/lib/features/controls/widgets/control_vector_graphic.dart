// lib/features/controls/widgets/control_vector_graphic.dart
// Crisp pure-vector Flutter CustomPaint graphics for every controller control
// (PlayStation geometric shapes, A/B/X/Y, analogue sticks, D-Pad, triggers,
// steering wheel, gas/brake pedals, custom buttons, and home card controller previews).

import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/models/control_type.dart';
import '../../../core/models/layout_model.dart';
import '../../../theme/app_theme.dart';

enum VectorGlyph { triangle, circle, cross, square }

/// Renders PlayStation geometric vector symbols with anti-aliased strokes.
class PlayStationSymbolWidget extends StatelessWidget {
  final VectorGlyph glyph;
  final Color color;
  final double size;
  final double strokeWidth;

  const PlayStationSymbolWidget({
    super.key,
    required this.glyph,
    required this.color,
    this.size = 20,
    this.strokeWidth = 2.4,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _PsSymbolPainter(
        glyph: glyph,
        color: color,
        strokeWidth: strokeWidth,
      ),
    );
  }
}

class _PsSymbolPainter extends CustomPainter {
  final VectorGlyph glyph;
  final Color color;
  final double strokeWidth;

  const _PsSymbolPainter({
    required this.glyph,
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final pad = s * 0.16;
    final r = Rect.fromLTWH(pad, pad, s - pad * 2, s - pad * 2);

    switch (glyph) {
      case VectorGlyph.triangle:
        final path = Path()
          ..moveTo(r.center.dx, r.top)
          ..lineTo(r.right, r.bottom)
          ..lineTo(r.left, r.bottom)
          ..close();
        canvas.drawPath(path, p);
      case VectorGlyph.circle:
        canvas.drawCircle(r.center, r.width / 2, p);
      case VectorGlyph.cross:
        canvas.drawLine(r.topLeft, r.bottomRight, p);
        canvas.drawLine(r.topRight, r.bottomLeft, p);
      case VectorGlyph.square:
        canvas.drawRRect(
          RRect.fromRectAndRadius(r, const Radius.circular(1.5)),
          p,
        );
    }
  }

  @override
  bool shouldRepaint(_PsSymbolPainter old) =>
      old.glyph != glyph ||
      old.color != color ||
      old.strokeWidth != strokeWidth;
}

/// Renders an authentic vector icon/thumbnail for any [ControlType]
/// inside the Visual Button Library or Control Card.
class ControlVectorGraphic extends StatelessWidget {
  final ControlType type;
  final Color accent;
  final double size;

  const ControlVectorGraphic({
    super.key,
    required this.type,
    required this.accent,
    this.size = 52,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _ControlPreviewPainter(type: type, accent: accent),
      ),
    );
  }
}

class _ControlPreviewPainter extends CustomPainter {
  final ControlType type;
  final Color accent;

  const _ControlPreviewPainter({required this.type, required this.accent});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final c = Offset(w / 2, h / 2);
    final r = math.min(w, h) * 0.44;

    switch (type) {
      case ControlType.joystickLeft:
      case ControlType.joystickRight:
      case ControlType.virtualJoystick:
        final stickColor =
            type == ControlType.joystickRight ? AppTheme.cyan : accent;
        _drawJoystick(
          canvas,
          c,
          r,
          stickColor,
          type == ControlType.joystickRight
              ? 'RS'
              : (type == ControlType.joystickLeft ? 'LS' : 'JS'),
        );

      case ControlType.dpadGroup:
      case ControlType.dpadSteering:
        _drawDpad(canvas, c, r, accent);

      case ControlType.steeringButtons:
        _drawDirectionalPair(canvas, size, accent);

      case ControlType.abxyGroup:
        _drawCluster(canvas, c, r, isAbxy: true);

      case ControlType.psFaceGroup:
        _drawCluster(canvas, c, r, isAbxy: false);

      case ControlType.btnTriangle:
        _drawPsSingleButton(
            canvas, c, r * 0.85, const Color(0xFF10B981), VectorGlyph.triangle);
      case ControlType.btnCircle:
        _drawPsSingleButton(
            canvas, c, r * 0.85, const Color(0xFFEF4444), VectorGlyph.circle);
      case ControlType.btnCross:
        _drawPsSingleButton(
            canvas, c, r * 0.85, const Color(0xFF4F8BFF), VectorGlyph.cross);
      case ControlType.btnSquare:
        _drawPsSingleButton(
            canvas, c, r * 0.85, const Color(0xFFEC4899), VectorGlyph.square);

      case ControlType.btnA:
        _drawLetterCircle(canvas, c, r * 0.85, const Color(0xFF10B981), 'A');
      case ControlType.btnB:
        _drawLetterCircle(canvas, c, r * 0.85, const Color(0xFFEF4444), 'B');
      case ControlType.btnX:
        _drawLetterCircle(canvas, c, r * 0.85, const Color(0xFF4F8BFF), 'X');
      case ControlType.btnY:
        _drawLetterCircle(canvas, c, r * 0.85, const Color(0xFFF59E0B), 'Y');

      case ControlType.btnL1:
        _drawShoulder(canvas, size, 'L1', accent, isTrigger: false);
      case ControlType.btnR1:
        _drawShoulder(canvas, size, 'R1', accent, isTrigger: false);
      case ControlType.btnLb:
        _drawShoulder(canvas, size, 'LB', accent, isTrigger: false);
      case ControlType.btnRb:
        _drawShoulder(canvas, size, 'RB', accent, isTrigger: false);
      case ControlType.btnL2:
        _drawShoulder(canvas, size, 'L2 / LT', AppTheme.cyan, isTrigger: true);
      case ControlType.btnR2:
        _drawShoulder(canvas, size, 'R2 / RT', AppTheme.success,
            isTrigger: true);

      case ControlType.steeringWheel:
        _drawSteeringWheel(canvas, c, r, accent);

      case ControlType.throttlePedalV:
      case ControlType.throttleSliderH:
        _drawPedal(canvas, size, AppTheme.success, 'GAS',
            horizontal: type == ControlType.throttleSliderH);

      case ControlType.brakePedalV:
      case ControlType.brakeSliderH:
        _drawPedal(canvas, size, AppTheme.error, 'BRK',
            horizontal: type == ControlType.brakeSliderH);

      case ControlType.clutchPedal:
        _drawPedal(canvas, size, AppTheme.cyan, 'CLT', horizontal: false);

      case ControlType.gearUp:
        _drawBadgePill(canvas, size, AppTheme.success, 'GEAR +', isUp: true);
      case ControlType.gearDown:
        _drawBadgePill(canvas, size, AppTheme.warning, 'GEAR -', isDown: true);

      case ControlType.centralDashboard:
      case ControlType.speedGauge:
      case ControlType.rpmGauge:
      case ControlType.gearDisplay:
      case ControlType.shiftLight:
        _drawHudDisplay(canvas, size, accent);

      default:
        _drawCustomPill(canvas, size, accent, _shortTag(type));
    }
  }

  void _drawJoystick(
      Canvas canvas, Offset c, double r, Color color, String label) {
    // Outer well
    canvas.drawCircle(
      c,
      r,
      Paint()..color = const Color(0xFF141824),
    );
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = color.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    // Cardinal directional notches
    final notchPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.28)
      ..strokeWidth = 1.2;
    for (int i = 0; i < 4; i++) {
      final ang = i * math.pi / 2;
      canvas.drawLine(
        Offset(c.dx + math.cos(ang) * (r * 0.72),
            c.dy + math.sin(ang) * (r * 0.72)),
        Offset(c.dx + math.cos(ang) * (r * 0.90),
            c.dy + math.sin(ang) * (r * 0.90)),
        notchPaint,
      );
    }
    // Thumbstick cap
    canvas.drawCircle(
      c,
      r * 0.56,
      Paint()..color = const Color(0xFF232B3E),
    );
    canvas.drawCircle(
      c,
      r * 0.56,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
    _paintCenteredText(canvas, c, label, color, r * 0.42);
  }

  void _drawDpad(Canvas canvas, Offset c, double r, Color color) {
    canvas.drawCircle(
      c,
      r,
      Paint()..color = const Color(0xFF141824),
    );
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = AppTheme.border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    final armW = r * 0.48;
    final armL = r * 1.44;
    final fill = Paint()..color = const Color(0xFF263044);
    final stroke = Paint()
      ..color = color.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final hRect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: c, width: armL, height: armW),
        const Radius.circular(3));
    final vRect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: c, width: armW, height: armL),
        const Radius.circular(3));
    canvas.drawRRect(hRect, fill);
    canvas.drawRRect(vRect, fill);
    canvas.drawRRect(hRect, stroke);
    canvas.drawRRect(vRect, stroke);
    // Clean inner center dimple
    canvas.drawCircle(
        c, r * 0.14, Paint()..color = color.withValues(alpha: 0.7));
  }

  void _drawDirectionalPair(Canvas canvas, Size size, Color color) {
    final w = size.width;
    final h = size.height;
    final leftBox = RRect.fromRectAndRadius(
        Rect.fromLTWH(2, h * 0.24, w * 0.44, h * 0.52),
        const Radius.circular(6));
    final rightBox = RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.54, h * 0.24, w * 0.44, h * 0.52),
        const Radius.circular(6));
    final bg = Paint()..color = const Color(0xFF1A2030);
    final border = Paint()
      ..color = color.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    canvas.drawRRect(leftBox, bg);
    canvas.drawRRect(rightBox, bg);
    canvas.drawRRect(leftBox, border);
    canvas.drawRRect(rightBox, border);

    final chevron = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final lc = leftBox.outerRect.center;
    final rc = rightBox.outerRect.center;
    final s = w * 0.08;
    canvas.drawPath(
      Path()
        ..moveTo(lc.dx + s, lc.dy - s)
        ..lineTo(lc.dx - s, lc.dy)
        ..lineTo(lc.dx + s, lc.dy + s),
      chevron,
    );
    canvas.drawPath(
      Path()
        ..moveTo(rc.dx - s, rc.dy - s)
        ..lineTo(rc.dx + s, rc.dy)
        ..lineTo(rc.dx - s, rc.dy + s),
      chevron,
    );
  }

  void _drawCluster(Canvas canvas, Offset c, double r, {required bool isAbxy}) {
    canvas.drawCircle(c, r, Paint()..color = const Color(0xFF141824));
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = AppTheme.border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    final d = r * 0.54;
    final br = r * 0.26;
    if (isAbxy) {
      _drawLetterCircle(
          canvas, Offset(c.dx, c.dy - d), br, const Color(0xFFF59E0B), 'Y');
      _drawLetterCircle(
          canvas, Offset(c.dx + d, c.dy), br, const Color(0xFFEF4444), 'B');
      _drawLetterCircle(
          canvas, Offset(c.dx, c.dy + d), br, const Color(0xFF10B981), 'A');
      _drawLetterCircle(
          canvas, Offset(c.dx - d, c.dy), br, const Color(0xFF4F8BFF), 'X');
    } else {
      _drawPsSingleButton(canvas, Offset(c.dx, c.dy - d), br,
          const Color(0xFF10B981), VectorGlyph.triangle);
      _drawPsSingleButton(canvas, Offset(c.dx + d, c.dy), br,
          const Color(0xFFEF4444), VectorGlyph.circle);
      _drawPsSingleButton(canvas, Offset(c.dx, c.dy + d), br,
          const Color(0xFF4F8BFF), VectorGlyph.cross);
      _drawPsSingleButton(canvas, Offset(c.dx - d, c.dy), br,
          const Color(0xFFEC4899), VectorGlyph.square);
    }
  }

  void _drawLetterCircle(
      Canvas canvas, Offset c, double r, Color color, String letter) {
    canvas.drawCircle(c, r, Paint()..color = const Color(0xFF1B2232));
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    _paintCenteredText(canvas, c, letter, color, r * 0.95);
  }

  void _drawPsSingleButton(
      Canvas canvas, Offset c, double r, Color color, VectorGlyph glyph) {
    canvas.drawCircle(c, r, Paint()..color = const Color(0xFF1B2232));
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    canvas.save();
    canvas.translate(c.dx - r * 0.72, c.dy - r * 0.72);
    _PsSymbolPainter(
      glyph: glyph,
      color: color,
      strokeWidth: math.max(1.5, r * 0.2),
    ).paint(canvas, Size.square(r * 1.44));
    canvas.restore();
  }

  void _drawShoulder(Canvas canvas, Size size, String label, Color color,
      {required bool isTrigger}) {
    final rect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: size.width * 0.88,
      height: size.height * (isTrigger ? 0.54 : 0.44),
    );
    final rr = RRect.fromRectAndCorners(
      rect,
      topLeft: Radius.circular(isTrigger ? 14 : 10),
      topRight: Radius.circular(isTrigger ? 14 : 10),
      bottomLeft: Radius.circular(isTrigger ? 6 : 5),
      bottomRight: Radius.circular(isTrigger ? 6 : 5),
    );
    canvas.drawRRect(rr, Paint()..color = const Color(0xFF1A2233));
    canvas.drawRRect(
      rr,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    _paintCenteredText(canvas, rect.center, label, Colors.white,
        size.height * (label.length > 3 ? 0.21 : 0.25));
  }

  void _drawSteeringWheel(Canvas canvas, Offset c, double r, Color color) {
    // Outer wheel ring
    canvas.drawCircle(
      c,
      r * 0.9,
      Paint()
        ..color = const Color(0xFF283044)
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.22,
    );
    // Top center racing stripe
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r * 0.9),
      -math.pi / 2 - 0.22,
      0.44,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.22,
    );
    // Horizontal butterfly spoke & hub
    canvas.drawLine(
      Offset(c.dx - r * 0.72, c.dy),
      Offset(c.dx + r * 0.72, c.dy),
      Paint()
        ..color = const Color(0xFF3A4560)
        ..strokeWidth = r * 0.2,
    );
    canvas.drawCircle(c, r * 0.26, Paint()..color = const Color(0xFF141824));
    canvas.drawCircle(
      c,
      r * 0.26,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
  }

  void _drawPedal(Canvas canvas, Size size, Color color, String label,
      {required bool horizontal}) {
    final rect = horizontal
        ? Rect.fromCenter(
            center: Offset(size.width / 2, size.height / 2),
            width: size.width * 0.86,
            height: size.height * 0.42,
          )
        : Rect.fromCenter(
            center: Offset(size.width / 2, size.height / 2),
            width: size.width * 0.48,
            height: size.height * 0.84,
          );
    final rr = RRect.fromRectAndRadius(rect, const Radius.circular(6));
    canvas.drawRRect(rr, Paint()..color = const Color(0xFF181F2F));
    // Active travel fill bar
    final fillRect = horizontal
        ? Rect.fromLTWH(
            rect.left + 2, rect.top + 2, rect.width * 0.65, rect.height - 4)
        : Rect.fromLTWH(rect.left + 2, rect.bottom - rect.height * 0.65,
            rect.width - 4, rect.height * 0.63);
    canvas.drawRRect(
      RRect.fromRectAndRadius(fillRect, const Radius.circular(4)),
      Paint()..color = color.withValues(alpha: 0.35),
    );
    canvas.drawRRect(
      rr,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    _paintCenteredText(
        canvas, rect.center, label, Colors.white, size.shortestSide * 0.19);
  }

  void _drawBadgePill(Canvas canvas, Size size, Color color, String text,
      {bool isUp = false, bool isDown = false}) {
    final rect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: size.width * 0.86,
      height: size.height * 0.46,
    );
    final rr = RRect.fromRectAndRadius(rect, const Radius.circular(8));
    canvas.drawRRect(rr, Paint()..color = const Color(0xFF192030));
    canvas.drawRRect(
      rr,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    _paintCenteredText(
        canvas, rect.center, text, color, size.shortestSide * 0.18);
  }

  void _drawHudDisplay(Canvas canvas, Size size, Color color) {
    final rect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: size.width * 0.84,
      height: size.height * 0.62,
    );
    final rr = RRect.fromRectAndRadius(rect, const Radius.circular(7));
    canvas.drawRRect(rr, Paint()..color = const Color(0xFF131824));
    canvas.drawRRect(
      rr,
      Paint()
        ..color = color.withValues(alpha: 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    // Mini RPM bars
    for (int i = 0; i < 4; i++) {
      final bx = rect.left + 6 + i * ((rect.width - 12) / 4);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(bx, rect.top + 5, (rect.width - 18) / 4, 3),
          const Radius.circular(1.5),
        ),
        Paint()..color = i < 3 ? AppTheme.success : AppTheme.error,
      );
    }
    _paintCenteredText(
      canvas,
      Offset(rect.center.dx, rect.center.dy + 3),
      'HUD',
      AppTheme.textPrimary,
      size.shortestSide * 0.21,
    );
  }

  void _drawCustomPill(Canvas canvas, Size size, Color color, String label) {
    final rect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: size.width * 0.82,
      height: size.height * 0.56,
    );
    final rr = RRect.fromRectAndRadius(rect, const Radius.circular(10));
    canvas.drawRRect(rr, Paint()..color = const Color(0xFF182030));
    canvas.drawRRect(
      rr,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    _paintCenteredText(
      canvas,
      rect.center,
      label,
      Colors.white,
      size.shortestSide * (label.length > 4 ? 0.17 : 0.22),
    );
  }

  String _shortTag(ControlType type) {
    switch (type) {
      case ControlType.btnL3:
        return 'L3';
      case ControlType.btnR3:
        return 'R3';
      case ControlType.btnTouchpad:
        return 'PAD';
      case ControlType.btnOptions:
      case ControlType.btnStart:
      case ControlType.pauseMenu:
        return 'MENU';
      case ControlType.btnShare:
      case ControlType.btnBack:
        return 'VIEW';
      case ControlType.drs:
        return 'DRS';
      case ControlType.ers:
        return 'ERS';
      case ControlType.flashback:
        return 'REW';
      case ControlType.camera:
        return 'CAM';
      case ControlType.customButton:
        return 'BTN';
      case ControlType.customAxis:
        return 'AXIS';
      default:
        return 'ACT';
    }
  }

  void _paintCenteredText(
      Canvas canvas, Offset center, String text, Color color, double fontSize) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize.clamp(7.0, 18.0),
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
        canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
  }

  @override
  bool shouldRepaint(_ControlPreviewPainter old) =>
      old.type != type || old.accent != accent;
}

/// Crisp schematic controller preview for Home screen cards.
class ControllerLayoutPreview extends StatelessWidget {
  final LayoutModel layout;
  final Color accent;

  const ControllerLayoutPreview({
    super.key,
    required this.layout,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    if (layout.controls.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add_box_outlined,
                color: accent.withValues(alpha: 0.7), size: 22),
            const SizedBox(height: 3),
            const Text(
              'Blank Canvas',
              style: TextStyle(color: AppTheme.textMuted, fontSize: 10),
            ),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (ctx, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        return CustomPaint(
          size: Size(w, h),
          painter: _MiniLayoutVectorPainter(
            controls: layout.controls,
            accent: accent,
          ),
        );
      },
    );
  }
}

class _MiniLayoutVectorPainter extends CustomPainter {
  final List<ControlDefinition> controls;
  final Color accent;

  const _MiniLayoutVectorPainter({
    required this.controls,
    required this.accent,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    for (final c in controls) {
      final rect = Rect.fromLTWH(
        (c.nx * w).clamp(0.0, math.max(0.0, w - 6)),
        (c.ny * h).clamp(0.0, math.max(0.0, h - 6)),
        (c.nw * w).clamp(6.0, w),
        (c.nh * h).clamp(6.0, h),
      );
      final color = _colorFor(c);

      if (c.type == ControlType.abxyGroup ||
          c.type == ControlType.psFaceGroup) {
        final r = math.min(rect.width, rect.height) * 0.45;
        final ctr = rect.center;
        canvas.drawCircle(
            ctr, r, Paint()..color = color.withValues(alpha: 0.14));
        final dotR = math.max(2.0, r * 0.24);
        final off = r * 0.56;
        canvas.drawCircle(Offset(ctr.dx, ctr.dy - off), dotR,
            Paint()..color = const Color(0xFFF59E0B));
        canvas.drawCircle(Offset(ctr.dx + off, ctr.dy), dotR,
            Paint()..color = const Color(0xFFEF4444));
        canvas.drawCircle(Offset(ctr.dx, ctr.dy + off), dotR,
            Paint()..color = const Color(0xFF10B981));
        canvas.drawCircle(Offset(ctr.dx - off, ctr.dy), dotR,
            Paint()..color = const Color(0xFF4F8BFF));
        continue;
      }

      if (c.type == ControlType.dpadGroup ||
          c.type == ControlType.dpadSteering) {
        final armW = math.min(rect.width, rect.height) * 0.28;
        final armL = math.min(rect.width, rect.height) * 0.78;
        final paint = Paint()..color = color.withValues(alpha: 0.72);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: rect.center, width: armL, height: armW),
            const Radius.circular(1.5),
          ),
          paint,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: rect.center, width: armW, height: armL),
            const Radius.circular(1.5),
          ),
          paint,
        );
        continue;
      }

      if (c.type == ControlType.steeringWheel) {
        final rad = math.min(rect.width, rect.height) * 0.42;
        canvas.drawCircle(
          rect.center,
          rad,
          Paint()
            ..color = color.withValues(alpha: 0.85)
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(2.0, rad * 0.26),
        );
        canvas.drawLine(
          Offset(rect.center.dx - rad * 0.8, rect.center.dy),
          Offset(rect.center.dx + rad * 0.8, rect.center.dy),
          Paint()
            ..color = color.withValues(alpha: 0.65)
            ..strokeWidth = 2.0,
        );
        continue;
      }

      if (c.type == ControlType.joystickLeft ||
          c.type == ControlType.joystickRight ||
          c.type == ControlType.virtualJoystick) {
        final rad = math.min(rect.width, rect.height) * 0.46;
        canvas.drawCircle(
          rect.center,
          rad,
          Paint()..color = color.withValues(alpha: 0.22),
        );
        canvas.drawCircle(
          rect.center,
          rad * 0.5,
          Paint()..color = color.withValues(alpha: 0.85),
        );
        continue;
      }

      final radius = c.appearance.shape == ControlShape.circle ? 99.0 : 3.0;
      final rr = RRect.fromRectAndRadius(rect, Radius.circular(radius));
      canvas.drawRRect(rr, Paint()..color = color.withValues(alpha: 0.24));
      canvas.drawRRect(
        rr,
        Paint()
          ..color = color.withValues(alpha: 0.78)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
    }
  }

  Color _colorFor(ControlDefinition c) {
    switch (c.type) {
      case ControlType.steeringWheel:
      case ControlType.joystickLeft:
      case ControlType.virtualJoystick:
        return accent;
      case ControlType.joystickRight:
        return AppTheme.cyan;
      case ControlType.throttlePedalV:
      case ControlType.throttleSliderH:
        return AppTheme.success;
      case ControlType.brakePedalV:
      case ControlType.brakeSliderH:
        return AppTheme.error;
      case ControlType.centralDashboard:
        return AppTheme.textMuted;
      default:
        return c.appearance.foregroundColor;
    }
  }

  @override
  bool shouldRepaint(_MiniLayoutVectorPainter old) =>
      old.controls != controls || old.accent != accent;
}
