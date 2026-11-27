// lib/features/editor/control_library_panel.dart
// Visual Button Library displaying authentic vector previews for every controller graphic:
// Analogue joysticks, D-Pad & arrows, A/B/X/Y, PlayStation buttons, L1/L2/R1/R2,
// steering wheel, gas/brake pedals, custom buttons, and telemetry displays.

import 'package:flutter/material.dart';
import '../../core/models/control_type.dart';
import '../../theme/app_theme.dart';
import '../controls/widgets/control_vector_graphic.dart';

class _LibraryGroup {
  final String id;
  final String label;
  final List<ControlType> types;

  const _LibraryGroup({
    required this.id,
    required this.label,
    required this.types,
  });
}

class ControlLibraryPanel extends StatefulWidget {
  final void Function(ControlType) onSelect;
  final VoidCallback onClose;

  const ControlLibraryPanel({
    super.key,
    required this.onSelect,
    required this.onClose,
  });

  /// Shows the Visual Button Library as a responsive modal dialog overlay
  /// so no side panel blocks the editor canvas.
  static Future<void> show(
    BuildContext context, {
    required void Function(ControlType) onSelect,
  }) {
    final screenH = MediaQuery.sizeOf(context).height;
    return showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.72),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 740,
            maxHeight: (screenH - 20).clamp(240.0, 520.0),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: ControlLibraryPanel(
              onSelect: (type) {
                onSelect(type);
                Navigator.pop(ctx);
              },
              onClose: () => Navigator.pop(ctx),
            ),
          ),
        ),
      ),
    );
  }

  @override
  State<ControlLibraryPanel> createState() => _ControlLibraryPanelState();
}

class _ControlLibraryPanelState extends State<ControlLibraryPanel> {
  String _query = '';
  String _activeGroupId = 'all';

  static const List<_LibraryGroup> _groups = [
    _LibraryGroup(
      id: 'sticks_dpad',
      label: 'Sticks & D-Pad',
      types: [
        ControlType.joystickLeft,
        ControlType.joystickRight,
        ControlType.virtualJoystick,
        ControlType.dpadGroup,
        ControlType.dpadSteering,
        ControlType.steeringButtons,
      ],
    ),
    _LibraryGroup(
      id: 'abxy',
      label: 'A / B / X / Y',
      types: [
        ControlType.abxyGroup,
        ControlType.btnA,
        ControlType.btnB,
        ControlType.btnX,
        ControlType.btnY,
      ],
    ),
    _LibraryGroup(
      id: 'playstation',
      label: 'PlayStation',
      types: [
        ControlType.psFaceGroup,
        ControlType.btnTriangle,
        ControlType.btnCircle,
        ControlType.btnCross,
        ControlType.btnSquare,
      ],
    ),
    _LibraryGroup(
      id: 'shoulders',
      label: 'L1 / L2 / R1 / R2',
      types: [
        ControlType.btnL1,
        ControlType.btnL2,
        ControlType.btnR1,
        ControlType.btnR2,
        ControlType.btnLb,
        ControlType.btnRb,
      ],
    ),
    _LibraryGroup(
      id: 'racing',
      label: 'Wheel & Pedals',
      types: [
        ControlType.steeringWheel,
        ControlType.throttlePedalV,
        ControlType.brakePedalV,
        ControlType.clutchPedal,
        ControlType.throttleSliderH,
        ControlType.brakeSliderH,
        ControlType.gearUp,
        ControlType.gearDown,
      ],
    ),
    _LibraryGroup(
      id: 'custom',
      label: 'Custom & Menu',
      types: [
        ControlType.customButton,
        ControlType.customAxis,
        ControlType.btnStart,
        ControlType.btnBack,
        ControlType.btnOptions,
        ControlType.btnShare,
        ControlType.btnTouchpad,
        ControlType.btnL3,
        ControlType.btnR3,
        ControlType.drs,
        ControlType.ers,
        ControlType.flashback,
        ControlType.camera,
        ControlType.centralDashboard,
      ],
    ),
  ];

  List<ControlType> get _visibleTypes {
    final base = _activeGroupId == 'all'
        ? _groups.expand((g) => g.types).toList()
        : _groups
            .firstWhere((g) => g.id == _activeGroupId,
                orElse: () => _groups.first)
            .types;
    if (_query.trim().isEmpty) return base;
    final q = _query.trim().toLowerCase();
    return base
        .where((t) =>
            t.displayName.toLowerCase().contains(q) ||
            _subtitleFor(t).toLowerCase().contains(q))
        .toList();
  }

