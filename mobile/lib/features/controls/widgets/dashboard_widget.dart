// lib/features/controls/widgets/dashboard_widget.dart
// Dashboard display elements: gauges, gear display, shift light, etc.

import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/models/layout_model.dart';
import '../../../core/models/control_type.dart';
import '../../../core/models/telemetry_model.dart';
import '../../../theme/app_theme.dart';

class DashboardWidget extends StatelessWidget {
  final ControlDefinition def;
  final TelemetryState telemetry;
  final bool isSelected;
  final bool speedInMph;

  const DashboardWidget({
    super.key,
    required this.def,
    required this.telemetry,
    this.isSelected = false,
    this.speedInMph = false,
  });

  @override
  Widget build(BuildContext context) {
    final a = def.appearance;
    return Opacity(
      opacity: a.opacity,
      child: Container(
        decoration: BoxDecoration(
          color: a.backgroundColor,
          borderRadius: BorderRadius.circular(a.cornerRadius),
          border: Border.all(
            color: isSelected ? Colors.blueAccent : a.borderColor,
            width: isSelected ? 2.5 : a.borderWidth,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(a.cornerRadius - 1),
          child: _buildContent(context),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    switch (def.type) {
      case ControlType.speedGauge:
        return _SpeedGauge(
          speed: telemetry.speed,
          fg: def.appearance.foregroundColor,
          bg: def.appearance.backgroundColor,
          label: speedInMph ? 'MPH' : 'KPH',
        );
      case ControlType.rpmGauge:
        return _RpmGauge(
          rpm: telemetry.rpm,
          fg: def.appearance.foregroundColor,
          bg: def.appearance.backgroundColor,
        );
      case ControlType.gearDisplay:
        return _GearDisplay(
          gear: telemetry.gear,
          fg: def.appearance.foregroundColor,
          bg: def.appearance.backgroundColor,
        );
      case ControlType.shiftLight:
        return _ShiftLight(rpm: telemetry.rpm);
      case ControlType.throttleBar:
        return _SimpleBar(
          value: telemetry.throttle ?? 0,
          color: AppTheme.throttleColor,
          label: 'GAS',
          fg: def.appearance.foregroundColor,
        );
      case ControlType.brakeBar:
        return _SimpleBar(
          value: telemetry.brake ?? 0,
          color: AppTheme.brakeColor,
          label: 'BRK',
          fg: def.appearance.foregroundColor,
        );
      case ControlType.lapTimer:
        return _LapTimer(
          current: telemetry.currentLapTime,
          best: telemetry.bestLapTime,
          fg: def.appearance.foregroundColor,
        );
      case ControlType.lapCard:
        return _InfoCard(
          label: 'LAP',
          value: telemetry.currentLap?.toString() ?? '--',
          fg: def.appearance.foregroundColor,
        );
      case ControlType.positionCard:
        return _InfoCard(
          label: 'POS',
          value: telemetry.position?.toString() ?? '--',
          fg: def.appearance.foregroundColor,
        );
      case ControlType.connectionStatus:
        return _ConnectionStatus(fg: def.appearance.foregroundColor);
      case ControlType.steeringIndicator:
        return _SteeringBar(
          steer: telemetry.steering ?? 0,
          fg: def.appearance.foregroundColor,
        );
      case ControlType.customLabel:
        return Center(
          child: Text(
            def.appearance.label ?? 'Label',
            style: TextStyle(
              color: def.appearance.foregroundColor,
              fontSize: def.appearance.fontSize,
              fontWeight: FontWeight.w700,
            ),
          ),
        );
      default:
        return Center(
          child: Text(
            def.type.displayName,
            style: TextStyle(
              color: def.appearance.foregroundColor,
              fontSize: 10,
            ),
            textAlign: TextAlign.center,
          ),
        );
    }
  }
}

// ── Gauge widgets ──────────────────────────────────────────────────────────────

class _SpeedGauge extends StatelessWidget {
  final double? speed;
  final Color fg, bg;
  final String label;
  const _SpeedGauge(
      {this.speed, required this.fg, required this.bg, required this.label});

  @override
  Widget build(BuildContext context) => Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            speed != null ? speed!.toStringAsFixed(0) : '--',
            style:
                TextStyle(color: fg, fontSize: 32, fontWeight: FontWeight.w900),
          ),
          Text(label,
              style: TextStyle(
                  color: fg.withValues(alpha: 0.6),
                  fontSize: 11,
                  letterSpacing: 2)),
        ],
      );
}

class _RpmGauge extends StatelessWidget {
  final double? rpm;
  final Color fg, bg;
  const _RpmGauge({this.rpm, required this.fg, required this.bg});

