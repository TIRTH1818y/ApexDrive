// lib/features/editor/property_inspector.dart
// Easy-to-use property inspector with essential actions upfront
// and fine-grained tuning collapsed inside Advanced Settings.

import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import '../../core/models/control_type.dart';
import '../../core/models/layout_model.dart';
import '../../theme/app_theme.dart';

class PropertyInspector extends StatefulWidget {
  final ControlDefinition def;
  final void Function(ControlDefinition) onChanged;
  final VoidCallback onDelete;
  final VoidCallback onDuplicate;
  final VoidCallback onBringForward;
  final VoidCallback onSendBackward;
  final VoidCallback onToggleLock;
  final VoidCallback? onReset;
  final VoidCallback? onClose;
  final bool expandAdvancedInitially;

  const PropertyInspector({
    super.key,
    required this.def,
    required this.onChanged,
    required this.onDelete,
    required this.onDuplicate,
    required this.onBringForward,
    required this.onSendBackward,
    required this.onToggleLock,
    this.onReset,
    this.onClose,
    this.expandAdvancedInitially = false,
  });

  /// Opens a compact Button Mapping & Label modal overlay cleanly above the canvas.
  static Future<void> showMappingModal(
    BuildContext context, {
    required ControlDefinition def,
    required void Function(ControlDefinition) onChanged,
  }) {
    return showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.7),
      builder: (ctx) => _ControlMappingDialog(def: def, onChanged: onChanged),
    );
  }

  /// Opens the Advanced Control & Style Settings expandable menu overlay.
  static Future<void> showAdvancedModal(
    BuildContext context, {
    required ControlDefinition def,
    required void Function(ControlDefinition) onChanged,
    required VoidCallback onDelete,
    required VoidCallback onDuplicate,
    required VoidCallback onBringForward,
    required VoidCallback onSendBackward,
    required VoidCallback onToggleLock,
    VoidCallback? onReset,
  }) {
    return showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.7),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420, maxHeight: 460),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: PropertyInspector(
              def: def,
              expandAdvancedInitially: true,
              onChanged: onChanged,
              onDelete: () {
                Navigator.pop(ctx);
                onDelete();
              },
              onDuplicate: () {
                Navigator.pop(ctx);
                onDuplicate();
              },
              onBringForward: onBringForward,
              onSendBackward: onSendBackward,
              onToggleLock: onToggleLock,
              onReset: onReset,
              onClose: () => Navigator.pop(ctx),
            ),
          ),
        ),
      ),
    );
  }

  @override
  State<PropertyInspector> createState() => _PropertyInspectorState();
}

class _PropertyInspectorState extends State<PropertyInspector> {
  late ControlDefinition _def;
  late TextEditingController _labelCtrl;
  late TextEditingController _customActionCtrl;

