// lib/features/dashboard/dashboard_screen.dart
// Dedicated Digital Racing Instrument Cluster for F1 25.
// Adapts cleanly to both Portrait and Landscape orientations.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/models/app_settings.dart';
import '../../core/models/telemetry_model.dart';
import '../../core/providers.dart';
import '../../network/ws_client.dart';
import '../../theme/app_theme.dart';
import '../qr/qr_scanner_modal.dart';

class FullDashboardScreen extends ConsumerStatefulWidget {
  const FullDashboardScreen({super.key});

  @override
  ConsumerState<FullDashboardScreen> createState() =>
      _FullDashboardScreenState();
}

class _FullDashboardScreenState extends ConsumerState<FullDashboardScreen> {
  @override
  void initState() {
    super.initState();
    _applyOrientation();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _applyOrientation();
  }

  void _applyOrientation() {
    final settings = ref.read(settingsProvider);
    switch (settings.telemetryOrientation) {
      case 'portrait':
        SystemChrome.setPreferredOrientations([
          DeviceOrientation.portraitUp,
          DeviceOrientation.portraitDown,
        ]);
        SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
        break;
      case 'landscape':
        SystemChrome.setPreferredOrientations([
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ]);
        SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
        break;
      case 'auto':
      default:
        SystemChrome.setPreferredOrientations([
          DeviceOrientation.portraitUp,
          DeviceOrientation.portraitDown,
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ]);
        SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
        break;
    }
  }

  String _formatLap(Duration? d) {
    if (d == null) return '--:--.---';
    final m = d.inMinutes.remainder(60).toString();
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    final ms = d.inMilliseconds.remainder(1000).toString().padLeft(3, '0');
    return '$m:$s.$ms';
  }

  String _formatSessionType(int? st) {
    if (st == null) return 'PRACTICE';
    switch (st) {
      case 0:
        return 'UNKNOWN';
      case 1:
      case 2:
      case 3:
      case 4:
        return 'PRACTICE';
      case 5:
      case 6:
      case 7:
      case 8:
      case 9:
        return 'QUALIFYING';
      case 10:
      case 11:
        return 'RACE';
      case 12:
      case 13:
        return 'TIME TRIAL';
      default:
        return 'SESSION';
    }
  }