  @override
  Widget build(BuildContext context) {
    const maxRpm = 12000.0;
    final fraction = rpm != null ? (rpm! / maxRpm).clamp(0.0, 1.0) : 0.0;
    Color barColor;
    if (fraction < 0.75) {
      barColor = AppTheme.rpmNormal;
    } else if (fraction < 0.92) {
      barColor = AppTheme.rpmWarning;
    } else {
      barColor = AppTheme.rpmDanger;
    }

    return LayoutBuilder(
        builder: (ctx, c) => CustomPaint(
              size: Size(c.maxWidth, c.maxHeight),
              painter: _ArcGaugePainter(
                fraction: fraction,
                color: barColor,
                bg: bg,
                label:
                    rpm != null ? '${(rpm! / 1000).toStringAsFixed(1)}k' : '--',
                sublabel: 'RPM',
                fg: fg,
              ),
            ));
  }
}

class _ArcGaugePainter extends CustomPainter {
  final double fraction;
  final Color color, bg, fg;
  final String label, sublabel;

  _ArcGaugePainter({
    required this.fraction,
    required this.color,
    required this.bg,
    required this.label,
    required this.sublabel,
    required this.fg,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2, cy = size.height * 0.58;
    final r = math.min(cx, cy) * 0.85;
    const startAngle = math.pi * 0.75;
    const sweepMax = math.pi * 1.5;

    // Background arc
    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, cy), radius: r),
      startAngle,
      sweepMax,
      false,
      Paint()
        ..color = AppTheme.border
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.14
        ..strokeCap = StrokeCap.round,
    );
    // Value arc
    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, cy), radius: r),
      startAngle,
      sweepMax * fraction,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.14
        ..strokeCap = StrokeCap.round,
    );

    // Labels via TextPainter
    final tp = TextPainter(textDirection: TextDirection.ltr);
    tp.text = TextSpan(
        text: label,
        style: TextStyle(
            color: fg, fontSize: r * 0.36, fontWeight: FontWeight.w900));
    tp.layout();
    tp.paint(canvas, Offset(cx - tp.width / 2, cy - tp.height / 2 - r * 0.04));

    tp.text = TextSpan(
        text: sublabel,
        style: TextStyle(
            color: fg.withAlpha(160), fontSize: r * 0.18, letterSpacing: 1.5));
    tp.layout();
    tp.paint(canvas, Offset(cx - tp.width / 2, cy + r * 0.15));
  }

  @override
  bool shouldRepaint(_ArcGaugePainter old) => old.fraction != fraction;
}

class _GearDisplay extends StatelessWidget {
  final int? gear;
  final Color fg, bg;
  const _GearDisplay({this.gear, required this.fg, required this.bg});

  String get _gearStr {
    if (gear == null) return '-';
    if (gear == -1) return 'R';
    if (gear == 0) return 'N';
    return '$gear';
  }

  @override
  Widget build(BuildContext context) => Center(
        child: Text(
          _gearStr,
          style: TextStyle(
            color: fg,
            fontSize: 48,
            fontWeight: FontWeight.w900,
            letterSpacing: -2,
          ),
        ),
      );
}

class _ShiftLight extends StatelessWidget {
  final double? rpm;
  const _ShiftLight({this.rpm});