  static const List<Map<String, String>> _universalActions = [
    // Universal XInput Standard
    {'id': 'axis_left_stick', 'label': 'Left Stick (Move / Steer)'},
    {'id': 'axis_right_stick', 'label': 'Right Stick (Look / Aim)'},
    {'id': 'axis_throttle', 'label': 'RT Trigger / Gas / Fire'},
    {'id': 'axis_brake', 'label': 'LT Trigger / Brake / Aim'},
    {'id': 'axis_steer', 'label': 'Steering Wheel Axis (Left X)'},
    {'id': 'btn_a', 'label': 'A / Cross (Jump / Nitro / Accept)'},
    {'id': 'btn_b', 'label': 'B / Circle (Crouch / Handbrake / Back)'},
    {'id': 'btn_x', 'label': 'X / Square (Reload / Action)'},
    {'id': 'btn_y', 'label': 'Y / Triangle (Swap Weapon / Alt)'},
    {'id': 'btn_lb', 'label': 'LB / L1 Shoulder Bumper'},
    {'id': 'btn_rb', 'label': 'RB / R1 Shoulder Bumper'},
    {'id': 'btn_l2', 'label': 'L2 Digital Trigger'},
    {'id': 'btn_r2', 'label': 'R2 Digital Trigger'},
    {'id': 'btn_l3', 'label': 'L3 Left Stick Click (Sprint)'},
    {'id': 'btn_r3', 'label': 'R3 Right Stick Click (Melee)'},
    {'id': 'btn_start', 'label': 'Start / Menu (Pause)'},
    {'id': 'btn_back', 'label': 'Back / View (Map / Scoreboard)'},
    // Racing Extras
    {'id': 'btn_gear_up', 'label': 'Gear Up (Shift +)'},
    {'id': 'btn_gear_down', 'label': 'Gear Down (Shift -)'},
    {'id': 'btn_drs', 'label': 'DRS / Boost'},
    {'id': 'btn_ers', 'label': 'ERS / Overtake'},
    {'id': 'btn_flashback', 'label': 'Rewind / Flashback'},
    {'id': 'btn_camera', 'label': 'Change Camera View'},
    {'id': 'btn_pit_limiter', 'label': 'Pit Lane Limiter'},
    {'id': 'btn_mfd', 'label': 'MFD / HUD Toggle'},
    {'id': 'btn_radio', 'label': 'Team Radio'},
    {'id': 'btn_clutch', 'label': 'Clutch'},
    {'id': 'custom', 'label': 'Custom Action ID…'},
  ];

  @override
  void initState() {
    super.initState();
    _def = widget.def;
    _labelCtrl = TextEditingController(text: _def.appearance.label ?? '');
    _customActionCtrl =
        TextEditingController(text: _def.behaviour.gamepadAction ?? '');
  }

  @override
  void didUpdateWidget(PropertyInspector old) {
    super.didUpdateWidget(old);
    if (old.def.id != widget.def.id) {
      _def = widget.def;
      _labelCtrl.text = _def.appearance.label ?? '';
      _customActionCtrl.text = _def.behaviour.gamepadAction ?? '';
    } else {
      _def = widget.def;
    }
  }

  @override
  void dispose() {
    _labelCtrl.dispose();
    _customActionCtrl.dispose();
    super.dispose();
  }

  void _emit(ControlDefinition updated) {
    setState(() => _def = updated);
    widget.onChanged(updated);
  }

  void _updateAppearance(ControlAppearance a) =>
      _emit(_def.copyWith(appearance: a));

  void _updateBehaviour(ControlBehaviour b) =>
      _emit(_def.copyWith(behaviour: b));

