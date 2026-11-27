// lib/features/controls/widgets/action_button_widget.dart
// Precision Action Button supporting PS5 face buttons, shoulder triggers,
// racing actions, shapes (circle, pill, rounded rect, rect), and responsive haptics.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/models/layout_model.dart';
import '../../../core/models/control_type.dart';
import 'control_vector_graphic.dart';

class ActionButtonWidget extends StatefulWidget {
  final ControlDefinition def;
  final bool editMode;
  final bool isSelected;
  final void Function(bool pressed)? onButton;

  const ActionButtonWidget({
    super.key,
    required this.def,
    this.editMode = false,
    this.isSelected = false,
    this.onButton,
  });

  @override
  State<ActionButtonWidget> createState() => _ActionButtonWidgetState();
}

class _ActionButtonWidgetState extends State<ActionButtonWidget>
    with SingleTickerProviderStateMixin {
  bool _pressed = false;
  bool _toggled = false;
  late AnimationController _ctrl;
  late Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 70),
    );
    _scaleAnim = Tween<double>(begin: 1.0, end: 0.88)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _down() {
    if (widget.editMode) return;
    final b = widget.def.behaviour;
    if (b.buttonMode == ButtonMode.toggle) {
      setState(() => _toggled = !_toggled);
      widget.onButton?.call(_toggled);
    } else {
      setState(() => _pressed = true);
      _ctrl.forward();
      widget.onButton?.call(true);
    }
    if (b.hapticFeedback) {
      HapticFeedback.lightImpact();
    }
  }

  void _up() {
    if (widget.editMode) return;
    if (widget.def.behaviour.buttonMode == ButtonMode.momentary) {
      setState(() => _pressed = false);
      _ctrl.reverse();
      widget.onButton?.call(false);
    }
  }

  bool get _active => _pressed || _toggled;

  VectorGlyph? get _psGlyph {
    switch (widget.def.type) {
      case ControlType.btnTriangle:
        return VectorGlyph.triangle;
      case ControlType.btnCircle:
        return VectorGlyph.circle;
      case ControlType.btnCross:
        return VectorGlyph.cross;
      case ControlType.btnSquare:
        return VectorGlyph.square;
      default:
        return null;
    }
  }

  String? get _faceSymbol {
    switch (widget.def.type) {
      case ControlType.btnA:
        return 'A';
      case ControlType.btnB:
        return 'B';
      case ControlType.btnX:
        return 'X';
      case ControlType.btnY:
        return 'Y';
      case ControlType.btnLb:
        return widget.def.appearance.label ?? 'LB';
      case ControlType.btnRb:
        return widget.def.appearance.label ?? 'RB';
      default:
        return null;
    }
  }

  Color get _resolvedColor {
    final a = widget.def.appearance;
    switch (widget.def.type) {
      case ControlType.btnA:
        return const Color(0xFF00E676); // Green
      case ControlType.btnB:
        return const Color(0xFFFF1744); // Red
      case ControlType.btnX:
        return const Color(0xFF2979FF); // Blue
      case ControlType.btnY:
        return const Color(0xFFFFD600); // Yellow
      case ControlType.btnTriangle:
        return const Color(0xFF00E676);
      case ControlType.btnCircle:
        return const Color(0xFFFF1744);
      case ControlType.btnCross:
        return const Color(0xFF2979FF);
      case ControlType.btnSquare:
        return const Color(0xFFFF4081);
      default:
        return a.foregroundColor;
    }
  }

  IconData _resolveIcon() {
    switch (widget.def.type) {
      case ControlType.gearUp:
        return Icons.keyboard_arrow_up_rounded;
      case ControlType.gearDown:
        return Icons.keyboard_arrow_down_rounded;
      case ControlType.drs:
        return Icons.bolt;
      case ControlType.ers:
        return Icons.electric_bolt;
      case ControlType.mfd:
        return Icons.display_settings;
      case ControlType.radio:
        return Icons.radio;
      case ControlType.pitLimiter:
        return Icons.speed;
      case ControlType.camera:
        return Icons.videocam;
      case ControlType.pauseMenu:
      case ControlType.btnStart:
        return Icons.pause;
      case ControlType.flashback:
        return Icons.history;
      case ControlType.lookLeft:
        return Icons.arrow_back;
      case ControlType.lookRight:
        return Icons.arrow_forward;
      case ControlType.btnOptions:
        return Icons.menu;
      case ControlType.btnShare:
      case ControlType.btnBack:
        return Icons.crop_square_rounded;
      case ControlType.btnTouchpad:
        return Icons.touch_app;
      case ControlType.neutral:
        return Icons.trip_origin;
      case ControlType.steeringCentre:
        return Icons.center_focus_strong;
      default:
        return Icons.sports_esports;
    }
  }

  BorderRadius _resolveBorderRadius(ControlShape shape, double cornerRadius) {
    switch (shape) {
      case ControlShape.pill:
        return BorderRadius.circular(999);
      case ControlShape.rectangle:
        return BorderRadius.zero;
      case ControlShape.circle:
      case ControlShape.roundedRectangle:
        return BorderRadius.circular(cornerRadius);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.def.appearance;
    final isCircle = a.shape == ControlShape.circle;
    final fgColor = _resolvedColor;
    final bgActive = Color.lerp(a.backgroundColor, fgColor, 0.22)!;
    final symbol = _faceSymbol;
    final psGlyph = _psGlyph;

    final body = AnimatedBuilder(
      animation: _scaleAnim,
      builder: (ctx, child) => Transform.scale(
        scale:
            a.pressAnimation == PressAnimation.scale ? _scaleAnim.value : 1.0,
        child: child,
      ),
      child: Opacity(
        opacity: a.opacity,
        child: Container(
          decoration: BoxDecoration(
            color: _active ? bgActive : a.backgroundColor,
            shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
            borderRadius:
                isCircle ? null : _resolveBorderRadius(a.shape, a.cornerRadius),
            border: Border.all(
              color: widget.isSelected
                  ? Colors.blueAccent
                  : _active
                      ? fgColor
                      : a.borderColor,
              width: widget.isSelected ? 2.5 : a.borderWidth,
            ),
            boxShadow: _active
                ? [
                    BoxShadow(
                      color: fgColor.withValues(alpha: 0.40),
                      blurRadius: 10,
                      spreadRadius: 1,
                    ),
                  ]
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.5),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.all(2.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (psGlyph != null) ...[
                      PlayStationSymbolWidget(
                        glyph: psGlyph,
                        color: fgColor,
                        size: a.fontSize * 1.5,
                        strokeWidth: 2.3,
                      ),
                    ] else if (symbol != null) ...[
                      Text(
                        symbol,
                        style: TextStyle(
                          color: fgColor,
                          fontSize: a.fontSize * 1.6,
                          fontWeight: FontWeight.w900,
                          height: 1.0,
                          shadows: [
                            Shadow(
                              color: fgColor.withValues(alpha: 0.6),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                      ),
                    ] else ...[
                      Icon(
                        _resolveIcon(),
                        color: fgColor,
                        size: a.fontSize * 1.3,
                      ),
                    ],
                    if (a.label != null &&
                        a.label!.isNotEmpty &&
                        a.label != symbol) ...[
                      const SizedBox(height: 2),
                      Text(
                        a.label!,
                        style: TextStyle(
                          color: symbol != null ? fgColor : a.foregroundColor,
                          fontSize: symbol != null
                              ? (a.fontSize * 0.72).clamp(8.0, 12.0)
                              : a.fontSize,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.9,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (widget.editMode) return body;

    return Listener(
      onPointerDown: (_) => _down(),
      onPointerUp: (_) => _up(),
      onPointerCancel: (_) => _up(),
      child: body,
    );
  }
}