  String _subtitleFor(ControlType t) {
    if (t == ControlType.joystickLeft ||
        t == ControlType.joystickRight ||
        t == ControlType.virtualJoystick) {
      return 'Analogue Stick';
    }
    if (t == ControlType.dpadGroup ||
        t == ControlType.dpadSteering ||
        t == ControlType.steeringButtons) {
      return 'Directional Pad';
    }
    if (t == ControlType.btnTriangle ||
        t == ControlType.btnCircle ||
        t == ControlType.btnCross ||
        t == ControlType.btnSquare ||
        t == ControlType.psFaceGroup) {
      return 'PlayStation Style';
    }
    if (t == ControlType.btnL1 ||
        t == ControlType.btnL2 ||
        t == ControlType.btnR1 ||
        t == ControlType.btnR2 ||
        t == ControlType.btnLb ||
        t == ControlType.btnRb) {
      return 'Trigger / Bumper';
    }
    if (t == ControlType.steeringWheel) return 'Steering Axis';
    if (t == ControlType.throttlePedalV || t == ControlType.throttleSliderH) {
      return 'Gas Axis';
    }
    if (t == ControlType.brakePedalV || t == ControlType.brakeSliderH) {
      return 'Brake Axis';
    }
    if (t.isDashboard) return 'Telemetry HUD';
    return 'Action Button';
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final items = _visibleTypes;

    return Material(
      color: AppTheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppTheme.border),
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: const BoxDecoration(
              color: AppTheme.surfaceCard,
              border: Border(bottom: BorderSide(color: AppTheme.border)),
            ),
            child: Row(
              children: [
                Icon(Icons.widgets_outlined, color: accent, size: 19),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'CONTROL LIBRARY',
                        style: TextStyle(
                          color: accent,
                          fontSize: 12.5,
                          letterSpacing: 1.0,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Text(
                        'Tap any visual button to add it to your controller',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 11,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 20),
                  onPressed: widget.onClose,
                  color: AppTheme.textMuted,
                  tooltip: 'Close Library',
                ),
              ],
            ),
          ),

          // Search + Category Filter Row
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
            child: Column(
              children: [
                TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search stick, D-pad, A/B/X/Y, L2, pedal…',
                    prefixIcon:
                        Icon(Icons.search, size: 17, color: AppTheme.textMuted),
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 9),
                  ),
                  style: const TextStyle(fontSize: 12.5),
                  onChanged: (s) => setState(() => _query = s),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _FilterPill(
                        label: 'All',
                        selected: _activeGroupId == 'all',
                        accent: accent,
                        onTap: () => setState(() => _activeGroupId = 'all'),
                      ),
                      ..._groups.map((g) => _FilterPill(
                            label: g.label,
                            selected: _activeGroupId == g.id,
                            accent: accent,
                            onTap: () => setState(() => _activeGroupId = g.id),
                          )),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Visual Button Grid
          Expanded(
            child: items.isEmpty
                ? const Center(
                    child: Text(
                      'No matching controls found',
                      style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
                    ),
                  )
                : LayoutBuilder(
                    builder: (ctx, constraints) {
                      final cols =
                          (constraints.maxWidth / 128).floor().clamp(2, 5);
                      return GridView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 2, 12, 14),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: cols,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                          mainAxisExtent: 112,
                        ),
                        itemCount: items.length,
                        itemBuilder: (_, idx) {
                          final type = items[idx];
                          return _VisualLibraryCard(
                            type: type,
                            subtitle: _subtitleFor(type),
                            accent: accent,
                            onTap: () => widget.onSelect(type),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? accent : AppTheme.surfaceCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: selected ? accent : AppTheme.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : AppTheme.textSecondary,
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _VisualLibraryCard extends StatelessWidget {
  final ControlType type;
  final String subtitle;
  final Color accent;
  final VoidCallback onTap;

  const _VisualLibraryCard({
    required this.type,
    required this.subtitle,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppTheme.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ControlVectorGraphic(
                type: type,
                accent: accent,
                size: 50,
              ),
              const SizedBox(height: 6),
              Text(
                type.displayName,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 9.5,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
