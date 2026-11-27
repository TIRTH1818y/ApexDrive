// lib/features/controls/widgets/button_cluster_widget.dart
// Joint 4-button cluster widget for ABXY and PS5 face buttons.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/models/layout_model.dart';
import '../../../core/models/control_type.dart';
import 'control_vector_graphic.dart';

class ButtonClusterWidget extends StatefulWidget {
  final ControlDefinition def;
  final bool editMode;
  final bool isSelected;
  final void Function(String action, bool pressed)? onButtonAction;

  const ButtonClusterWidget({
    super.key,
    required this.def,
    this.editMode = false,
    this.isSelected = false,
    this.onButtonAction,
  });

  @override
  State<ButtonClusterWidget> createState() => _ButtonClusterWidgetState();
}

class _ButtonClusterWidgetState extends State<ButtonClusterWidget> {
  final Set<String> _activeActions = {};

  bool get _isAbxy => widget.def.type == ControlType.abxyGroup;

  void _press(String action, bool isDown) {
    if (widget.editMode) return;
    if (isDown) {
      if (_activeActions.add(action)) {
        HapticFeedback.lightImpact();
        widget.onButtonAction?.call(action, true);
      }
    } else {
      if (_activeActions.remove(action)) {
        widget.onButtonAction?.call(action, false);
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

          final topColor =
              _isAbxy ? const Color(0xFFFFD600) : const Color(0xFF00E676);
          final topAction = _isAbxy ? 'btn_y' : 'btn_triangle';

          const rightColor = Color(0xFFFF1744);
          final rightAction = _isAbxy ? 'btn_b' : 'btn_circle';

          final bottomColor =
              _isAbxy ? const Color(0xFF00E676) : const Color(0xFF2979FF);
          final bottomAction = _isAbxy ? 'btn_a' : 'btn_cross';

          final leftColor =
              _isAbxy ? const Color(0xFF2979FF) : const Color(0xFFFF4081);
          final leftAction = _isAbxy ? 'btn_x' : 'btn_square';

          return Stack(
            alignment: Alignment.center,
            children: [
              // Top Button (Y / Triangle)
              Positioned(
                top: 4,
                child: _buildClusterBtn(topAction, _isAbxy ? 'Y' : null,
                    _isAbxy ? null : VectorGlyph.triangle, topColor, btnSize),
              ),
              // Bottom Button (A / Cross)
              Positioned(
                bottom: 4,
                child: _buildClusterBtn(bottomAction, _isAbxy ? 'A' : null,
                    _isAbxy ? null : VectorGlyph.cross, bottomColor, btnSize),
              ),
              // Left Button (X / Square)
              Positioned(
                left: 4,
                child: _buildClusterBtn(leftAction, _isAbxy ? 'X' : null,
                    _isAbxy ? null : VectorGlyph.square, leftColor, btnSize),
              ),
              // Right Button (B / Circle)
              Positioned(
                right: 4,
                child: _buildClusterBtn(rightAction, _isAbxy ? 'B' : null,
                    _isAbxy ? null : VectorGlyph.circle, rightColor, btnSize),
              ),
              // Center Pivot
              Container(
                width: w * 0.20,
                height: h * 0.20,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFF14141A),
                ),
                child: Center(
                  child: Text(
                    _isAbxy ? 'ABXY' : 'PAD',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.3),
                      fontSize: 8,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildClusterBtn(String action, String? letter, VectorGlyph? glyph,
      Color color, double size) {
    final isPressed = _activeActions.contains(action);

    return Listener(
      onPointerDown: (_) => _press(action, true),
      onPointerUp: (_) => _press(action, false),
      onPointerCancel: (_) => _press(action, false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 60),
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: isPressed
              ? color.withValues(alpha: 0.35)
              : const Color(0xFF1A1A22),
          shape: BoxShape.circle,
          border: Border.all(
            color: isPressed ? color : color.withValues(alpha: 0.5),
            width: isPressed ? 2.0 : 1.2,
          ),
          boxShadow: isPressed
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.5),
                    blurRadius: 8,
                    spreadRadius: 1,
                  )
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.4),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  )
                ],
        ),
        child: Center(
          child: glyph != null
              ? PlayStationSymbolWidget(
                  glyph: glyph,
                  color: color,
                  size: size * 0.52,
                  strokeWidth: (size * 0.08).clamp(1.6, 3.0),
                )
              : Text(
                  letter ?? '',
                  style: TextStyle(
                    color: color,
                    fontSize: size * 0.45,
                    fontWeight: FontWeight.w900,
                    shadows: [
                      Shadow(
                        color: color.withValues(alpha: 0.6),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}