  @override
  Widget build(BuildContext context) {
    final fraction = rpm != null ? (rpm! / 12000).clamp(0.0, 1.0) : 0.0;
    return LayoutBuilder(builder: (ctx, c) {
      const n = 10;
      return Row(
        children: List.generate(n, (i) {
          final threshold = (i + 1) / n;
          final lit = fraction >= threshold;
          Color col;
          if (i < 3) {
            col = AppTheme.rpmNormal;
          } else if (i < 7) {
            col = AppTheme.rpmWarning;
          } else {
            col = AppTheme.rpmDanger;
          }
          return Expanded(
            child: Container(
              margin: const EdgeInsets.all(1.5),
              decoration: BoxDecoration(
                color: lit ? col : col.withValues(alpha: 0.15),
                shape: BoxShape.circle,
                boxShadow: lit
                    ? [
                        BoxShadow(
                            color: col.withValues(alpha: 0.6), blurRadius: 6)
                      ]
                    : null,
              ),
            ),
          );
        }),
      );
    });
  }
}

class _SimpleBar extends StatelessWidget {
  final double value;
  final Color color;
  final String label;
  final Color fg;
  const _SimpleBar(
      {required this.value,
      required this.color,
      required this.label,
      required this.fg});

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: FractionallySizedBox(
                heightFactor: value,
                child: Container(color: color),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text(label,
                style: TextStyle(
                    color: fg,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5)),
          ),
        ],
      );
}

class _LapTimer extends StatelessWidget {
  final Duration? current, best;
  final Color fg;
  const _LapTimer({this.current, this.best, required this.fg});

  String _fmt(Duration? d) {
    if (d == null) return '--:--.---';
    final m = d.inMinutes.remainder(60).toString().padLeft(1, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    final ms = d.inMilliseconds.remainder(1000).toString().padLeft(3, '0');
    return '$m:$s.$ms';
  }

  @override
  Widget build(BuildContext context) => Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(_fmt(current),
              style: TextStyle(
                  color: fg,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  fontFamily: 'monospace')),
          const SizedBox(height: 4),
          Text('BEST ${_fmt(best)}',
              style: TextStyle(
                  color: fg.withValues(alpha: 0.5),
                  fontSize: 9,
                  letterSpacing: 1.5)),
        ],
      );
}

class _InfoCard extends StatelessWidget {
  final String label, value;
  final Color fg;
  const _InfoCard({required this.label, required this.value, required this.fg});

  @override
  Widget build(BuildContext context) => Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(value,
              style: TextStyle(
                  color: fg, fontSize: 28, fontWeight: FontWeight.w900)),
          Text(label,
              style: TextStyle(
                  color: fg.withValues(alpha: 0.5),
                  fontSize: 9,
                  letterSpacing: 2.5)),
        ],
      );
}

class _ConnectionStatus extends StatelessWidget {
  final Color fg;
  const _ConnectionStatus({required this.fg});

  @override
  Widget build(BuildContext context) => const Center(
        child: Icon(Icons.wifi, color: AppTheme.success, size: 24),
      );
}

class _SteeringBar extends StatelessWidget {
  final double steer;
  final Color fg;
  const _SteeringBar({required this.steer, required this.fg});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (ctx, c) {
          final half = c.maxWidth / 2;
          final pos = half + steer * half;
          return CustomPaint(
            painter: _SteerBarPainter(pos: pos, width: c.maxWidth, fg: fg),
          );
        },
      );
}

class _SteerBarPainter extends CustomPainter {
  final double pos, width;
  final Color fg;
  _SteerBarPainter({required this.pos, required this.width, required this.fg});

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    canvas.drawRect(
      Rect.fromLTWH(0, cy - 3, width, 6),
      Paint()..color = AppTheme.border,
    );
    const markerW = 12.0;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(pos, cy), width: markerW, height: 14),
        const Radius.circular(3),
      ),
      Paint()..color = AppTheme.steerColor,
    );
  }

  @override
  bool shouldRepaint(_SteerBarPainter old) => old.pos != pos;
}
