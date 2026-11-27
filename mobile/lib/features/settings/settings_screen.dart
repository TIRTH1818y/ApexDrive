// lib/features/settings/settings_screen.dart
// Clean, beginner-friendly Settings organized into General, Connection, Controller, and Help.

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sensors_plus/sensors_plus.dart';
import '../../core/models/app_settings.dart';
import '../../core/models/game_profile.dart';
import '../../core/providers.dart';
import '../../core/services/gyro_steering_processor.dart';
import '../../network/ws_client.dart';
import '../../theme/app_theme.dart';
import '../qr/qr_scanner_modal.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  final int initialTab;
  const SettingsScreen({super.key, this.initialTab = 0});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;

  @override
  void initState() {
    super.initState();
    final startIdx = widget.initialTab.clamp(0, 3);
    _tabs = TabController(length: 4, initialIndex: startIdx, vsync: this);
    _applyOrientation();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _applyOrientation();
  }

  void _applyOrientation() {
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
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final accent = Theme.of(context).colorScheme.primary;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.surface,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Back to Home',
          onPressed: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else {
              context.go('/home');
            }
          },
        ),
        title: const Text('Settings'),
        actions: [
          TextButton.icon(
            onPressed: () async {
              try {
                await Future.wait([
                  SystemChrome.setPreferredOrientations([
                    DeviceOrientation.landscapeLeft,
                    DeviceOrientation.landscapeRight,
                  ]),
                  SystemChrome.setEnabledSystemUIMode(
                      SystemUiMode.immersiveSticky),
                ]).timeout(const Duration(milliseconds: 60));
              } catch (_) {}
              if (context.mounted) {
                final activeId = ref.read(activeLayoutIdProvider);
                context.go('/drive?layoutId=${Uri.encodeComponent(activeId)}');
              }
            },
            icon: Icon(Icons.sports_esports_rounded, color: accent, size: 18),
            label: Text('Play', style: TextStyle(color: accent)),
          ),
          const SizedBox(width: 6),
        ],
        bottom: TabBar(
          controller: _tabs,
          labelColor: accent,
          unselectedLabelColor: AppTheme.textMuted,
          indicatorColor: accent,
          indicatorWeight: 2.5,
          labelStyle:
              const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          tabs: const [
            Tab(text: 'General'),
            Tab(text: 'Connection'),
            Tab(text: 'Controller'),
            Tab(text: 'Help'),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: TabBarView(
          controller: _tabs,
          children: [
            _GeneralTab(settings: settings, notifier: notifier),
            _ConnectionTab(settings: settings, notifier: notifier),
            _ControllerTab(settings: settings, notifier: notifier),
            _HelpTab(),
          ],
        ),
      ),
    );
  }
}

// ── Shared UI Helpers ─────────────────────────────────────────────────────────
class _SettingsSection extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _SettingsSection({required this.title, required this.children});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
            child: Text(
              title,
              style: const TextStyle(
                color: AppTheme.textMuted,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.0,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Material(
              color: AppTheme.surfaceCard,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: AppTheme.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(children: children),
            ),
          ),
        ],
      );
}

