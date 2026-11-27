// lib/features/controls/widgets/dpad_widget.dart
// PS5 style tactile 4-way D-Pad widget.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/models/layout_model.dart';

class DpadWidget extends StatefulWidget {
  final ControlDefinition def;
  final bool editMode;
  final bool isSelected;
  final void Function(String direction, bool pressed)? onDirection;

  const DpadWidget({
    super.key,
    required this.def,
    this.editMode = false,
    this.isSelected = false,
    this.onDirection,
  });

  @override
  State<DpadWidget> createState() => _DpadWidgetState();
}

class _DpadWidgetState extends State<DpadWidget> {
  final Set<String> _activeDirections = {};

  void _press(String dir, bool isDown) {
    if (widget.editMode) return;
    if (isDown) {
      if (_activeDirections.add(dir)) {
        HapticFeedback.selectionClick();
        widget.onDirection?.call(dir, true);
      }
    } else {
      if (_activeDirections.remove(dir)) {
        widget.onDirection?.call(dir, false);
      }
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.def.appearance;

    return Container(
      decoration: BoxDecoration(
        color: a.backgroundColor.withValues(alpha: a.opacity),
        shape: BoxShape.circle,
        border: Border.all(
          color: widget.isSelected ? Colors.blueAccent : a.borderColor,
          width: widget.isSelected ? 2.5 : a.borderWidth,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 10,
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (ctx, constraints) {
          final w = constraints.maxWidth;
          final h = constraints.maxHeight;
          final btnSize = w * 0.32;

          return Stack(
            alignment: Alignment.center,
            children: [
              // Up
              Positioned(
                top: 4,
                child:
                    _buildDpadBtn('up', Icons.arrow_drop_up, btnSize, w * 0.28),
              ),
              // Down
              Positioned(
                bottom: 4,
                child: _buildDpadBtn(
                    'down', Icons.arrow_drop_down, btnSize, w * 0.28),
              ),
              // Left
              Positioned(
                left: 4,
                child:
                    _buildDpadBtn('left', Icons.arrow_left, w * 0.28, btnSize),
              ),
              // Right
              Positioned(
                right: 4,
                child: _buildDpadBtn(
                    'right', Icons.arrow_right, w * 0.28, btnSize),
              ),
              // Center Pivot
              Container(
                width: w * 0.22,
                height: h * 0.22,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFF18181E),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDpadBtn(String dir, IconData icon, double width, double height) {
    final isPressed = _activeDirections.contains(dir);
    final a = widget.def.appearance;

    return Listener(
      onPointerDown: (_) => _press(dir, true),
      onPointerUp: (_) => _press(dir, false),
      onPointerCancel: (_) => _press(dir, false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 60),
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: isPressed
              ? a.foregroundColor.withValues(alpha: 0.3)
              : const Color(0xFF222228),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: isPressed ? a.foregroundColor : Colors.white12,
            width: 1.0,
          ),
          boxShadow: isPressed
              ? [
                  BoxShadow(
                      color: a.foregroundColor.withValues(alpha: 0.4),
                      blurRadius: 6)
                ]
              : null,
        ),
        child: Center(
          child: Icon(
            icon,
            color: isPressed ? a.foregroundColor : Colors.white70,
            size: 22,
          ),
        ),
      ),
    );
  }
}