  @override
  Widget build(BuildContext context) {
    final telemetry = ref.watch(telemetryProvider);
    final settings = ref.watch(settingsProvider);
    final connState = ref.watch(wsClientProvider);
    final isDemo = ref.watch(demoTelemetryActiveProvider);

    final speedVal = telemetry.speed;
    final gearVal = telemetry.gear;
    final rpmVal = telemetry.rpm ?? 0.0;
    const maxRpm = 13500.0;
    final rpmFrac = (rpmVal / maxRpm).clamp(0.0, 1.0);

    String gearStr = '-';
    if (gearVal == null) {
      gearStr = '-';
    } else if (gearVal == -1) {
      gearStr = 'R';
    } else if (gearVal == 0) {
      gearStr = 'N';
    } else {
      gearStr = '$gearVal';
    }

    final isPortrait =
        MediaQuery.of(context).orientation == Orientation.portrait;
    final accent = Theme.of(context).colorScheme.primary;

    return Scaffold(
      backgroundColor: const Color(0xFF07070A),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 8.0),
          child: Column(
            children: [
              // ── Top Navigation & Status Bar ──────────────────────────────
              _buildHeaderBar(connState, isDemo, telemetry, accent),
              const SizedBox(height: 6),

              // ── Shift Light LED Bar ────────────────────────────────────────
              _buildShiftLights(rpmFrac),
              const SizedBox(height: 8),

              // ── Adaptive Telemetry Body ────────────────────────────────────
              Expanded(
                child: isPortrait
                    ? _buildPortraitLayout(
                        telemetry,
                        settings,
                        gearStr,
                        speedVal,
                        rpmVal,
                        rpmFrac,
                        accent,
                      )
                    : _buildLandscapeLayout(
                        telemetry,
                        settings,
                        gearStr,
                        speedVal,
                        rpmVal,
                        rpmFrac,
                        accent,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Header Bar ──────────────────────────────────────────────────────────────
  Widget _buildHeaderBar(
    WsClientState connState,
    bool isDemo,
    TelemetryState telemetry,
    Color accent,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 420;
        return Row(
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_back, color: AppTheme.textMuted),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              onPressed: () {
                if (context.mounted) {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('/home');
                  }
                }
              },
              tooltip: 'Back',
            ),
            IconButton(
              icon: Icon(Icons.sports_esports, color: accent),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              onPressed: () async {
                // Lock to landscape when entering gameplay drive
                await SystemChrome.setPreferredOrientations([
                  DeviceOrientation.landscapeLeft,
                  DeviceOrientation.landscapeRight,
                ]);
                await SystemChrome.setEnabledSystemUIMode(
                    SystemUiMode.immersiveSticky);
                if (context.mounted) {
                  context.go('/drive');
                }
              },
              tooltip: 'Drive Controller',
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                isCompact ? 'F1 TELEMETRY' : 'F1 25 TELEMETRY',
                style: TextStyle(
                  color: accent,
                  fontSize: isCompact ? 11 : 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: isCompact ? 1.0 : 1.6,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 6),
            // Test Demo Button
            InkWell(
              onTap: () {
                final nextDemo = !isDemo;
                ref.read(demoTelemetryActiveProvider.notifier).state = nextDemo;
                ref.read(wsClientProvider.notifier).toggleHubDemo(nextDemo);
              },
              borderRadius: BorderRadius.circular(6),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
                decoration: BoxDecoration(
                  color: isDemo
                      ? Colors.amber.withValues(alpha: 0.25)
                      : AppTheme.surfaceCard,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: isDemo ? Colors.amber : AppTheme.border,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isDemo ? Icons.pause_circle : Icons.bolt,
                      size: 12,
                      color: isDemo ? Colors.amber : AppTheme.cyan,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      isDemo ? 'DEMO' : 'TEST',
                      style: TextStyle(
                        color: isDemo ? Colors.amber : Colors.white70,
                        fontSize: 9.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (!isCompact) ...[
              const SizedBox(width: 6),
              _buildFlagBadge(_formatSessionType(telemetry.sessionType)),
            ],
            const SizedBox(width: 6),
            // Connection indicator badge
            InkWell(
              onTap: () => context.go('/settings'),
              borderRadius: BorderRadius.circular(6),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 3.5),
                decoration: BoxDecoration(
                  color: connState.isConnected
                      ? AppTheme.success.withValues(alpha: 0.15)
                      : AppTheme.error.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: connState.isConnected
                        ? AppTheme.success.withValues(alpha: 0.5)
                        : AppTheme.error.withValues(alpha: 0.5),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: connState.isConnected
                            ? AppTheme.success
                            : AppTheme.error,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      connState.isConnected
                          ? '${connState.latencyMs}ms'
                          : 'OFFLINE',
                      style: TextStyle(
                        color: connState.isConnected
                            ? AppTheme.success
                            : AppTheme.error,
                        fontSize: 9.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // ── Internet Mode / Connection Section ─────────────────────────────────────
  Widget _buildInternetModeSection(
    WsClientState connState,
    AppSettings settings,
    Color accent,
  ) {
    final isLocal = settings.pcAddress.startsWith('192.168.') ||
        settings.pcAddress.startsWith('10.') ||
        settings.pcAddress == '127.0.0.1';
    final modeLabel = isLocal ? 'LOCAL WI-FI (LAN)' : 'INTERNET MODE (WAN)';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF0F0F18),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: connState.isConnected
              ? AppTheme.success.withValues(alpha: 0.4)
              : const Color(0xFF222232),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.public,
                size: 16,
                color:
                    connState.isConnected ? AppTheme.cyan : AppTheme.textMuted,
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'INTERNET & NETWORK MODE',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                decoration: BoxDecoration(
                  color: connState.isConnected
                      ? AppTheme.success.withValues(alpha: 0.18)
                      : AppTheme.warning.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                    color: connState.isConnected
                        ? AppTheme.success.withValues(alpha: 0.6)
                        : AppTheme.warning.withValues(alpha: 0.6),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: connState.isConnected
                            ? AppTheme.success
                            : AppTheme.warning,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      connState.isConnected
                          ? 'CONNECTED (${connState.latencyMs}ms)'
                          : 'OFFLINE',
                      style: TextStyle(
                        color: connState.isConnected
                            ? AppTheme.success
                            : AppTheme.warning,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Connection details with responsive wrapping
          Wrap(
            spacing: 12,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Target Host: ',
                      style: TextStyle(color: AppTheme.textMuted, fontSize: 10),
                    ),
                    Text(
                      '${settings.pcAddress}:${settings.port}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Active Mode: ',
                      style: TextStyle(color: AppTheme.textMuted, fontSize: 10),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: AppTheme.cyan.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: Text(
                        modeLabel,
                        style: const TextStyle(
                          color: AppTheme.cyan,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Responsive Controls: Connect/Disconnect, QR Scan, Settings
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 32,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: connState.isConnected
                          ? AppTheme.error.withValues(alpha: 0.25)
                          : AppTheme.cyan.withValues(alpha: 0.25),
                      foregroundColor: connState.isConnected
                          ? AppTheme.error
                          : AppTheme.cyan,
                      side: BorderSide(
                        color: connState.isConnected
                            ? AppTheme.error
                            : AppTheme.cyan,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                      elevation: 0,
                    ),
                    icon: Icon(
                      connState.isConnected ? Icons.link_off : Icons.link,
                      size: 13,
                    ),
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        connState.isConnected ? 'DISCONNECT' : 'CONNECT HUB',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    onPressed: () {
                      if (connState.isConnected) {
                        ref.read(wsClientProvider.notifier).disconnect();
                      } else {
                        ref.read(wsClientProvider.notifier).connect(settings);
                      }
                    },
                  ),
                ),
              ),
              const SizedBox(width: 6),
              SizedBox(
                height: 32,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white70,
                    side: const BorderSide(color: AppTheme.border),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  icon: const Icon(Icons.qr_code_scanner, size: 13),
                  label: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'QR PAIR',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  onPressed: () => QrScannerModal.show(context),
                ),
              ),
              const SizedBox(width: 6),
              SizedBox(
                height: 32,
                child: Tooltip(
                  message: 'F1 25 Setup Guide',
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.cyan,
                      side: BorderSide(
                          color: AppTheme.cyan.withValues(alpha: 0.5)),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    onPressed: () => _showF1SetupGuide(context),
                    child: const Icon(Icons.help_outline, size: 14),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              SizedBox(
                height: 32,
                child: Tooltip(
                  message: 'Network Settings',
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white70,
                      side: const BorderSide(color: AppTheme.border),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    onPressed: () => context.go('/settings'),
                    child: const Icon(Icons.settings, size: 14),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showF1SetupGuide(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF141622),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppTheme.border),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppTheme.cyan.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.sports_esports,
                  color: AppTheme.cyan, size: 20),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'F1 25 UDP TELEMETRY SETUP',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.0,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'To view live speed, RPM, gears, tyre temps, and lap delta on this dashboard:',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
              ),
              const SizedBox(height: 12),
              _buildGuideStep('1',
                  'In F1 25, go to: Game Options > Settings > Telemetry Settings'),
              _buildGuideStep('2', 'Set UDP Telemetry: ON'),
              _buildGuideStep(
                  '3', 'Set UDP IP Address: 127.0.0.1 (or your PC IP)'),
              _buildGuideStep('4', 'Set UDP Port: 20777'),
              _buildGuideStep('5', 'Set UDP Send Rate: 60 Hz'),
              _buildGuideStep('6', 'Set UDP Format: 2024 or 2025'),
              _buildGuideStep(
                  '7', 'Start ApexDrive Hub on your PC (ApexDrive.exe)'),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border:
                      Border.all(color: Colors.amber.withValues(alpha: 0.4)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.amber, size: 16),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Want to test immediately without running the game? Tap TEST/DEMO at the top right!',
                        style: TextStyle(
                            color: Colors.amber,
                            fontSize: 11,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('GOT IT',
                style: TextStyle(
                    color: AppTheme.cyan, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildGuideStep(String num, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 20,
            height: 20,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppTheme.surfaceCard,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.cyan.withValues(alpha: 0.6)),
            ),
            child: Text(num,
                style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.cyan)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text,
                style: const TextStyle(
                    fontSize: 11.5, color: Colors.white, height: 1.3)),
          ),
        ],
      ),
    );
  }

  // ── Portrait Layout (Vertical Cockpit Cluster) ─────────────────────────────
  Widget _buildPortraitLayout(
    TelemetryState telemetry,
    AppSettings settings,
    String gearStr,
    double? speedVal,
    double rpmVal,
    double rpmFrac,
    Color accent,
  ) {
    final connState = ref.watch(wsClientProvider);

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        children: [
          // 1. Central Speed & Gear LCD
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 20),
            decoration: BoxDecoration(
              color: const Color(0xFF0F0F16),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF222230)),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withValues(alpha: 0.5), blurRadius: 12),
              ],
            ),
            child: Column(
              children: [
                // DRS status pill
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
                  decoration: BoxDecoration(
                    color: telemetry.drsEngaged
                        ? const Color(0xFF00E676).withValues(alpha: 0.25)
                        : (telemetry.drsAvailable
                            ? const Color(0xFFFFD600).withValues(alpha: 0.25)
                            : Colors.white10),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    telemetry.drsEngaged
                        ? 'DRS ACTIVE'
                        : telemetry.drsAvailable
                            ? 'DRS AVAILABLE'
                            : 'DRS OFF',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: telemetry.drsEngaged
                          ? const Color(0xFF00E676)
                          : telemetry.drsAvailable
                              ? const Color(0xFFFFD600)
                              : Colors.white38,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                // Gear Display
                Text(
                  gearStr,
                  style: TextStyle(
                    color: gearStr == 'N'
                        ? AppTheme.warning
                        : gearStr == 'R'
                            ? AppTheme.error
                            : Colors.white,
                    fontSize: 96,
                    fontWeight: FontWeight.w900,
                    height: 0.95,
                  ),
                ),
                // Speed Display
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      speedVal != null ? speedVal.toStringAsFixed(0) : '--',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 48,
                        fontWeight: FontWeight.w900,
                        fontFamily: 'monospace',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      settings.speedInMph ? 'MPH' : 'KM/H',
                      style: const TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 2.0,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${rpmVal.toStringAsFixed(0)} RPM',
                  style: TextStyle(
                    color: accent,
                    fontSize: 14,
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 2. Internet & Network Mode Status Section
          _buildInternetModeSection(connState, settings, accent),
          const SizedBox(height: 12),

          // 3. Dual Horizontal Throttle & Brake Pedals
          Row(
            children: [
              Expanded(
                child: _buildHorizontalPedal(
                  'THROTTLE',
                  telemetry.throttle ?? 0.0,
                  AppTheme.throttleColor,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildHorizontalPedal(
                  'BRAKE',
                  telemetry.brake ?? 0.0,
                  AppTheme.brakeColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 4. Race Stats Row (Position, Lap, ERS, Fuel)
          Row(
            children: [
              Expanded(
                child: _buildCard(
                  'POSITION',
                  telemetry.position != null ? 'P${telemetry.position}' : '--',
                  const Color(0xFF00E5FF),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildCard(
                  'LAP',
                  telemetry.currentLap != null
                      ? (telemetry.totalLaps != null
                          ? '${telemetry.currentLap}/${telemetry.totalLaps}'
                          : '${telemetry.currentLap}')
                      : '--',
                  Colors.white,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildCard(
                  'BATTERY',
                  telemetry.ersStoreEnergy != null
                      ? '${(telemetry.ersStoreEnergy! / 40000).toInt()}%'
                      : '--',
                  const Color(0xFFE040FB),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildCard(
                  'FUEL',
                  telemetry.fuelRemainingLaps != null
                      ? '${telemetry.fuelRemainingLaps! >= 0 ? '+' : ''}${telemetry.fuelRemainingLaps!.toStringAsFixed(1)}L'
                      : '--',
                  AppTheme.warning,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 5. Lap Times Table
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF0F0F16),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF20202C)),
            ),
            child: Column(
              children: [
                _buildLapRow('CURRENT LAP',
                    _formatLap(telemetry.currentLapTime), Colors.white),
                const SizedBox(height: 6),
                _buildLapRow('LAST LAP', _formatLap(telemetry.lastLapTime),
                    AppTheme.textSecondary),
                const SizedBox(height: 6),
                _buildLapRow('BEST LAP', _formatLap(telemetry.bestLapTime),
                    const Color(0xFFE040FB)),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 6. Tyres 2x2 Grid
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF0F0F16),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF20202C)),
            ),
            child: Column(
              children: [
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.tire_repair,
                        size: 14, color: AppTheme.textMuted),
                    SizedBox(width: 6),
                    Text(
                      'TYRE TEMPERATURES',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textMuted,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                        child:
                            _buildTyreCard('FRONT LEFT', telemetry.tyreTempFL)),
                    const SizedBox(width: 8),
                    Expanded(
                        child: _buildTyreCard(
                            'FRONT RIGHT', telemetry.tyreTempFR)),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                        child:
                            _buildTyreCard('REAR LEFT', telemetry.tyreTempRL)),
                    const SizedBox(width: 8),
                    Expanded(
                        child:
                            _buildTyreCard('REAR RIGHT', telemetry.tyreTempRR)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  // ── Landscape Layout (Horizontal Racing Cluster) ───────────────────────────
  Widget _buildLandscapeLayout(
    TelemetryState telemetry,
    dynamic settings,
    String gearStr,
    double? speedVal,
    double rpmVal,
    double rpmFrac,
    Color accent,
  ) {
    return Row(
      children: [
        // Left Column: Pedals & Fuel/Energy
        Expanded(
          flex: 2,
          child: Column(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Expanded(
                      child: _buildTelemetryBar(
                        'GAS',
                        telemetry.throttle ?? 0.0,
                        AppTheme.throttleColor,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _buildTelemetryBar(
                        'BRK',
                        telemetry.brake ?? 0.0,
                        AppTheme.brakeColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              _buildCard(
                'ERS BATTERY',
                telemetry.ersStoreEnergy != null
                    ? '${(telemetry.ersStoreEnergy! / 40000).toInt()}%'
                    : '--',
                const Color(0xFFE040FB),
              ),
              const SizedBox(height: 6),
              _buildCard(
                'FUEL REMAINING',
                telemetry.fuelRemainingLaps != null
                    ? '${telemetry.fuelRemainingLaps! >= 0 ? '+' : ''}${telemetry.fuelRemainingLaps!.toStringAsFixed(2)} L'
                    : '--',
                AppTheme.warning,
              ),
            ],
          ),
        ),

        const SizedBox(width: 12),

        // Center Column: Gear & Speed readout
        Expanded(
          flex: 3,
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF0F0F14),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF22222C)),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withValues(alpha: 0.6), blurRadius: 16),
              ],
            ),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        gearStr,
                        style: TextStyle(
                          color: gearStr == 'N'
                              ? AppTheme.warning
                              : gearStr == 'R'
                                  ? AppTheme.error
                                  : Colors.white,
                          fontSize: 88,
                          fontWeight: FontWeight.w900,
                          height: 0.95,
                          shadows: [
                            Shadow(
                              color: accent.withValues(alpha: 0.6),
                              blurRadius: 20,
                            ),
                          ],
                        ),
                      ),
                      Row(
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
                              fontSize: 42,
                              fontWeight: FontWeight.w900,
                              fontFamily: 'monospace',
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            settings.speedInMph ? 'MPH' : 'KM/H',
                            style: const TextStyle(
                              color: AppTheme.textMuted,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 2.0,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        '${rpmVal.toStringAsFixed(0)} RPM',
                        style: TextStyle(
                          color: accent,
                          fontSize: 13,
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),

        const SizedBox(width: 12),

        // Right Column: Lap times & Tyres
        Expanded(
          flex: 3,
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _buildCard(
                      'POSITION',
                      telemetry.position != null
                          ? 'P${telemetry.position}'
                          : '--',
                      const Color(0xFF00E5FF),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _buildCard(
                      'LAP',
                      telemetry.currentLap != null
                          ? (telemetry.totalLaps != null
                              ? '${telemetry.currentLap}/${telemetry.totalLaps}'
                              : '${telemetry.currentLap}')
                          : '--',
                      Colors.white,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              _buildLapRow('CURRENT', _formatLap(telemetry.currentLapTime),
                  Colors.white),
              const SizedBox(height: 4),
              _buildLapRow('LAST', _formatLap(telemetry.lastLapTime),
                  AppTheme.textSecondary),
              const SizedBox(height: 4),
              _buildLapRow('BEST', _formatLap(telemetry.bestLapTime),
                  const Color(0xFFE040FB)),
              const SizedBox(height: 8),
              // Tyres 2x2 grid
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F0F14),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFF1E1E26)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _buildTyreBadge('FL', telemetry.tyreTempFL),
                            _buildTyreBadge('RL', telemetry.tyreTempRL),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _buildTyreBadge('FR', telemetry.tyreTempFR),
                            _buildTyreBadge('RR', telemetry.tyreTempRR),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── Shift lights bar ────────────────────────────────────────────────────────
  Widget _buildShiftLights(double fraction) {
    const total = 16;
    return SizedBox(
      height: 12,
      child: Row(
        children: List.generate(total, (i) {
          final threshold = (i + 1) / total;
          final lit = fraction >= threshold;
          Color col;
          if (i < 5) {
            col = const Color(0xFF00E676);
          } else if (i < 11) {
            col = const Color(0xFFFF1744);
          } else {
            col = const Color(0xFF2979FF);
          }

          return Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 1.5),
              decoration: BoxDecoration(
                color: lit ? col : col.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(3),
                boxShadow: lit
                    ? [
                        BoxShadow(
                            color: col.withValues(alpha: 0.9), blurRadius: 6)
                      ]
                    : null,
              ),
            ),
          );
        }),
      ),
    );
  }

  // ── Vertical bar for landscape ──────────────────────────────────────────────
  Widget _buildTelemetryBar(String label, double val, Color col) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0F0F14),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFF1E1E26)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              label,
              style: TextStyle(
                color: col,
                fontSize: 10,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Stack(
                alignment: Alignment.bottomCenter,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF14141E),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  FractionallySizedBox(
                    heightFactor: val.clamp(0.0, 1.0),
                    child: Container(
                      decoration: BoxDecoration(
                        color: col,
                        borderRadius: BorderRadius.circular(4),
                        boxShadow: [
                          BoxShadow(
                              color: col.withValues(alpha: 0.5), blurRadius: 6),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              '${(val * 100).toInt()}%',
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 9,
                fontWeight: FontWeight.bold,
                fontFamily: 'monospace',
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Horizontal bar for portrait ────────────────────────────────────────────
  Widget _buildHorizontalPedal(String label, double val, Color col) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF0F0F16),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF20202C)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: col,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                ),
              ),
              Text(
                '${(val * 100).toInt()}%',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: val.clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: const Color(0xFF1E1E26),
              valueColor: AlwaysStoppedAnimation(col),
            ),
          ),
        ],
      ),
    );
  }

  // ── Stat Card ──────────────────────────────────────────────────────────────
  Widget _buildCard(String label, String val, Color col) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF0F0F14),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFF1E1E26)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: AppTheme.textMuted, fontSize: 8),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              val,
              style: TextStyle(
                color: col,
                fontSize: 12,
                fontWeight: FontWeight.bold,
                fontFamily: 'monospace',
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Lap row ────────────────────────────────────────────────────────────────
  Widget _buildLapRow(String label, String time, Color col) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF0F0F14),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(color: AppTheme.textMuted, fontSize: 8)),
          Text(
            time,
            style: TextStyle(
              color: col,
              fontSize: 11,
              fontFamily: 'monospace',
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // ── Tyre badge (compact) ───────────────────────────────────────────────────
  Widget _buildTyreBadge(String pos, double? temp) {
    final str = temp != null ? '${temp.toStringAsFixed(0)}°' : '--°';
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('$pos ',
            style: const TextStyle(color: AppTheme.textMuted, fontSize: 9)),
        Text(
          str,
          style: TextStyle(
            color: temp != null ? const Color(0xFF00E676) : AppTheme.textMuted,
            fontSize: 10,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  // ── Tyre Card (portrait) ───────────────────────────────────────────────────
  Widget _buildTyreCard(String label, double? temp) {
    final Color tempCol;
    final String valStr;
    if (temp == null) {
      tempCol = AppTheme.textMuted;
      valStr = '--°C';
    } else {
      valStr = '${temp.toStringAsFixed(0)}°C';
      if (temp < 70) {
        tempCol = const Color(0xFF2979FF); // Cold (Blue)
      } else if (temp <= 105) {
        tempCol = const Color(0xFF00E676); // Optimum (Green)
      } else {
        tempCol = const Color(0xFFFF1744); // Overheating (Red)
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFF14141E),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: tempCol.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: AppTheme.textMuted,
                fontSize: 8.5,
                fontWeight: FontWeight.bold,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            valStr,
            style: TextStyle(
              color: tempCol,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              fontFamily: 'monospace',
            ),
          ),
        ],
      ),
    );
  }

  // ── Session flag badge ─────────────────────────────────────────────────────
  Widget _buildFlagBadge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFF00E676).withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: const Color(0xFF00E676)),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Color(0xFF00E676),
          fontSize: 9,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}