  Future<void> _pickColor(Color current, void Function(Color) onPick) async {
    Color picked = current;
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Pick Color',
            style: TextStyle(color: AppTheme.textPrimary, fontSize: 16)),
        backgroundColor: AppTheme.surfaceCard,
        content: SingleChildScrollView(
          child: ColorPicker(
            pickerColor: current,
            onColorChanged: (c) => picked = c,
            enableAlpha: true,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              onPick(picked);
            },
            child: const Text('Apply'),
          ),
        ],
      ),
    );
  }

  bool _isPresetAction(String val) =>
      _universalActions.any((m) => m['id'] == val);

  @override
  Widget build(BuildContext context) {
    final a = _def.appearance;
    final b = _def.behaviour;
    final isAnalogue = _def.type.isAnalogue;
    final accent = Theme.of(context).colorScheme.primary;

    final currentAction = b.gamepadAction ?? '';
    final isPreset = _isPresetAction(currentAction);
    final selectedActionKey =
        isPreset ? currentAction : (currentAction.isEmpty ? null : 'custom');

    return Material(
      color: AppTheme.surface,
      shape: const Border(left: BorderSide(color: AppTheme.border)),
      child: Column(
        children: [
          // ── Clean Header ───────────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: const BoxDecoration(
              color: AppTheme.surfaceCard,
              border: Border(bottom: BorderSide(color: AppTheme.border)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _def.type.displayName,
                        style: TextStyle(
                          color: accent,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        _def.locked
                            ? 'Position locked'
                            : 'Drag to move or resize',
                        style: const TextStyle(
                            color: AppTheme.textMuted, fontSize: 10),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline,
                      color: AppTheme.error, size: 19),
                  onPressed: widget.onDelete,
                  tooltip: 'Delete Control',
                ),
                if (widget.onClose != null)
                  IconButton(
                    icon: const Icon(Icons.close,
                        color: AppTheme.textMuted, size: 19),
                    onPressed: widget.onClose,
                    tooltip: 'Close panel',
                  ),
              ],
            ),
          ),

          // ── Essential Quick Controls + Collapsible Advanced Settings ──────
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              children: [
                // 1. Button Mapping (Essential)
                _sectionTitle('BUTTON MAPPING'),
                _actionSelector(selectedActionKey, currentAction),
                const SizedBox(height: 12),

                // 2. Button Name / Label (Essential)
                _sectionTitle('LABEL TEXT'),
                TextField(
                  controller: _labelCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Display label (e.g. JUMP, GAS)',
                    isDense: true,
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  ),
                  style: const TextStyle(fontSize: 12.5),
                  onChanged: (s) => _updateAppearance(
                      _def.appearance.copyWith(label: s.isEmpty ? null : s)),
                ),
                const SizedBox(height: 12),

                // 3. Simple Resize (Essential)
                _sectionTitle('RESIZE'),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                        ),
                        onPressed: () {
                          final nw = (_def.nw * 0.85).clamp(0.05, 0.95);
                          final nh = (_def.nh * 0.85).clamp(0.05, 0.95);
                          _emit(_def.copyWith(nw: nw, nh: nh));
                        },
                        child: const Text('− Smaller',
                            style: TextStyle(fontSize: 11.5)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                        ),
                        onPressed: () {
                          final nw = (_def.nw * 1.15).clamp(0.05, 0.95);
                          final nh = (_def.nh * 1.15).clamp(0.05, 0.95);
                          _emit(_def.copyWith(nw: nw, nh: nh));
                        },
                        child: const Text('+ Larger',
                            style: TextStyle(fontSize: 11.5)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // 4. Quick Accent Swatches
                _sectionTitle('ACCENT COLOR'),
                _quickColorPalette(a),
                const SizedBox(height: 8),

                // 5. Advanced Settings (Hidden cleanly behind ExpansionTile)
                Theme(
                  data: Theme.of(context).copyWith(
                    dividerColor: Colors.transparent,
                  ),
                  child: ExpansionTile(
                    initiallyExpanded: widget.expandAdvancedInitially,
                    tilePadding: EdgeInsets.zero,
                    childrenPadding: const EdgeInsets.only(bottom: 12),
                    title: const Text(
                      'Advanced Settings',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: const Text(
                      'Fine position, sensitivity, dead zone & style',
                      style: TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 10.5,
                      ),
                    ),
                    iconColor: accent,
                    collapsedIconColor: AppTheme.textSecondary,
                    children: [
                      const Divider(color: AppTheme.border, height: 16),
                      Row(
                        children: [
                          _QuickBtn(
                            icon: _def.locked ? Icons.lock : Icons.lock_open,
                            label: _def.locked ? 'Unlock' : 'Lock',
                            onTap: widget.onToggleLock,
                          ),
                          _QuickBtn(
                            icon: Icons.copy,
                            label: 'Duplicate',
                            onTap: widget.onDuplicate,
                          ),
                          _QuickBtn(
                            icon: Icons.flip_to_front,
                            label: 'Front',
                            onTap: widget.onBringForward,
                          ),
                          if (widget.onReset != null)
                            _QuickBtn(
                              icon: Icons.restart_alt,
                              label: 'Reset',
                              onTap: widget.onReset!,
                            ),
                        ],
                      ),
                      const Divider(color: AppTheme.border, height: 16),
                      _sectionTitle('POSITION & SIZE'),
                      _slider('Width', _def.nw, 0.05, 0.95,
                          (v) => _emit(_def.copyWith(nw: v))),
                      _slider('Height', _def.nh, 0.05, 0.95,
                          (v) => _emit(_def.copyWith(nh: v))),
                      _slider(
                          'Pos X',
                          _def.nx,
                          0.0,
                          (1.0 - _def.nw).clamp(0.01, 1.0),
                          (v) => _emit(_def.copyWith(nx: v))),
                      _slider(
                          'Pos Y',
                          _def.ny,
                          0.0,
                          (1.0 - _def.nh).clamp(0.01, 1.0),
                          (v) => _emit(_def.copyWith(ny: v))),
                      _slider('Rotation', _def.rotation, -180, 180,
                          (v) => _emit(_def.copyWith(rotation: v)),
                          unit: '°'),
                      const SizedBox(height: 8),
                      _sectionTitle('APPEARANCE'),
                      _slider('Opacity', a.opacity, 0.2, 1.0,
                          (v) => _updateAppearance(a.copyWith(opacity: v))),
                      _slider(
                          'Corner',
                          a.cornerRadius,
                          0,
                          60,
                          (v) =>
                              _updateAppearance(a.copyWith(cornerRadius: v))),
                      _slider('Font', a.fontSize, 8, 28,
                          (v) => _updateAppearance(a.copyWith(fontSize: v))),
                      _colorRow(
                          'Background',
                          a.backgroundColor,
                          (c) => _updateAppearance(
                              a.copyWith(backgroundColor: c))),
                      _colorRow(
                          'Foreground',
                          a.foregroundColor,
                          (c) => _updateAppearance(
                              a.copyWith(foregroundColor: c))),
                      _dropdownRow<ControlShape>(
                        'Shape',
                        a.shape,
                        ControlShape.values,
                        (v) => _updateAppearance(a.copyWith(shape: v!)),
                        itemLabel: (v) => v.name,
                      ),
                      _dropdownRow<PressAnimation>(
                        'Effect',
                        a.pressAnimation,
                        PressAnimation.values,
                        (v) =>
                            _updateAppearance(a.copyWith(pressAnimation: v!)),
                        itemLabel: (v) => v.name,
                      ),
                      const SizedBox(height: 8),
                      _sectionTitle('BEHAVIOUR'),
                      if (!isAnalogue)
                        _dropdownRow<ButtonMode>(
                          'Mode',
                          b.buttonMode,
                          ButtonMode.values,
                          (v) => _updateBehaviour(b.copyWith(buttonMode: v!)),
                          itemLabel: (v) => v == ButtonMode.momentary
                              ? 'Momentary'
                              : 'Toggle',
                        ),
                      _switchRow(
                          'Haptic Vibration',
                          b.hapticFeedback,
                          (v) =>
                              _updateBehaviour(b.copyWith(hapticFeedback: v))),
                      _slider('Sensitivity', b.sensitivity, 0.1, 3.0,
                          (v) => _updateBehaviour(b.copyWith(sensitivity: v))),
                      if (isAnalogue) ...[
                        _slider('Dead Zone', b.deadZone, 0, 0.5,
                            (v) => _updateBehaviour(b.copyWith(deadZone: v))),
                        _switchRow('Invert Axis', b.inverted,
                            (v) => _updateBehaviour(b.copyWith(inverted: v))),
                        _dropdownRow<ResponseCurve>(
                          'Curve',
                          b.responseCurve,
                          ResponseCurve.values,
                          (v) =>
                              _updateBehaviour(b.copyWith(responseCurve: v!)),
                          itemLabel: (v) => v.name,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionSelector(String? selectedKey, String currentVal) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButton<String>(
          value: selectedKey,
          isExpanded: true,
          hint: const Text('Select Action',
              style: TextStyle(color: AppTheme.textMuted, fontSize: 12)),
          dropdownColor: AppTheme.surfaceCard,
          style: const TextStyle(fontSize: 12, color: AppTheme.textPrimary),
          underline: Container(height: 1, color: AppTheme.border),
          items: _universalActions.map((m) {
            return DropdownMenuItem<String>(
              value: m['id'],
              child: Text(m['label']!,
                  style: const TextStyle(fontSize: 11.5),
                  overflow: TextOverflow.ellipsis),
            );
          }).toList(),
          onChanged: (val) {
            if (val == null) return;
            if (val == 'custom') {
              _updateBehaviour(_def.behaviour
                  .copyWith(gamepadAction: _customActionCtrl.text));
            } else {
              _customActionCtrl.text = val;
              _updateBehaviour(_def.behaviour.copyWith(gamepadAction: val));
            }
          },
        ),
        if (selectedKey == 'custom' ||
            (!_isPresetAction(currentVal) && currentVal.isNotEmpty)) ...[
          const SizedBox(height: 6),
          TextField(
            controller: _customActionCtrl,
            decoration: const InputDecoration(
              labelText: 'Custom Action ID',
              hintText: 'e.g. btn_a, axis_throttle',
              isDense: true,
              contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            ),
            style: const TextStyle(fontSize: 11.5),
            onChanged: (s) => _updateBehaviour(_def.behaviour
                .copyWith(gamepadAction: s.trim().isEmpty ? null : s.trim())),
          ),
        ],
      ],
    );
  }

  Widget _quickColorPalette(ControlAppearance a) {
    const colors = [
      Color(0xFF4F8BFF),
      Color(0xFF10B981),
      Color(0xFFEF4444),
      Color(0xFFF59E0B),
      Color(0xFF22D3EE),
      Color(0xFF8B5CF6),
      Color(0xFFF4F6FA),
    ];
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: colors.map((color) {
        final isSelected = a.foregroundColor.toARGB32() == color.toARGB32();
        return GestureDetector(
          onTap: () {
            _updateAppearance(a.copyWith(
              foregroundColor: color,
              borderColor: color.withValues(alpha: 0.7),
            ));
          },
          child: Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(
                color: isSelected ? Colors.white : Colors.white24,
                width: isSelected ? 2.2 : 1.0,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _sectionTitle(String title) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          title,
          style: const TextStyle(
            color: AppTheme.textMuted,
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.0,
          ),
        ),
      );

  Widget _slider(String label, double value, double min, double max,
      void Function(double) onChanged,
      {String unit = ''}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: 60,
            child: Text(
              label,
              style: const TextStyle(
                  color: AppTheme.textSecondary, fontSize: 10.5),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Expanded(
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 2,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
              ),
              child: Slider(
                value: value.clamp(min, max),
                min: min,
                max: max,
                onChanged: onChanged,
              ),
            ),
          ),
          SizedBox(
            width: 38,
            child: Text(
              '${value.toStringAsFixed(2)}$unit',
              style: const TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 9.5,
                  fontFamily: 'monospace'),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  Widget _colorRow(String label, Color color, void Function(Color) onPick) {
    return InkWell(
      onTap: () => _pickColor(color, onPick),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            SizedBox(
              width: 72,
              child: Text(label,
                  style: const TextStyle(
                      color: AppTheme.textSecondary, fontSize: 11)),
            ),
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(5),
                border: Border.all(color: AppTheme.border),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _switchRow(String label, bool value, void Function(bool) onChanged) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
              child: Text(label,
                  style: const TextStyle(
                      color: AppTheme.textSecondary, fontSize: 11))),
          Transform.scale(
            scale: 0.78,
            child: Switch(value: value, onChanged: onChanged),
          ),
        ],
      ),
    );
  }

  Widget _dropdownRow<T>(
    String title,
    T value,
    List<T> values,
    void Function(T?) onChanged, {
    required String Function(T) itemLabel,
  }) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            SizedBox(
                width: 68,
                child: Text(title,
                    style: const TextStyle(
                        color: AppTheme.textSecondary, fontSize: 11))),
            Expanded(
              child: DropdownButton<T>(
                value: value,
                isExpanded: true,
                dropdownColor: AppTheme.surfaceCard,
                style: const TextStyle(
                    fontSize: 11.5, color: AppTheme.textPrimary),
                underline: Container(height: 1, color: AppTheme.border),
                items: values
                    .map((v) => DropdownMenuItem<T>(
                        value: v, child: Text(itemLabel(v))))
                    .toList(),
                onChanged: onChanged,
              ),
            ),
          ],
        ),
      );
}

