// lib/features/controls/widgets/central_dashboard_widget.dart
// Premier Central F1 25 Racing Cockpit Instrument Cluster.
// Displays live gear, speed, RPM shift lights, throttle/brake telemetry,
// DRS, ERS, lap times, car position, and tyres with large readable typography.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/layout_model.dart';
import '../../../core/models/telemetry_model.dart';
import '../../../core/providers.dart';
import '../../../theme/app_theme.dart';

class CentralDashboardWidget extends ConsumerWidget {
  final ControlDefinition def;
  final TelemetryState telemetry;
  final bool isSelected;
  final bool speedInMph;
  final bool compactMode;

  const CentralDashboardWidget({
    super.key,
    required this.def,
    required this.telemetry,
    this.isSelected = false,
    this.speedInMph = false,
    this.compactMode = false,
  });

  String get _gearStr {
    final g = telemetry.gear;
    if (g == null) return '-';
    if (g == -1) return 'R';
    if (g == 0) return 'N';
    return '$g';
  }

  Color get _gearColor {
    final g = telemetry.gear;
    if (g == null) return Colors.white38;
    if (g == 0) return AppTheme.warning;
    if (g == -1) return AppTheme.error;
    return Colors.white;
  }

  String _formatLapTime(Duration? d) {
    if (d == null) return '--:--.---';
    final m = d.inMinutes.remainder(60).toString();
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    final ms = d.inMilliseconds.remainder(1000).toString().padLeft(3, '0');
    return '$m:$s.$ms';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDemo = ref.watch(demoTelemetryActiveProvider);
    final a = def.appearance;
    final speedVal = telemetry.speed;
    final rpmVal = telemetry.rpm ?? 0.0;
    const maxRpm = 13500.0;
    final rpmFraction = (rpmVal / maxRpm).clamp(0.0, 1.0);

    return Container(
      decoration: BoxDecoration(
        color: a.backgroundColor.withValues(alpha: a.opacity),
        borderRadius: BorderRadius.circular(a.cornerRadius),
        border: Border.all(
          color: isSelected ? Colors.blueAccent : a.borderColor,
          width: isSelected ? 2.5 : a.borderWidth,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.7),
            blurRadius: 14,
            spreadRadius: 2,
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: Column(
        children: [
          // ── Top Row: RPM Shift Lights ──────────────────────────────────────
          _buildShiftLightBar(rpmFraction),

          const SizedBox(height: 4),

          // ── Core Center: Telemetry Gauges ──────────────────────────────────
          Expanded(
            child: Row(
              children: [
                // Left Column: Throttle & Brake Live Bars
                SizedBox(
                  width: 36,
                  child: Row(
                    children: [
                      // Gas
                      Expanded(
                        child: _buildVerticalBar(
                          telemetry.throttle ?? 0.0,
                          AppTheme.throttleColor,
                          'T',
                        ),
                      ),
                      const SizedBox(width: 4),
                      // Brake
                      Expanded(
                        child: _buildVerticalBar(
                          telemetry.brake ?? 0.0,
                          AppTheme.brakeColor,
                          'B',
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 8),

                // Center Column: Gear & Speed readout
                Expanded(
                  flex: 3,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Gear (Prominent)
                      Text(
                        _gearStr,
                        style: TextStyle(
                          color: _gearColor,
                          fontSize: 48,
                          fontWeight: FontWeight.w900,
                          height: 1.0,
                          shadows: [
                            Shadow(
                              color: _gearColor.withValues(alpha: 0.5),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 2),
                      // Speed
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              speedVal != null
                                  ? speedVal.toStringAsFixed(0)
                                  : '--',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 26,
                                fontWeight: FontWeight.w900,
                                fontFamily: 'monospace',
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              speedInMph ? 'MPH' : 'KM/H',
                              style: const TextStyle(
                                color: AppTheme.textMuted,
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // RPM text
                      Text(
                        '${(rpmVal).toStringAsFixed(0)} RPM',
                        style: TextStyle(
                          color: AppTheme.accent.withValues(alpha: 0.8),
                          fontSize: 10,
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      // Interactive Demo Toggle / Status badge
                      GestureDetector(
                        onTap: () {
                          ref.read(demoTelemetryActiveProvider.notifier).state =
                              !isDemo;
                        },
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 5, vertical: 2),
                            decoration: BoxDecoration(
                              color: isDemo
                                  ? Colors.amber.withValues(alpha: 0.25)
                                  : (speedVal == null
                                      ? AppTheme.accent.withValues(alpha: 0.2)
                                      : Colors.transparent),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: isDemo
                                    ? Colors.amber
                                    : (speedVal == null
                                        ? AppTheme.accent
                                        : Colors.transparent),
                                width: 0.8,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  isDemo
                                      ? Icons.pause_circle_filled
                                      : (speedVal == null
                                          ? Icons.bolt
                                          : Icons.check_circle),
                                  size: 9,
                                  color: isDemo
                                      ? Colors.amber
                                      : (speedVal == null
                                          ? AppTheme.accent
                                          : AppTheme.success),
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  isDemo
                                      ? 'DEMO: ON'
                                      : (speedVal == null ? 'TEST' : 'LIVE'),
                                  style: TextStyle(
                                    color: isDemo
                                        ? Colors.amber
                                        : (speedVal == null
                                            ? Colors.white
                                            : AppTheme.textMuted),
                                    fontSize: 8,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.5,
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

                const SizedBox(width: 8),

                // Right Column: Racing Status (DRS, ERS, Lap, Pos)
                Expanded(
                  flex: 3,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: SizedBox(
                      width: 120,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          // DRS & ERS Status Badges
                          Row(
                            children: [
                              Expanded(
                                child: _buildStatusBadge(
                                  'DRS',
                                  telemetry.drsActive ?? false,
                                  const Color(0xFF00E676),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: _buildStatusBadge(
                                  'ERS',
                                  telemetry.ersDeployMode != null &&
                                      telemetry.ersDeployMode! > 0,
                                  const Color(0xFFE040FB),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          // Lap & Pos
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _buildMiniInfo(
                                'LAP',
                                telemetry.currentLap != null
                                    ? (telemetry.totalLaps != null
                                        ? '${telemetry.currentLap}/${telemetry.totalLaps}'
                                        : '${telemetry.currentLap}')
                                    : '--',
                              ),
                              _buildMiniInfo(
                                'POS',
                                telemetry.position != null
                                    ? 'P${telemetry.position}'
                                    : '--',
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          // Lap Times
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('TIME',
                                      style: TextStyle(
                                          color: AppTheme.textMuted,
                                          fontSize: 8)),
                                  Flexible(
                                    child: Text(
                                      _formatLapTime(telemetry.currentLapTime),
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 8,
                                          fontFamily: 'monospace'),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('BEST',
                                      style: TextStyle(
                                          color: AppTheme.textMuted,
                                          fontSize: 8)),
                                  Flexible(
                                    child: Text(
                                      _formatLapTime(telemetry.bestLapTime),
                                      style: const TextStyle(
                                          color: Color(0xFFE040FB),
                                          fontSize: 8,
                                          fontFamily: 'monospace'),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Bottom: Tyres & Connection status ──────────────────────────────
          if (!compactMode) ...[
            const Divider(color: Color(0xFF1E1E26), height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(
                width: 240,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildTyreIndicator('FL', telemetry.tyreTempFL),
                    _buildTyreIndicator('FR', telemetry.tyreTempFR),
                    _buildTyreIndicator('RL', telemetry.tyreTempRL),
                    _buildTyreIndicator('RR', telemetry.tyreTempRR),
                    Row(
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isDemo || telemetry.speed != null
                                ? AppTheme.success
                                : AppTheme.textMuted,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isDemo
                              ? 'DEMO'
                              : (telemetry.speed != null ? 'LIVE' : 'STANDBY'),
                          style: TextStyle(
                            color: isDemo || telemetry.speed != null
                                ? AppTheme.success
                                : AppTheme.textMuted,
                            fontSize: 8,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ── Shift Light LED Bar ────────────────────────────────────────────────────
  Widget _buildShiftLightBar(double fraction) {
    const totalLeds = 15;
    return SizedBox(
      height: 8,
      child: Row(
        children: List.generate(totalLeds, (i) {
          final threshold = (i + 1) / totalLeds;
          final lit = fraction >= threshold;
          Color col;
          if (i < 5) {
            col = const Color(0xFF00E676); // Green
          } else if (i < 10) {
            col = const Color(0xFFFF1744); // Red
          } else {
            col = const Color(0xFF2979FF); // Blue
          }

          return Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 1.0),
              decoration: BoxDecoration(
                color: lit ? col : col.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(2),
                boxShadow: lit
                    ? [
                        BoxShadow(
                            color: col.withValues(alpha: 0.8), blurRadius: 4)
                      ]
                    : null,
              ),
            ),
          );
        }),
      ),
    );
  }

  // ── Mini Vertical Bar (Gas / Brake) ────────────────────────────────────────
  Widget _buildVerticalBar(double val, Color color, String label) {
    return Column(
      children: [
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: Colors.black45,
              borderRadius: BorderRadius.circular(3),
              border: Border.all(color: Colors.white12),
            ),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: FractionallySizedBox(
                heightFactor: val.clamp(0.0, 1.0),
                child: Container(
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style:
              TextStyle(color: color, fontSize: 8, fontWeight: FontWeight.w900),
        ),
      ],
    );
  }

  // ── Status Badge (DRS / ERS) ───────────────────────────────────────────────
  Widget _buildStatusBadge(String title, bool active, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 2),
      decoration: BoxDecoration(
        color: active ? color.withValues(alpha: 0.25) : const Color(0xFF141418),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: active ? color : Colors.white10),
      ),
      child: Center(
        child: Text(
          title,
          style: TextStyle(
            color: active ? color : AppTheme.textMuted,
            fontSize: 9,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.0,
          ),
        ),
      ),
    );
  }

  // ── Mini Info (Lap, Pos) ───────────────────────────────────────────────────
  Widget _buildMiniInfo(String label, String value) {
    return Column(
      children: [
        Text(label,
            style: const TextStyle(
                color: AppTheme.textMuted, fontSize: 7, letterSpacing: 1.0)),
        Text(value,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.bold)),
      ],
    );
  }

  // ── Tyre Temp Indicator ───────────────────────────────────────────────────
  Widget _buildTyreIndicator(String tyre, double? temp) {
    final tempStr = temp != null ? '${temp.toStringAsFixed(0)}°' : '--';
    Color col = AppTheme.textMuted;
    if (temp != null) {
      if (temp > 105) {
        col = AppTheme.error;
      } else if (temp < 80) {
        col = const Color(0xFF2979FF);
      } else {
        col = const Color(0xFF00E676);
      }
    }

    return Row(
      children: [
        Text('$tyre ',
            style: const TextStyle(color: AppTheme.textMuted, fontSize: 8)),
        Text(tempStr,
            style: TextStyle(
                color: col, fontSize: 8, fontWeight: FontWeight.bold)),
      ],
    );
  }
}