class _SliderTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final double value;
  final double min, max;
  final int divisions;
  final void Function(double) onChanged;

  const _SliderTile({
    required this.title,
    this.subtitle,
    required this.value,
    required this.min,
    required this.max,
    this.divisions = 100,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return ListTile(
      title: Row(
        children: [
          Expanded(
              child: Text(title,
                  style: const TextStyle(
                      fontSize: 14, color: AppTheme.textPrimary))),
          Text(
            value.toStringAsFixed(2),
            style: TextStyle(
              color: accent,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (subtitle != null)
            Text(subtitle!,
                style: const TextStyle(
                    color: AppTheme.textSecondary, fontSize: 11.5)),
          Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _SwitchTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool value;
  final void Function(bool) onChanged;

  const _SwitchTile({
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => SwitchListTile(
        title: Text(title,
            style: const TextStyle(fontSize: 14, color: AppTheme.textPrimary)),
        subtitle: subtitle != null
            ? Text(subtitle!,
                style: const TextStyle(
                    color: AppTheme.textSecondary, fontSize: 11.5))
            : null,
        value: value,
        onChanged: onChanged,
      );
}

class _TextTile extends StatefulWidget {
  final String title;
  final String value;
  final String? hint;
  final TextInputType keyboardType;
  final void Function(String) onSubmitted;

  const _TextTile({
    required this.title,
    required this.value,
    this.hint,
    this.keyboardType = TextInputType.text,
    required this.onSubmitted,
  });

  @override
  State<_TextTile> createState() => _TextTileState();
}

class _TextTileState extends State<_TextTile> {
  late TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.value);
  }

  @override
  void didUpdateWidget(covariant _TextTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value && _ctrl.text != widget.value) {
      _ctrl.text = widget.value;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(widget.title,
          style: const TextStyle(fontSize: 14, color: AppTheme.textPrimary)),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 6),
        child: TextField(
          controller: _ctrl,
          keyboardType: widget.keyboardType,
          decoration: InputDecoration(
            hintText: widget.hint,
            isDense: true,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          ),
          style: const TextStyle(fontSize: 13),
          onSubmitted: widget.onSubmitted,
          onChanged: widget.onSubmitted,
        ),
      ),
    );
  }
}

class _DropdownTile<T> extends StatelessWidget {
  final String title;
  final String? subtitle;
  final T value;
  final List<DropdownMenuItem<T>> items;
  final void Function(T?) onChanged;

  const _DropdownTile({
    required this.title,
    this.subtitle,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(title,
          style: const TextStyle(fontSize: 14, color: AppTheme.textPrimary)),
      subtitle: subtitle != null
          ? Text(subtitle!,
              style: const TextStyle(
                  color: AppTheme.textSecondary, fontSize: 11.5))
          : null,
      trailing: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          items: items,
          onChanged: onChanged,
          dropdownColor: AppTheme.surfaceCard,
          style: const TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// TAB 1: GENERAL
// ══════════════════════════════════════════════════════════════════════════════
class _GeneralTab extends ConsumerWidget {
  final AppSettings settings;
  final SettingsNotifier notifier;

  const _GeneralTab({required this.settings, required this.notifier});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final layouts = ref.watch(layoutStoreProvider);
    final layoutNotifier = ref.read(layoutStoreProvider.notifier);
    final activeId = ref.watch(activeLayoutIdProvider);

    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        _SettingsSection(
          title: 'APPEARANCE & THEME',
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Color Accent',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: AppTheme.palettes.values.map((palette) {
                      final isSelected = settings.appThemeMode == palette.id;
                      return ChoiceChip(
                        avatar: Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            color: palette.accent,
                            shape: BoxShape.circle,
                          ),
                        ),
                        label: Text(
                          palette.name,
                          style: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : AppTheme.textSecondary,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.normal,
                            fontSize: 12,
                          ),
                        ),
                        selected: isSelected,
                        selectedColor: palette.accent.withValues(alpha: 0.25),
                        backgroundColor: AppTheme.surface,
                        side: BorderSide(
                          color: isSelected ? palette.accent : AppTheme.border,
                        ),
                        onSelected: (sel) {
                          if (sel) {
                            notifier.update(
                              settings.copyWith(
                                appThemeMode: palette.id,
                                accentColor: palette.accent,
                              ),
                            );
                          }
                        },
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppTheme.border),
            _SliderTile(
              title: 'Button Transparency',
              subtitle: 'Controls how solid buttons look over the canvas',
              value: settings.buttonOpacity,
              min: 0.3,
              max: 1.0,
              divisions: 14,
              onChanged: (v) =>
                  notifier.update(settings.copyWith(buttonOpacity: v)),
            ),
          ],
        ),
        _SettingsSection(
          title: 'PREFERENCES',
          children: [
            _SwitchTile(
              title: 'Haptic Vibration',
              subtitle: 'Vibrate softly when pressing controller buttons',
              value: settings.hapticsEnabled,
              onChanged: (v) =>
                  notifier.update(settings.copyWith(hapticsEnabled: v)),
            ),
            const Divider(height: 1, color: AppTheme.border),
            _SwitchTile(
              title: 'Show Racing Telemetry HUD',
              subtitle: 'Display speed/gear cluster in Racing layouts',
              value: settings.dashboardVisible,
              onChanged: (v) =>
                  notifier.update(settings.copyWith(dashboardVisible: v)),
            ),
            const Divider(height: 1, color: AppTheme.border),
            _SwitchTile(
              title: 'Use MPH Instead of KM/H',
              subtitle: 'Speed units shown in Racing Telemetry displays',
              value: settings.speedInMph,
              onChanged: (v) =>
                  notifier.update(settings.copyWith(speedInMph: v)),
            ),
          ],
        ),
        _SettingsSection(
          title: 'SAVED LAYOUTS & BACKUP',
          children: [
            ...layouts.values.map((layout) => Column(
                  children: [
                    ListTile(
                      title: Text(layout.name,
                          style: const TextStyle(
                              fontSize: 13.5, color: AppTheme.textPrimary)),
                      subtitle: Text(
                        '${layout.controls.length} controls',
                        style: const TextStyle(
                            color: AppTheme.textMuted, fontSize: 11),
                      ),
                      leading: Icon(
                        activeId == layout.id
                            ? Icons.radio_button_checked
                            : Icons.radio_button_off,
                        color: activeId == layout.id
                            ? Theme.of(context).colorScheme.primary
                            : AppTheme.textMuted,
                      ),
                      onTap: () {
                        ref.read(activeLayoutIdProvider.notifier).state =
                            layout.id;
                        notifier.update(
                            settings.copyWith(defaultLayoutId: layout.id));
                      },
                      trailing: PopupMenuButton<String>(
                        icon: const Icon(Icons.more_vert,
                            color: AppTheme.textMuted, size: 19),
                        color: AppTheme.surfaceCard,
                        itemBuilder: (_) => [
                          if (!layout.isBuiltInDefault)
                            const PopupMenuItem(
                                value: 'rename', child: Text('Rename')),
                          const PopupMenuItem(
                              value: 'duplicate', child: Text('Duplicate')),
                          const PopupMenuItem(
                              value: 'export', child: Text('Export JSON')),
                          if (!layout.isBuiltInDefault && layouts.length > 1)
                            const PopupMenuItem(
                              value: 'delete',
                              child: Text('Delete',
                                  style: TextStyle(color: AppTheme.error)),
                            ),
                        ],
                        onSelected: (action) {
                          switch (action) {
                            case 'rename':
                              _showRenameDialog(context, layout.id, layout.name,
                                  layoutNotifier);
                            case 'duplicate':
                              layoutNotifier.duplicateLayout(layout.id);
                            case 'export':
                              _showExportDialog(context,
                                  layoutNotifier.exportJson(layout.id));
                            case 'delete':
                              layoutNotifier.deleteLayout(layout.id);
                          }
                        },
                      ),
                    ),
                    const Divider(height: 1, color: AppTheme.border),
                  ],
                )),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          _showImportDialog(context, layoutNotifier),
                      icon: const Icon(Icons.upload_file_rounded, size: 16),
                      label: const Text('Import JSON',
                          style: TextStyle(fontSize: 12.5)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        layoutNotifier.resetToFactoryDefaults();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Default layouts restored'),
                            backgroundColor: AppTheme.success,
                          ),
                        );
                      },
                      icon: const Icon(Icons.restore_rounded, size: 16),
                      label: const Text('Restore Defaults',
                          style: TextStyle(fontSize: 12.5)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  void _showRenameDialog(BuildContext ctx, String id, String current,
      LayoutStoreNotifier notifier) {
    final ctrl = TextEditingController(text: current);
    showDialog(
      context: ctx,
      builder: (dCtx) => AlertDialog(
        title: const Text('Rename Layout'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(labelText: 'Layout Name'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dCtx),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final next = ctrl.text.trim();
              if (next.isNotEmpty) notifier.renameLayout(id, next);
              Navigator.pop(dCtx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showExportDialog(BuildContext ctx, String json) {
    showDialog(
      context: ctx,
      builder: (dCtx) => AlertDialog(
        title: const Text('Export Layout JSON'),
        content: SingleChildScrollView(
          child: SelectableText(
            json,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dCtx), child: const Text('Close')),
        ],
      ),
    );
  }

  void _showImportDialog(BuildContext ctx, LayoutStoreNotifier notifier) {
    final ctrl = TextEditingController();
    showDialog(
      context: ctx,
      builder: (dCtx) => AlertDialog(
        title: const Text('Import Layout JSON'),
        content: TextField(
          controller: ctrl,
          maxLines: 8,
          decoration:
              const InputDecoration(hintText: 'Paste layout JSON here…'),
          style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dCtx),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final err = notifier.importJson(ctrl.text.trim());
              Navigator.pop(dCtx);
              if (err != null) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  SnackBar(content: Text(err), backgroundColor: AppTheme.error),
                );
              }
            },
            child: const Text('Import'),
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// TAB 2: CONNECTION
// ══════════════════════════════════════════════════════════════════════════════
class _ConnectionTab extends ConsumerWidget {
  final AppSettings settings;
  final SettingsNotifier notifier;

  const _ConnectionTab({required this.settings, required this.notifier});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connState = ref.watch(wsClientProvider);
    final client = ref.read(wsClientProvider.notifier);
    final accent = Theme.of(context).colorScheme.primary;

    final isLocal = settings.pcAddress.startsWith('192.168.') ||
        settings.pcAddress.startsWith('10.') ||
        settings.pcAddress == '127.0.0.1';

    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        // Live Status Card
        Container(
          margin: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.surfaceCard,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: connState.isConnected
                  ? (connState.virtualControllerActive
                      ? AppTheme.success.withValues(alpha: 0.5)
                      : AppTheme.warning.withValues(alpha: 0.5))
                  : AppTheme.border,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    connState.isConnected
                        ? Icons.wifi_rounded
                        : Icons.wifi_off_rounded,
                    color: connState.isConnected
                        ? AppTheme.success
                        : AppTheme.textMuted,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      connState.isConnected
                          ? 'Connected (${connState.latencyMs}ms)'
                          : 'Disconnected',
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                connState.isConnected
                    ? (connState.virtualControllerActive
                        ? 'PC Virtual Xbox Controller: Active (ViGEmBus ready)'
                        : 'PC Virtual Controller: Simulated only — install ViGEmBus driver on Windows')
                    : 'Pair with ApexDrive Windows Hub over Wi-Fi or LAN.',
                style: TextStyle(
                  color: connState.isConnected &&
                          !connState.virtualControllerActive
                      ? AppTheme.warning
                      : AppTheme.textSecondary,
                  fontSize: 12,
                ),
              ),
              if (connState.errorMessage != null) ...[
                const SizedBox(height: 6),
                Text(
                  connState.errorMessage!,
                  style: const TextStyle(color: AppTheme.error, fontSize: 11.5),
                ),
              ],
            ],
          ),
        ),

        _SettingsSection(
          title: 'PAIR WITH PC',
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
              child: FilledButton.icon(
                onPressed: () => QrScannerModal.show(context),
                icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
                label: const Text('Scan Windows Hub QR Code'),
                style: FilledButton.styleFrom(
                  backgroundColor: accent,
                  minimumSize: const Size.fromHeight(46),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
              child: Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: const Text('Home Wi-Fi (LAN)'),
                      selected: isLocal,
                      onSelected: (sel) {
                        if (sel && !isLocal) {
                          notifier.update(
                              settings.copyWith(pcAddress: '192.168.1.100'));
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ChoiceChip(
                      label: const Text('Remote / DDNS'),
                      selected: !isLocal,
                      onSelected: (sel) {
                        if (sel && isLocal) {
                          notifier.update(settings.copyWith(
                              pcAddress: 'your-host.ddns.net'));
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
            _TextTile(
              title: 'PC Address',
              value: settings.pcAddress,
              hint: isLocal ? '192.168.1.100' : 'public.ip.or.domain',
              onSubmitted: (v) =>
                  notifier.update(settings.copyWith(pcAddress: v.trim())),
            ),
            _TextTile(
              title: 'Port',
              value: settings.port.toString(),
              hint: '9731',
              keyboardType: TextInputType.number,
              onSubmitted: (v) => notifier.update(
                  settings.copyWith(port: int.tryParse(v) ?? settings.port)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: connState.isConnected
                          ? null
                          : () => client.connect(settings),
                      child: const Text('Connect'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      onPressed:
                          connState.isConnected ? client.disconnect : null,
                      child: const Text('Disconnect'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),

        _SettingsSection(
          title: 'CONNECTION BEHAVIOUR',
          children: [
            _SwitchTile(
              title: 'Auto Reconnect',
              subtitle: 'Reconnect automatically if Wi-Fi drops briefly',
              value: settings.autoReconnect,
              onChanged: (v) =>
                  notifier.update(settings.copyWith(autoReconnect: v)),
            ),
            const Divider(height: 1, color: AppTheme.border),
            _SwitchTile(
              title: 'Receive Racing Telemetry',
              subtitle: 'Listen for live speed/gear packets from racing games',
              value: settings.telemetryEnabled,
              onChanged: (v) =>
                  notifier.update(settings.copyWith(telemetryEnabled: v)),
            ),
          ],
        ),
      ],
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// TAB 3: CONTROLLER
// ══════════════════════════════════════════════════════════════════════════════
class _ControllerTab extends StatefulWidget {
  final AppSettings settings;
  final SettingsNotifier notifier;

  const _ControllerTab({required this.settings, required this.notifier});

  @override
  State<_ControllerTab> createState() => _ControllerTabState();
}

class _ControllerTabState extends State<_ControllerTab> {
  final _processor = GyroSteeringProcessor();
  StreamSubscription<AccelerometerEvent>? _sensorSub;
  double _rawTilt = 0.0;
  double _steerOutput = 0.0;
  bool _sensorAvailable = true;

  @override
  void initState() {
    super.initState();
    _startSensor();
  }

  void _startSensor() {
    _sensorSub?.cancel();
    try {
      _sensorSub = accelerometerEventStream().listen(
        (event) {
          if (!mounted) return;
          final tilt = GyroSteeringProcessor.calculateTiltDegrees(
            x: event.x,
            y: event.y,
            z: event.z,
          );
          final steer = _processor.processTilt(
            rawTiltDegrees: tilt,
            settings: widget.settings,
          );
          setState(() {
            _rawTilt = tilt;
            _steerOutput = steer;
            _sensorAvailable = true;
          });
        },
        onError: (_) {
          if (mounted) setState(() => _sensorAvailable = false);
        },
      );
    } catch (_) {
      _sensorAvailable = false;
    }
  }

  @override
  void dispose() {
    _sensorSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = widget.settings;
    final notifier = widget.notifier;
    final accent = Theme.of(context).colorScheme.primary;

    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        _SettingsSection(
          title: 'MOTION STEERING (GYRO)',
          children: [
            _SwitchTile(
              title: 'Enable Tilt Steering',
              subtitle: 'Steer vehicles by tilting your phone in landscape',
              value: settings.gyroSteeringEnabled,
              onChanged: (v) =>
                  notifier.update(settings.copyWith(gyroSteeringEnabled: v)),
            ),
            const Divider(height: 1, color: AppTheme.border),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Live Tilt Test (${_rawTilt.toStringAsFixed(1)}°)',
                        style: const TextStyle(
                            color: AppTheme.textSecondary, fontSize: 12),
                      ),
                      Text(
                        _sensorAvailable
                            ? '${(_steerOutput * 100).toStringAsFixed(0)}%'
                            : 'Sensor unavailable',
                        style: TextStyle(
                          color: _sensorAvailable ? accent : AppTheme.error,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            final currentRaw =
                                _rawTilt + settings.gyroCalibrationOffset;
                            notifier.update(settings.copyWith(
                                gyroCalibrationOffset: currentRaw));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Center tilt angle calibrated'),
                                duration: Duration(seconds: 1),
                              ),
                            );
                          },
                          icon: const Icon(Icons.gps_fixed_rounded, size: 15),
                          label: const Text('Calibrate Center',
                              style: TextStyle(fontSize: 12)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: () => notifier.update(
                            settings.copyWith(gyroCalibrationOffset: 0.0)),
                        child:
                            const Text('Reset', style: TextStyle(fontSize: 12)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppTheme.border),
            _SliderTile(
              title: 'Motion Sensitivity',
              value: settings.gyroSensitivity,
              min: 0.5,
              max: 3.0,
              onChanged: (v) =>
                  notifier.update(settings.copyWith(gyroSensitivity: v)),
            ),
            _SliderTile(
              title: 'Tilt Angle Limit',
              subtitle:
                  '${settings.gyroMaxAngleDegrees.toStringAsFixed(0)}° tilt = 100% turn',
              value: settings.gyroMaxAngleDegrees,
              min: 15.0,
              max: 60.0,
              divisions: 45,
              onChanged: (v) =>
                  notifier.update(settings.copyWith(gyroMaxAngleDegrees: v)),
            ),
          ],
        ),
        _SettingsSection(
          title: 'THUMBSTICKS & STEERING',
          children: [
            _SliderTile(
              title: 'Sensitivity',
              subtitle: 'Higher values respond faster to small movements',
              value: settings.steeringSensitivity,
              min: 0.1,
              max: 3.0,
              onChanged: (v) =>
                  notifier.update(settings.copyWith(steeringSensitivity: v)),
            ),
            const Divider(height: 1, color: AppTheme.border),
            _SliderTile(
              title: 'Dead Zone (Drift Filter)',
              subtitle: 'Ignores tiny accidental touches near the center',
              value: settings.steeringDeadZone,
              min: 0.0,
              max: 0.25,
              onChanged: (v) =>
                  notifier.update(settings.copyWith(steeringDeadZone: v)),
            ),
            const Divider(height: 1, color: AppTheme.border),
            _DropdownTile<String>(
              title: 'Response Curve',
              value: settings.steeringResponseCurve,
              items: const [
                DropdownMenuItem(
                    value: 'linear', child: Text('Direct (Linear)')),
                DropdownMenuItem(
                    value: 'exponential', child: Text('Smooth Precision')),
                DropdownMenuItem(
                    value: 'progressive', child: Text('Sharp Turn-in')),
                DropdownMenuItem(value: 'soft', child: Text('Gentle Ramp')),
              ],
              onChanged: (v) {
                if (v != null) {
                  notifier.update(settings.copyWith(steeringResponseCurve: v));
                }
              },
            ),
            const Divider(height: 1, color: AppTheme.border),
            _SwitchTile(
              title: 'Smooth Return to Center',
              value: settings.steeringCentreSmoothing,
              onChanged: (v) => notifier
                  .update(settings.copyWith(steeringCentreSmoothing: v)),
            ),
          ],
        ),
        _SettingsSection(
          title: 'TRIGGERS & PEDALS',
          children: [
            _SliderTile(
              title: 'Pedal / Trigger Sensitivity',
              value: settings.pedalSensitivity,
              min: 0.1,
              max: 3.0,
              onChanged: (v) =>
                  notifier.update(settings.copyWith(pedalSensitivity: v)),
            ),
            const Divider(height: 1, color: AppTheme.border),
            _SliderTile(
              title: 'Pedal Dead Zone',
              value: settings.pedalDeadZone,
              min: 0.0,
              max: 0.3,
              onChanged: (v) =>
                  notifier.update(settings.copyWith(pedalDeadZone: v)),
            ),
            const Divider(height: 1, color: AppTheme.border),
            _SwitchTile(
              title: 'Combined Pedal Mode',
              subtitle: 'Use a single vertical slider for gas and brake',
              value: settings.combinedPedalMode,
              onChanged: (v) =>
                  notifier.update(settings.copyWith(combinedPedalMode: v)),
            ),
          ],
        ),
      ],
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// TAB 4: HELP
// ══════════════════════════════════════════════════════════════════════════════
class _HelpTab extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accent = Theme.of(context).colorScheme.primary;

    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        _SettingsSection(
          title: 'USER GUIDE & TUTORIAL',
          children: [
            ListTile(
              leading: Icon(Icons.play_lesson_rounded, color: accent),
              title: const Text('Open First-Time Tutorial',
                  style: TextStyle(color: AppTheme.textPrimary, fontSize: 14)),
              subtitle: const Text(
                'Learn how to connect, pick layouts & play PC games',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 11.5),
              ),
              trailing: const Icon(Icons.chevron_right_rounded,
                  color: AppTheme.textMuted),
              onTap: () => context.push('/onboarding?replay=1'),
            ),
          ],
        ),
        _SettingsSection(
          title: 'PC COMPATIBILITY & REQUIREMENTS',
          children: [
            const Padding(
              padding: EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'How ApexDrive Works on Windows',
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    '1. ApexDrive creates a standard virtual Xbox 360 (XInput) controller on Windows using the ViGEmBus driver.\n'
                    '2. Most PC games that natively support Xbox controllers (Racing, GTA V, FPS Shooters, Action/Adventure) work immediately.\n'
                    '3. Games that only accept mouse & keyboard cannot detect any virtual gamepad without an external remapping tool (such as Steam Input).',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppTheme.border),
            ...GameProfile.presets.map((p) => ListTile(
                  leading:
                      Icon(p.icon, color: AppTheme.textSecondary, size: 20),
                  title: Text(p.name,
                      style: const TextStyle(
                          color: AppTheme.textPrimary, fontSize: 13.5)),
                  subtitle: Text(
                    p.examples,
                    style: const TextStyle(
                        color: AppTheme.textMuted, fontSize: 11),
                  ),
                )),
          ],
        ),
        const _SettingsSection(
          title: 'OPTIONAL RACING TELEMETRY & FIREWALL',
          children: [
            Padding(
              padding: EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Live Speed & Gear Telemetry (F1 Series)',
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'To show speed, gear, and RPM on Racing layouts: In F1 Game Settings → Telemetry, enable UDP Telemetry (IP: 127.0.0.1, Port: 20777).',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 11.5,
                      height: 1.4,
                    ),
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Windows Firewall Rule',
                    style: TextStyle(
                      color: AppTheme.warning,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Allow inbound TCP port 9731 on private networks if your phone cannot connect to your PC.',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 11.5,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        _SettingsSection(
          title: 'ABOUT & PRIVACY',
          children: [
            ListTile(
              leading:
                  const Icon(Icons.security_rounded, color: AppTheme.success),
              title: const Text('Local Network & Privacy',
                  style: TextStyle(color: AppTheme.textPrimary, fontSize: 14)),
              subtitle: const Text(
                'Zero analytics or tracking. All inputs stay on your local Wi-Fi.',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 11.5),
              ),
              onTap: () => _showPrivacyDialog(context),
            ),
            const Divider(height: 1, color: AppTheme.border),
            const ListTile(
              leading:
                  Icon(Icons.info_outline_rounded, color: AppTheme.textMuted),
              title: Text('ApexDrive Universal Controller',
                  style: TextStyle(color: AppTheme.textPrimary, fontSize: 14)),
              subtitle: Text('Version 1.0.0',
                  style: TextStyle(color: AppTheme.textMuted, fontSize: 11.5)),
            ),
          ],
        ),
      ],
    );
  }

  void _showPrivacyDialog(BuildContext ctx) {
    showDialog(
      context: ctx,
      builder: (dCtx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.shield_outlined, color: AppTheme.success),
            SizedBox(width: 8),
            Text('Privacy & Data Safety', style: TextStyle(fontSize: 16)),
          ],
        ),
        content: const SingleChildScrollView(
          child: Text(
            '• All controller inputs communicate directly between your phone and your Windows PC over Wi-Fi/LAN.\n\n'
            '• ApexDrive does not collect personal information, account data, or tracking analytics.\n\n'
            '• Camera permission is optional and strictly used for scanning the PC pairing QR code.\n\n'
            '• Saved layouts and settings stay stored locally on your device.',
            style: TextStyle(
                color: AppTheme.textSecondary, fontSize: 12.5, height: 1.45),
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(dCtx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