class _QuickBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickBtn({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Expanded(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(6),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16, color: AppTheme.textSecondary),
                const SizedBox(height: 2),
                Text(
                  label,
                  style:
                      const TextStyle(fontSize: 9, color: AppTheme.textMuted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      );
}

class _ControlMappingDialog extends StatefulWidget {
  final ControlDefinition def;
  final void Function(ControlDefinition) onChanged;

  const _ControlMappingDialog({
    required this.def,
    required this.onChanged,
  });

  @override
  State<_ControlMappingDialog> createState() => _ControlMappingDialogState();
}

class _ControlMappingDialogState extends State<_ControlMappingDialog> {
  late ControlDefinition _def;
  late TextEditingController _labelCtrl;
  late TextEditingController _customActionCtrl;

  @override
  void initState() {
    super.initState();
    _def = widget.def;
    _labelCtrl = TextEditingController(text: _def.appearance.label ?? '');
    _customActionCtrl =
        TextEditingController(text: _def.behaviour.gamepadAction ?? '');
  }

  @override
  void dispose() {
    _labelCtrl.dispose();
    _customActionCtrl.dispose();
    super.dispose();
  }

  void _commit(ControlDefinition updated) {
    setState(() => _def = updated);
    widget.onChanged(updated);
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final currentAction = _def.behaviour.gamepadAction ?? '';
    final isPreset = _PropertyInspectorState._universalActions
        .any((m) => m['id'] == currentAction);
    final selectedKey =
        isPreset ? currentAction : (currentAction.isEmpty ? null : 'custom');

    return AlertDialog(
      backgroundColor: AppTheme.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppTheme.border),
      ),
      title: Row(
        children: [
          Icon(Icons.route_rounded, color: accent, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Button Mapping • ${_def.type.displayName}',
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'PC Gamepad Action',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: selectedKey,
                isExpanded: true,
                dropdownColor: AppTheme.surfaceCard,
                decoration: const InputDecoration(isDense: true),
                items: _PropertyInspectorState._universalActions
                    .map((m) => DropdownMenuItem<String>(
                          value: m['id'],
                          child: Text(
                            m['label']!,
                            style: const TextStyle(fontSize: 12.5),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ))
                    .toList(),
                onChanged: (val) {
                  if (val == null) return;
                  final actionVal =
                      val == 'custom' ? _customActionCtrl.text.trim() : val;
                  if (val != 'custom') _customActionCtrl.text = val;
                  _commit(_def.copyWith(
                    behaviour: _def.behaviour.copyWith(
                      gamepadAction: actionVal.isEmpty ? null : actionVal,
                    ),
                  ));
                },
              ),
              if (selectedKey == 'custom' ||
                  (!isPreset && currentAction.isNotEmpty)) ...[
                const SizedBox(height: 10),
                TextField(
                  controller: _customActionCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Custom Action ID',
                    hintText: 'e.g. btn_a, axis_throttle',
                    isDense: true,
                  ),
                  style: const TextStyle(fontSize: 12.5),
                  onChanged: (s) => _commit(_def.copyWith(
                    behaviour: _def.behaviour.copyWith(
                      gamepadAction: s.trim().isEmpty ? null : s.trim(),
                    ),
                  )),
                ),
              ],
              const SizedBox(height: 14),
              const Text(
                'Display Label',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _labelCtrl,
                decoration: const InputDecoration(
                  hintText: 'Button text (e.g. JUMP, FIRE, NITRO)',
                  isDense: true,
                ),
                style: const TextStyle(fontSize: 12.5),
                onChanged: (s) => _commit(_def.copyWith(
                  appearance: _def.appearance.copyWith(
                    label: s.isEmpty ? null : s,
                  ),
                )),
              ),
            ],
          ),
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Done'),
        ),
      ],
    );
  }
}
