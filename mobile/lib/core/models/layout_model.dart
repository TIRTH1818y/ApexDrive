// lib/core/models/layout_model.dart
// JSON-based layout model. Version 1.
// Uses normalised coordinates [0,1] so layouts scale across screen sizes.

import 'dart:ui';
import 'control_type.dart';

// ── Control Shape ────────────────────────────────────────────────────────────

enum ControlShape {
  roundedRectangle,
  rectangle,
  circle,
  pill,
}

// ── Pedal Style ──────────────────────────────────────────────────────────────

enum PedalStyle {
  verticalSlider,
  horizontalSlider,
  dragPedal,
  pressureTouch,
  holdButton,
  trigger,
}

// ── Press Animation ──────────────────────────────────────────────────────────

enum PressAnimation { scale, flash, ripple, none }

// ── Button Mode & Response Curve ─────────────────────────────────────────────

enum ButtonMode { momentary, toggle }

enum ResponseCurve { linear, quadratic, cubic, exponential }

// ── Control appearance ───────────────────────────────────────────────────────

class ControlAppearance {
  final Color backgroundColor;
  final Color foregroundColor;
  final Color borderColor;
  final double borderWidth;
  final double cornerRadius;
  final double opacity;
  final String? label;
  final String? iconName;
  final double fontSize;
  final PressAnimation pressAnimation;
  final ControlShape shape;

  const ControlAppearance({
    this.backgroundColor = const Color(0xFF141416),
    this.foregroundColor = const Color(0xFFE53935),
    this.borderColor = const Color(0xFF2C2C32),
    this.borderWidth = 1.5,
    this.cornerRadius = 14.0,
    this.opacity = 1.0,
    this.label,
    this.iconName,
    this.fontSize = 14.0,
    this.pressAnimation = PressAnimation.scale,
    this.shape = ControlShape.roundedRectangle,
  });

  ControlAppearance copyWith({
    Color? backgroundColor,
    Color? foregroundColor,
    Color? borderColor,
    double? borderWidth,
    double? cornerRadius,
    double? opacity,
    String? label,
    String? iconName,
    double? fontSize,
    PressAnimation? pressAnimation,
    ControlShape? shape,
  }) =>
      ControlAppearance(
        backgroundColor: backgroundColor ?? this.backgroundColor,
        foregroundColor: foregroundColor ?? this.foregroundColor,
        borderColor: borderColor ?? this.borderColor,
        borderWidth: borderWidth ?? this.borderWidth,
        cornerRadius: cornerRadius ?? this.cornerRadius,
        opacity: opacity ?? this.opacity,
        label: label ?? this.label,
        iconName: iconName ?? this.iconName,
        fontSize: fontSize ?? this.fontSize,
        pressAnimation: pressAnimation ?? this.pressAnimation,
        shape: shape ?? this.shape,
      );

  Map<String, dynamic> toJson() => {
        'backgroundColor': backgroundColor.toARGB32(),
        'foregroundColor': foregroundColor.toARGB32(),
        'borderColor': borderColor.toARGB32(),
        'borderWidth': borderWidth,
        'cornerRadius': cornerRadius,
        'opacity': opacity,
        'label': label,
        'iconName': iconName,
        'fontSize': fontSize,
        'pressAnimation': pressAnimation.name,
        'shape': shape.name,
      };

  factory ControlAppearance.fromJson(Map<String, dynamic> j) =>
      ControlAppearance(
        backgroundColor: Color(j['backgroundColor'] as int? ?? 0xFF141416),
        foregroundColor: Color(j['foregroundColor'] as int? ?? 0xFFE53935),
        borderColor: Color(j['borderColor'] as int? ?? 0xFF2C2C32),
        borderWidth: (j['borderWidth'] as num?)?.toDouble() ?? 1.5,
        cornerRadius: (j['cornerRadius'] as num?)?.toDouble() ?? 14.0,
        opacity: (j['opacity'] as num?)?.toDouble() ?? 1.0,
        label: j['label'] as String?,
        iconName: j['iconName'] as String?,
        fontSize: (j['fontSize'] as num?)?.toDouble() ?? 14.0,
        pressAnimation: PressAnimation.values.firstWhere(
          (e) => e.name == j['pressAnimation'],
          orElse: () => PressAnimation.scale,
        ),
        shape: ControlShape.values.firstWhere(
          (e) => e.name == j['shape'],
          orElse: () => ControlShape.roundedRectangle,
        ),
      );
}

// ── Control behaviour ────────────────────────────────────────────────────────

class ControlBehaviour {
  final ButtonMode buttonMode;
  final bool hapticFeedback;
  final bool repeatOnHold;
  final int repeatIntervalMs;
  final double sensitivity;
  final double minValue;
  final double maxValue;
  final bool inverted;
  final double deadZone;
  final ResponseCurve responseCurve;
  final String? gamepadAction;
  final PedalStyle pedalStyle;
  final double? steeringMaxAngle;
  final bool useGyro;

  const ControlBehaviour({
    this.buttonMode = ButtonMode.momentary,
    this.hapticFeedback = true,
    this.repeatOnHold = false,
    this.repeatIntervalMs = 100,
    this.sensitivity = 1.0,
    this.minValue = -1.0,
    this.maxValue = 1.0,
    this.inverted = false,
    this.deadZone = 0.05,
    this.responseCurve = ResponseCurve.linear,
    this.gamepadAction,
    this.pedalStyle = PedalStyle.verticalSlider,
    this.steeringMaxAngle,
    this.useGyro = false,
  });

  ControlBehaviour copyWith({
    ButtonMode? buttonMode,
    bool? hapticFeedback,
    bool? repeatOnHold,
    int? repeatIntervalMs,
    double? sensitivity,
    double? minValue,
    double? maxValue,
    bool? inverted,
    double? deadZone,
    ResponseCurve? responseCurve,
    String? gamepadAction,
    PedalStyle? pedalStyle,
    double? steeringMaxAngle,
    bool? useGyro,
  }) =>
      ControlBehaviour(
        buttonMode: buttonMode ?? this.buttonMode,
        hapticFeedback: hapticFeedback ?? this.hapticFeedback,
        repeatOnHold: repeatOnHold ?? this.repeatOnHold,
        repeatIntervalMs: repeatIntervalMs ?? this.repeatIntervalMs,
        sensitivity: sensitivity ?? this.sensitivity,
        minValue: minValue ?? this.minValue,
        maxValue: maxValue ?? this.maxValue,
        inverted: inverted ?? this.inverted,
        deadZone: deadZone ?? this.deadZone,
        responseCurve: responseCurve ?? this.responseCurve,
        gamepadAction: gamepadAction ?? this.gamepadAction,
        pedalStyle: pedalStyle ?? this.pedalStyle,
        steeringMaxAngle: steeringMaxAngle ?? this.steeringMaxAngle,
        useGyro: useGyro ?? this.useGyro,
      );

  Map<String, dynamic> toJson() => {
        'buttonMode': buttonMode.name,
        'hapticFeedback': hapticFeedback,
        'repeatOnHold': repeatOnHold,
        'repeatIntervalMs': repeatIntervalMs,
        'sensitivity': sensitivity,
        'minValue': minValue,
        'maxValue': maxValue,
        'inverted': inverted,
        'deadZone': deadZone,
        'responseCurve': responseCurve.name,
        'gamepadAction': gamepadAction,
        'pedalStyle': pedalStyle.name,
        'steeringMaxAngle': steeringMaxAngle,
        'useGyro': useGyro,
      };

  factory ControlBehaviour.fromJson(Map<String, dynamic> j) => ControlBehaviour(
        buttonMode: ButtonMode.values.firstWhere(
          (e) => e.name == j['buttonMode'],
          orElse: () => ButtonMode.momentary,
        ),
        hapticFeedback: j['hapticFeedback'] as bool? ?? true,
        repeatOnHold: j['repeatOnHold'] as bool? ?? false,
        repeatIntervalMs: j['repeatIntervalMs'] as int? ?? 100,
        sensitivity: (j['sensitivity'] as num?)?.toDouble() ?? 1.0,
        minValue: (j['minValue'] as num?)?.toDouble() ?? -1.0,
        maxValue: (j['maxValue'] as num?)?.toDouble() ?? 1.0,
        inverted: j['inverted'] as bool? ?? false,
        deadZone: (j['deadZone'] as num?)?.toDouble() ?? 0.05,
        responseCurve: ResponseCurve.values.firstWhere(
          (e) => e.name == j['responseCurve'],
          orElse: () => ResponseCurve.linear,
        ),
        gamepadAction: j['gamepadAction'] as String?,
        pedalStyle: PedalStyle.values.firstWhere(
          (e) => e.name == j['pedalStyle'],
          orElse: () => PedalStyle.verticalSlider,
        ),
        steeringMaxAngle: (j['steeringMaxAngle'] as num?)?.toDouble(),
        useGyro: j['useGyro'] as bool? ?? false,
      );

  /// Process raw input value: applies dead zone, sensitivity, curve, inversion, and clamping.
  double process(double input) {
    if (input.abs() < deadZone) return 0.0;
    final sign = input.isNegative ? -1.0 : 1.0;
    double mag = (input.abs() - deadZone) / (1.0 - deadZone);
    switch (responseCurve) {
      case ResponseCurve.quadratic:
        mag = mag * mag;
        break;
      case ResponseCurve.cubic:
        mag = mag * mag * mag;
        break;
      case ResponseCurve.exponential:
        mag = (mag * mag * 0.7) + (mag * 0.3);
        break;
      case ResponseCurve.linear:
        break;
    }
    double result = sign * mag * sensitivity;
    if (inverted) {
      result = -result;
    }
    return result.clamp(minValue, maxValue);
  }
}

// ── Control definition ───────────────────────────────────────────────────────

class ControlDefinition {
  final String id;
  final ControlType type;
  final double nx; // x / canvasWidth
  final double ny; // y / canvasHeight
  final double nw; // width / canvasWidth
  final double nh; // height / canvasHeight
  final double rotation; // degrees
  final int zOrder;
  final bool locked;
  final ControlAppearance appearance;
  final ControlBehaviour behaviour;

  const ControlDefinition({
    required this.id,
    required this.type,
    required this.nx,
    required this.ny,
    required this.nw,
    required this.nh,
    this.rotation = 0.0,
    this.zOrder = 0,
    this.locked = false,
    required this.appearance,
    required this.behaviour,
  });

  ControlDefinition copyWith({
    String? id,
    ControlType? type,
    double? nx,
    double? ny,
    double? nw,
    double? nh,
    double? rotation,
    int? zOrder,
    bool? locked,
    ControlAppearance? appearance,
    ControlBehaviour? behaviour,
  }) =>
      ControlDefinition(
        id: id ?? this.id,
        type: type ?? this.type,
        nx: nx ?? this.nx,
        ny: ny ?? this.ny,
        nw: nw ?? this.nw,
        nh: nh ?? this.nh,
        rotation: rotation ?? this.rotation,
        zOrder: zOrder ?? this.zOrder,
        locked: locked ?? this.locked,
        appearance: appearance ?? this.appearance,
        behaviour: behaviour ?? this.behaviour,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'nx': nx,
        'ny': ny,
        'nw': nw,
        'nh': nh,
        'rotation': rotation,
        'zOrder': zOrder,
        'locked': locked,
        'appearance': appearance.toJson(),
        'behaviour': behaviour.toJson(),
      };

  factory ControlDefinition.fromJson(Map<String, dynamic> j) =>
      ControlDefinition(
        id: j['id'] as String,
        type: ControlType.values.firstWhere(
          (e) => e.name == j['type'],
          orElse: () => ControlType.customButton,
        ),
        nx: (j['nx'] as num).toDouble(),
        ny: (j['ny'] as num).toDouble(),
        nw: (j['nw'] as num).toDouble(),
        nh: (j['nh'] as num).toDouble(),
        rotation: (j['rotation'] as num?)?.toDouble() ?? 0.0,
        zOrder: j['zOrder'] as int? ?? 0,
        locked: j['locked'] as bool? ?? false,
        appearance:
            ControlAppearance.fromJson(j['appearance'] as Map<String, dynamic>),
        behaviour:
            ControlBehaviour.fromJson(j['behaviour'] as Map<String, dynamic>),
      );
}

// ── Layout Model ─────────────────────────────────────────────────────────────

class LayoutModel {
  static const int currentVersion = 1;

  static const List<String> defaultControllerIds = [
    'classic_gamepad',
    'racing_controller',
    'fps_controller',
  ];

  static const List<String> coreLayoutIds = [
    'classic_gamepad',
    'racing_controller',
    'fps_controller',
    'custom_layout',
  ];

  static const Set<String> legacyPresetIds = {
    'custom_layout',
    'f1_manual',
    'f1_gyro',
    'f1_auto',
    'f1_pro_cockpit',
    'xbox_classic',
    'ps5_classic',
    'minimal_racing',
    'left_handed',
  };

  final int version;
  final String id;
  final String name;
  final String? description;
  final bool isDefault;
  final String? templateId;
  final List<ControlDefinition> controls;
  final DateTime createdAt;
  final DateTime updatedAt;

  const LayoutModel({
    this.version = currentVersion,
    required this.id,
    required this.name,
    this.description,
    this.isDefault = false,
    this.templateId,
    required this.controls,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isBuiltInDefault => isDefault || defaultControllerIds.contains(id);

  bool get isLegacyPreset => legacyPresetIds.contains(id);

  LayoutModel copyWith({
    String? id,
    String? name,
    String? description,
    bool? isDefault,
    String? templateId,
    List<ControlDefinition>? controls,
    DateTime? updatedAt,
  }) =>
      LayoutModel(
        version: version,
        id: id ?? this.id,
        name: name ?? this.name,
        description: description ?? this.description,
        isDefault: isDefault ?? this.isDefault,
        templateId: templateId ?? this.templateId,
        controls: controls ?? this.controls,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  Map<String, dynamic> toJson() => {
        'version': version,
        'id': id,
        'name': name,
        if (description != null) 'description': description,
        'isDefault': isDefault,
        if (templateId != null) 'templateId': templateId,
        'controls': controls.map((c) => c.toJson()).toList(),
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory LayoutModel.fromJson(Map<String, dynamic> j) {
    final v = j['version'] as int? ?? 1;
    if (v > currentVersion) {
      throw FormatException(
          'Layout version $v is newer than supported $currentVersion');
    }
    final rawControls = j['controls'];
    final controls = <ControlDefinition>[];
    if (rawControls is List) {
      for (final item in rawControls) {
        if (item is Map<String, dynamic>) {
          try {
            controls.add(ControlDefinition.fromJson(item));
          } catch (_) {
            // Ignore malformed individual controls
          }
        }
      }
    }
    DateTime parseDate(dynamic d) {
      if (d is String) {
        try {
          return DateTime.parse(d);
        } catch (_) {}
      }
      return DateTime.now();
    }

    final parsedId =
        j['id'] as String? ?? 'custom_${DateTime.now().millisecondsSinceEpoch}';
    return LayoutModel(
      version: v,
      id: parsedId,
      name: j['name'] as String? ?? 'Custom Layout',
      description: j['description'] as String?,
      isDefault:
          j['isDefault'] as bool? ?? defaultControllerIds.contains(parsedId),
      templateId: j['templateId'] as String?,
      controls: controls,
      createdAt: parseDate(j['createdAt']),
      updatedAt: parseDate(j['updatedAt']),
    );
  }

  // ── Default Universal Layout ───────────────────────────────────────────────
  static LayoutModel defaultLayout() => classicGamepad();

  /// Returns a factory copy for any built-in layout ID, or null if unknown.
  static LayoutModel? factoryById(String? id) {
    switch (id) {
      case 'classic_gamepad':
        return classicGamepad();
      case 'racing_controller':
        return racingController();
      case 'fps_controller':
        return fpsController();
      case 'custom_layout':
        return customLayout();
      case 'f1_manual':
        return f1Manual();
      case 'f1_gyro':
        return f1GyroMotion();
      case 'f1_auto':
        return f1Automatic();
      case 'f1_pro_cockpit':
        return f1ProCockpit();
      case 'xbox_classic':
        return xboxClassic();
      case 'ps5_classic':
        return ps5Classic();
      case 'minimal_racing':
        return minimalRacing();
      case 'left_handed':
        return leftHanded();
      default:
        return null;
    }
  }

  // Backward compatibility alias
  static LayoutModel f1RacingCockpit() => racingController();

  // ══════════════════════════════════════════════════════════════════════════
  // PRIMARY UNIVERSAL CONTROLLER PRESETS (4 Core Layouts)
  // ══════════════════════════════════════════════════════════════════════════

  // ── 1. Classic Gamepad (Universal Xbox-style: GTA V, Action, All PC Games) ─
  static LayoutModel classicGamepad() {
    final now = DateTime.now();
    return LayoutModel(
      id: 'classic_gamepad',
      name: 'Classic Gamepad',
      description: 'Dual sticks, triggers & ABXY for GTA V, Action & PC games.',
      isDefault: true,
      createdAt: now,
      updatedAt: now,
      controls: [
        // Left Trigger & Bumper
        const ControlDefinition(
          id: 'cg_lt',
          type: ControlType.btnL2,
          nx: 0.04,
          ny: 0.05,
          nw: 0.14,
          nh: 0.13,
          appearance: ControlAppearance(
            label: 'LT',
            foregroundColor: Color(0xFF9EA8BD),
            backgroundColor: Color(0xFF181D2B),
            borderColor: Color(0xFF2E3850),
            shape: ControlShape.pill,
          ),
          behaviour: ControlBehaviour(gamepadAction: 'axis_brake'),
        ),
        const ControlDefinition(
          id: 'cg_lb',
          type: ControlType.btnLb,
          nx: 0.20,
          ny: 0.05,
          nw: 0.12,
          nh: 0.11,
          appearance: ControlAppearance(
            label: 'LB',
            foregroundColor: Color(0xFF4F8BFF),
            backgroundColor: Color(0xFF181D2B),
            borderColor: Color(0xFF2E3850),
            shape: ControlShape.roundedRectangle,
          ),
          behaviour: ControlBehaviour(gamepadAction: 'btn_lb'),
        ),
        // View & Menu
        const ControlDefinition(
          id: 'cg_back',
          type: ControlType.btnBack,
          nx: 0.38,
          ny: 0.05,
          nw: 0.10,
          nh: 0.10,
          appearance: ControlAppearance(
            label: 'VIEW',
            fontSize: 11,
            foregroundColor: Color(0xFF9EA8BD),
            backgroundColor: Color(0xFF181D2B),
            borderColor: Color(0xFF2E3850),
            shape: ControlShape.roundedRectangle,
          ),
          behaviour: ControlBehaviour(gamepadAction: 'btn_back'),
        ),
        const ControlDefinition(
          id: 'cg_start',
          type: ControlType.btnStart,
          nx: 0.52,
          ny: 0.05,
          nw: 0.10,
          nh: 0.10,
          appearance: ControlAppearance(
            label: 'MENU',
            fontSize: 11,
            foregroundColor: Color(0xFFF4F6FA),
            backgroundColor: Color(0xFF181D2B),
            borderColor: Color(0xFF2E3850),
            shape: ControlShape.roundedRectangle,
          ),
          behaviour: ControlBehaviour(gamepadAction: 'btn_start'),
        ),
        // Right Bumper & Trigger
        const ControlDefinition(
          id: 'cg_rb',
          type: ControlType.btnRb,
          nx: 0.68,
          ny: 0.05,
          nw: 0.12,
          nh: 0.11,
          appearance: ControlAppearance(
            label: 'RB',
            foregroundColor: Color(0xFF4F8BFF),
            backgroundColor: Color(0xFF181D2B),
            borderColor: Color(0xFF2E3850),
            shape: ControlShape.roundedRectangle,
          ),
          behaviour: ControlBehaviour(gamepadAction: 'btn_rb'),
        ),
        const ControlDefinition(
          id: 'cg_rt',
          type: ControlType.btnR2,
          nx: 0.82,
          ny: 0.05,
          nw: 0.14,
          nh: 0.13,
          appearance: ControlAppearance(
            label: 'RT',
            foregroundColor: Color(0xFF10B981),
            backgroundColor: Color(0xFF181D2B),
            borderColor: Color(0xFF2E3850),
            shape: ControlShape.pill,
          ),
          behaviour: ControlBehaviour(gamepadAction: 'axis_throttle'),
        ),
        // Left Analog Stick (Full X/Y)
        const ControlDefinition(
          id: 'cg_ls',
          type: ControlType.joystickLeft,
          nx: 0.05,
          ny: 0.25,
          nw: 0.20,
          nh: 0.36,
          appearance: ControlAppearance(
            label: 'LS',
            foregroundColor: Color(0xFF4F8BFF),
            backgroundColor: Color(0xFF141824),
            borderColor: Color(0xFF2E3850),
            shape: ControlShape.circle,
          ),
          behaviour: ControlBehaviour(gamepadAction: 'axis_left_stick'),
        ),
        // 4-Way D-Pad
        const ControlDefinition(
          id: 'cg_dpad',
          type: ControlType.dpadGroup,
          nx: 0.18,
          ny: 0.63,
          nw: 0.18,
          nh: 0.32,
          appearance: ControlAppearance(
            foregroundColor: Color(0xFF4F8BFF),
            backgroundColor: Color(0xFF141824),
            borderColor: Color(0xFF2E3850),
          ),
          behaviour: ControlBehaviour(gamepadAction: 'dpad'),
        ),
        // Right ABXY Cluster
        const ControlDefinition(
          id: 'cg_abxy',
          type: ControlType.abxyGroup,
          nx: 0.75,
          ny: 0.23,
          nw: 0.20,
          nh: 0.36,
          appearance: ControlAppearance(
            label: 'ABXY',
            backgroundColor: Color(0xFF141824),
            borderColor: Color(0xFF2E3850),
          ),
          behaviour: ControlBehaviour(gamepadAction: 'abxy'),
        ),
        // Right Analog Stick (Full X/Y Look/Aim)
        const ControlDefinition(
          id: 'cg_rs',
          type: ControlType.joystickRight,
          nx: 0.64,
          ny: 0.61,
          nw: 0.18,
          nh: 0.34,
          appearance: ControlAppearance(
            label: 'RS',
            foregroundColor: Color(0xFF22D3EE),
            backgroundColor: Color(0xFF141824),
            borderColor: Color(0xFF2E3850),
            shape: ControlShape.circle,
          ),
          behaviour: ControlBehaviour(gamepadAction: 'axis_right_stick'),
        ),
      ],
    );
  }

  // ── 2. Racing Controller (Forza, F1, Assetto Corsa) ────────────────────────
  static LayoutModel racingController() {
    final now = DateTime.now();
    return LayoutModel(
      id: 'racing_controller',
      name: 'Racing Controller',
      description: 'Steering wheel, analog gas/brake pedals & gear paddles.',
      isDefault: true,
      createdAt: now,
      updatedAt: now,
      controls: [
        // Top-left Handbrake (B) & View
        const ControlDefinition(
          id: 'rc_handbrake',
          type: ControlType.btnB,
          nx: 0.04,
          ny: 0.05,
          nw: 0.12,
          nh: 0.12,
          appearance: ControlAppearance(
            label: 'HANDBRAKE',
            fontSize: 10,
            foregroundColor: Color(0xFFF59E0B),
            backgroundColor: Color(0xFF181D2B),
            borderColor: Color(0xFF2E3850),
            shape: ControlShape.roundedRectangle,
          ),
          behaviour: ControlBehaviour(gamepadAction: 'btn_b'),
        ),
        const ControlDefinition(
          id: 'rc_view',
          type: ControlType.btnBack,
          nx: 0.18,
          ny: 0.05,
          nw: 0.10,
          nh: 0.11,
          appearance: ControlAppearance(
            label: 'VIEW',
            fontSize: 10,
            foregroundColor: Color(0xFF9EA8BD),
            backgroundColor: Color(0xFF181D2B),
            borderColor: Color(0xFF2E3850),
          ),
          behaviour: ControlBehaviour(gamepadAction: 'btn_back'),
        ),
        // Gear Down & Gear Up
        const ControlDefinition(
          id: 'rc_gear_down',
          type: ControlType.gearDown,
          nx: 0.35,
          ny: 0.05,
          nw: 0.14,
          nh: 0.11,
          appearance: ControlAppearance(
            label: 'GEAR ▼',
            fontSize: 11,
            foregroundColor: Color(0xFFF59E0B),
            backgroundColor: Color(0xFF181D2B),
            borderColor: Color(0xFF2E3850),
          ),
          behaviour: ControlBehaviour(gamepadAction: 'btn_gear_down'),
        ),
        const ControlDefinition(
          id: 'rc_gear_up',
          type: ControlType.gearUp,
          nx: 0.51,
          ny: 0.05,
          nw: 0.14,
          nh: 0.11,
          appearance: ControlAppearance(
            label: 'GEAR ▲',
            fontSize: 11,
            foregroundColor: Color(0xFF4F8BFF),
            backgroundColor: Color(0xFF181D2B),
            borderColor: Color(0xFF2E3850),
          ),
          behaviour: ControlBehaviour(gamepadAction: 'btn_gear_up'),
        ),
        // Camera & Pause
        const ControlDefinition(
          id: 'rc_camera',
          type: ControlType.camera,
          nx: 0.71,
          ny: 0.05,
          nw: 0.11,
          nh: 0.11,
          appearance: ControlAppearance(
            label: 'CAM',
            fontSize: 11,
            foregroundColor: Color(0xFF22D3EE),
            backgroundColor: Color(0xFF181D2B),
            borderColor: Color(0xFF2E3850),
          ),
          behaviour: ControlBehaviour(gamepadAction: 'btn_camera'),
        ),
        const ControlDefinition(
          id: 'rc_pause',
          type: ControlType.btnStart,
          nx: 0.84,
          ny: 0.05,
          nw: 0.12,
          nh: 0.11,
          appearance: ControlAppearance(
            label: 'MENU',
            fontSize: 11,
            foregroundColor: Color(0xFFF4F6FA),
            backgroundColor: Color(0xFF181D2B),
            borderColor: Color(0xFF2E3850),
          ),
          behaviour: ControlBehaviour(gamepadAction: 'btn_start'),
        ),
        // Left: Steering Wheel (touch & optional gyro)
        const ControlDefinition(
          id: 'rc_wheel',
          type: ControlType.steeringWheel,
          nx: 0.04,
          ny: 0.22,
          nw: 0.28,
          nh: 0.68,
          appearance: ControlAppearance(
            label: 'STEER',
            foregroundColor: Color(0xFF4F8BFF),
            backgroundColor: Color(0xFF141824),
            borderColor: Color(0xFF2E3850),
          ),
          behaviour:
              ControlBehaviour(gamepadAction: 'axis_steer', useGyro: true),
        ),
        // Center: Racing Telemetry Display
        const ControlDefinition(
          id: 'rc_dash',
          type: ControlType.centralDashboard,
          nx: 0.35,
          ny: 0.20,
          nw: 0.30,
          nh: 0.54,
          appearance: ControlAppearance(
            backgroundColor: Color(0xFF121621),
            borderColor: Color(0xFF262D40),
            cornerRadius: 14.0,
          ),
          behaviour: ControlBehaviour(),
        ),
        // Center-Bottom Quick Action Buttons (Nitro / DRS & Rewind)
        const ControlDefinition(
          id: 'rc_nitro',
          type: ControlType.btnA,
          nx: 0.35,
          ny: 0.78,
          nw: 0.14,
          nh: 0.15,
          appearance: ControlAppearance(
            label: 'NITRO / A',
            fontSize: 10,
            foregroundColor: Color(0xFF10B981),
            backgroundColor: Color(0xFF181D2B),
            borderColor: Color(0xFF2E3850),
            shape: ControlShape.roundedRectangle,
          ),
          behaviour: ControlBehaviour(gamepadAction: 'btn_a'),
        ),
        const ControlDefinition(
          id: 'rc_rewind',
          type: ControlType.btnX,
          nx: 0.51,
          ny: 0.78,
          nw: 0.14,
          nh: 0.15,
          appearance: ControlAppearance(
            label: 'REWIND / X',
            fontSize: 10,
            foregroundColor: Color(0xFF4F8BFF),
            backgroundColor: Color(0xFF181D2B),
            borderColor: Color(0xFF2E3850),
            shape: ControlShape.roundedRectangle,
          ),
          behaviour: ControlBehaviour(gamepadAction: 'btn_x'),
        ),
        // Right: Brake & Gas Pedals
        const ControlDefinition(
          id: 'rc_brake',
          type: ControlType.brakePedalV,
          nx: 0.69,
          ny: 0.21,
          nw: 0.12,
          nh: 0.72,
          appearance: ControlAppearance(
            label: 'BRAKE',
            foregroundColor: Color(0xFFEF4444),
            backgroundColor: Color(0xFF141824),
            borderColor: Color(0xFF2E3850),
          ),
          behaviour: ControlBehaviour(
            minValue: 0.0,
            maxValue: 1.0,
            gamepadAction: 'axis_brake',
            pedalStyle: PedalStyle.verticalSlider,
          ),
        ),
        const ControlDefinition(
          id: 'rc_gas',
          type: ControlType.throttlePedalV,
          nx: 0.84,
          ny: 0.21,
          nw: 0.12,
          nh: 0.72,
          appearance: ControlAppearance(
            label: 'GAS',
            foregroundColor: Color(0xFF10B981),
            backgroundColor: Color(0xFF141824),
            borderColor: Color(0xFF2E3850),
          ),
          behaviour: ControlBehaviour(
            minValue: 0.0,
            maxValue: 1.0,
            gamepadAction: 'axis_throttle',
            pedalStyle: PedalStyle.verticalSlider,
          ),
        ),
      ],
    );
  }

  // ── 3. FPS Controller (Dual sticks, Aim LT, Fire RT, Reload, Jump, Crouch) ─
  static LayoutModel fpsController() {
    final now = DateTime.now();
    return LayoutModel(
      id: 'fps_controller',
      name: 'FPS Controller',
      description: 'Fast move & aim sticks with Aim (LT), Shoot (RT) & Reload.',
      isDefault: true,
      createdAt: now,
      updatedAt: now,
      controls: [
        // Top Triggers & Bumpers
        const ControlDefinition(
          id: 'fps_aim',
          type: ControlType.btnL2,
          nx: 0.04,
          ny: 0.05,
          nw: 0.15,
          nh: 0.15,
          appearance: ControlAppearance(
            label: 'AIM (LT)',
            fontSize: 12,
            foregroundColor: Color(0xFF22D3EE),
            backgroundColor: Color(0xFF181D2B),
            borderColor: Color(0xFF2E3850),
            shape: ControlShape.pill,
          ),
          behaviour: ControlBehaviour(gamepadAction: 'axis_brake'),
        ),
        const ControlDefinition(
          id: 'fps_tactical',
          type: ControlType.btnLb,
          nx: 0.21,
          ny: 0.05,
          nw: 0.12,
          nh: 0.12,
          appearance: ControlAppearance(
            label: 'TAC (LB)',
            fontSize: 10,
            foregroundColor: Color(0xFF9EA8BD),
            backgroundColor: Color(0xFF181D2B),
            borderColor: Color(0xFF2E3850),
          ),
          behaviour: ControlBehaviour(gamepadAction: 'btn_lb'),
        ),
        const ControlDefinition(
          id: 'fps_score',
          type: ControlType.btnBack,
          nx: 0.39,
          ny: 0.05,
          nw: 0.10,
          nh: 0.10,
          appearance: ControlAppearance(
            label: 'SCORE',
            fontSize: 10,
            foregroundColor: Color(0xFF9EA8BD),
            backgroundColor: Color(0xFF181D2B),
            borderColor: Color(0xFF2E3850),
          ),
          behaviour: ControlBehaviour(gamepadAction: 'btn_back'),
        ),
        const ControlDefinition(
          id: 'fps_menu',
          type: ControlType.btnStart,
          nx: 0.51,
          ny: 0.05,
          nw: 0.10,
          nh: 0.10,
          appearance: ControlAppearance(
            label: 'MENU',
            fontSize: 10,
            foregroundColor: Color(0xFFF4F6FA),
            backgroundColor: Color(0xFF181D2B),
            borderColor: Color(0xFF2E3850),
          ),
          behaviour: ControlBehaviour(gamepadAction: 'btn_start'),
        ),
        const ControlDefinition(
          id: 'fps_lethal',
          type: ControlType.btnRb,
          nx: 0.67,
          ny: 0.05,
          nw: 0.12,
          nh: 0.12,
          appearance: ControlAppearance(
            label: 'LETHAL (RB)',
            fontSize: 10,
            foregroundColor: Color(0xFFF59E0B),
            backgroundColor: Color(0xFF181D2B),
            borderColor: Color(0xFF2E3850),
          ),
          behaviour: ControlBehaviour(gamepadAction: 'btn_rb'),
        ),
        const ControlDefinition(
          id: 'fps_fire',
          type: ControlType.btnR2,
          nx: 0.81,
          ny: 0.05,
          nw: 0.15,
          nh: 0.15,
          appearance: ControlAppearance(
            label: 'FIRE (RT)',
            fontSize: 12,
            foregroundColor: Color(0xFFEF4444),
            backgroundColor: Color(0xFF181D2B),
            borderColor: Color(0xFF4C1D1D),
            shape: ControlShape.pill,
          ),
          behaviour: ControlBehaviour(gamepadAction: 'axis_throttle'),
        ),
        // Left Move Stick, Sprint & D-Pad
        const ControlDefinition(
          id: 'fps_move',
          type: ControlType.joystickLeft,
          nx: 0.05,
          ny: 0.25,
          nw: 0.22,
          nh: 0.42,
          appearance: ControlAppearance(
            label: 'MOVE',
            foregroundColor: Color(0xFF4F8BFF),
            backgroundColor: Color(0xFF141824),
            borderColor: Color(0xFF2E3850),
            shape: ControlShape.circle,
          ),
          behaviour: ControlBehaviour(gamepadAction: 'axis_left_stick'),
        ),
        const ControlDefinition(
          id: 'fps_sprint',
          type: ControlType.btnL3,
          nx: 0.05,
          ny: 0.72,
          nw: 0.12,
          nh: 0.16,
          appearance: ControlAppearance(
            label: 'SPRINT',
            fontSize: 10,
            foregroundColor: Color(0xFF10B981),
            backgroundColor: Color(0xFF181D2B),
            borderColor: Color(0xFF2E3850),
            shape: ControlShape.roundedRectangle,
          ),
          behaviour: ControlBehaviour(gamepadAction: 'btn_l3'),
        ),
        const ControlDefinition(
          id: 'fps_dpad',
          type: ControlType.dpadGroup,
          nx: 0.19,
          ny: 0.69,
          nw: 0.15,
          nh: 0.27,
          appearance: ControlAppearance(
            foregroundColor: Color(0xFF4F8BFF),
            backgroundColor: Color(0xFF141824),
            borderColor: Color(0xFF2E3850),
          ),
          behaviour: ControlBehaviour(gamepadAction: 'dpad'),
        ),
        // Right Aim Stick + Surrounding Action Arc
        const ControlDefinition(
          id: 'fps_look',
          type: ControlType.joystickRight,
          nx: 0.61,
          ny: 0.26,
          nw: 0.22,
          nh: 0.42,
          appearance: ControlAppearance(
            label: 'AIM',
            foregroundColor: Color(0xFF22D3EE),
            backgroundColor: Color(0xFF141824),
            borderColor: Color(0xFF2E3850),
            shape: ControlShape.circle,
          ),
          behaviour: ControlBehaviour(gamepadAction: 'axis_right_stick'),
        ),
        const ControlDefinition(
          id: 'fps_reload',
          type: ControlType.btnX,
          nx: 0.86,
          ny: 0.25,
          nw: 0.10,
          nh: 0.18,
          appearance: ControlAppearance(
            label: 'RELOAD',
            fontSize: 9,
            foregroundColor: Color(0xFF4F8BFF),
            backgroundColor: Color(0xFF181D2B),
            borderColor: Color(0xFF2E3850),
            shape: ControlShape.circle,
          ),
          behaviour: ControlBehaviour(gamepadAction: 'btn_x'),
        ),
        const ControlDefinition(
          id: 'fps_jump',
          type: ControlType.btnA,
          nx: 0.86,
          ny: 0.46,
          nw: 0.10,
          nh: 0.18,
          appearance: ControlAppearance(
            label: 'JUMP',
            fontSize: 9,
            foregroundColor: Color(0xFF10B981),
            backgroundColor: Color(0xFF181D2B),
            borderColor: Color(0xFF2E3850),
            shape: ControlShape.circle,
          ),
          behaviour: ControlBehaviour(gamepadAction: 'btn_a'),
        ),
        const ControlDefinition(
          id: 'fps_crouch',
          type: ControlType.btnB,
          nx: 0.86,
          ny: 0.67,
          nw: 0.10,
          nh: 0.18,
          appearance: ControlAppearance(
            label: 'CROUCH',
            fontSize: 9,
            foregroundColor: Color(0xFFEF4444),
            backgroundColor: Color(0xFF181D2B),
            borderColor: Color(0xFF2E3850),
            shape: ControlShape.circle,
          ),
          behaviour: ControlBehaviour(gamepadAction: 'btn_b'),
        ),
        const ControlDefinition(
          id: 'fps_swap',
          type: ControlType.btnY,
          nx: 0.74,
          ny: 0.72,
          nw: 0.10,
          nh: 0.18,
          appearance: ControlAppearance(
            label: 'SWAP',
            fontSize: 9,
            foregroundColor: Color(0xFFF59E0B),
            backgroundColor: Color(0xFF181D2B),
            borderColor: Color(0xFF2E3850),
            shape: ControlShape.circle,
          ),
          behaviour: ControlBehaviour(gamepadAction: 'btn_y'),
        ),
        const ControlDefinition(
          id: 'fps_melee',
          type: ControlType.btnR3,
          nx: 0.61,
          ny: 0.72,
          nw: 0.11,
          nh: 0.18,
          appearance: ControlAppearance(
            label: 'MELEE',
            fontSize: 9,
            foregroundColor: Color(0xFF9EA8BD),
            backgroundColor: Color(0xFF181D2B),
            borderColor: Color(0xFF2E3850),
            shape: ControlShape.roundedRectangle,
          ),
          behaviour: ControlBehaviour(gamepadAction: 'btn_r3'),
        ),
      ],
    );
  }

  // ── 4. Custom Layout (User-Customizable Starter) ───────────────────────────
  static LayoutModel customLayout() {
    final now = DateTime.now();
    return LayoutModel(
      id: 'custom_layout',
      name: 'Custom Layout',
      description: 'Personalize every stick, trigger & button to fit any game.',
      createdAt: now,
      updatedAt: now,
      controls: [
        const ControlDefinition(
          id: 'cl_lt',
          type: ControlType.btnL2,
          nx: 0.05,
          ny: 0.06,
          nw: 0.14,
          nh: 0.13,
          appearance: ControlAppearance(
            label: 'LT',
            foregroundColor: Color(0xFF9EA8BD),
            backgroundColor: Color(0xFF181D2B),
            borderColor: Color(0xFF2E3850),
            shape: ControlShape.pill,
          ),
          behaviour: ControlBehaviour(gamepadAction: 'axis_brake'),
        ),
        const ControlDefinition(
          id: 'cl_rt',
          type: ControlType.btnR2,
          nx: 0.81,
          ny: 0.06,
          nw: 0.14,
          nh: 0.13,
          appearance: ControlAppearance(
            label: 'RT',
            foregroundColor: Color(0xFF10B981),
            backgroundColor: Color(0xFF181D2B),
            borderColor: Color(0xFF2E3850),
            shape: ControlShape.pill,
          ),
          behaviour: ControlBehaviour(gamepadAction: 'axis_throttle'),
        ),
        const ControlDefinition(
          id: 'cl_back',
          type: ControlType.btnBack,
          nx: 0.39,
          ny: 0.06,
          nw: 0.10,
          nh: 0.11,
          appearance: ControlAppearance(
            label: 'VIEW',
            fontSize: 10,
            foregroundColor: Color(0xFF9EA8BD),
            backgroundColor: Color(0xFF181D2B),
            borderColor: Color(0xFF2E3850),
          ),
          behaviour: ControlBehaviour(gamepadAction: 'btn_back'),
        ),
        const ControlDefinition(
          id: 'cl_start',
          type: ControlType.btnStart,
          nx: 0.51,
          ny: 0.06,
          nw: 0.10,
          nh: 0.11,
          appearance: ControlAppearance(
            label: 'MENU',
            fontSize: 10,
            foregroundColor: Color(0xFFF4F6FA),
            backgroundColor: Color(0xFF181D2B),
            borderColor: Color(0xFF2E3850),
          ),
          behaviour: ControlBehaviour(gamepadAction: 'btn_start'),
        ),
        const ControlDefinition(
          id: 'cl_ls',
          type: ControlType.joystickLeft,
          nx: 0.06,
          ny: 0.32,
          nw: 0.22,
          nh: 0.42,
          appearance: ControlAppearance(
            label: 'LS',
            foregroundColor: Color(0xFF4F8BFF),
            backgroundColor: Color(0xFF141824),
            borderColor: Color(0xFF2E3850),
            shape: ControlShape.circle,
          ),
          behaviour: ControlBehaviour(gamepadAction: 'axis_left_stick'),
        ),
        const ControlDefinition(
          id: 'cl_abxy',
          type: ControlType.abxyGroup,
          nx: 0.72,
          ny: 0.30,
          nw: 0.22,
          nh: 0.42,
          appearance: ControlAppearance(
            label: 'ABXY',
            backgroundColor: Color(0xFF141824),
            borderColor: Color(0xFF2E3850),
          ),
          behaviour: ControlBehaviour(gamepadAction: 'abxy'),
        ),
      ],
    );
  }

  // ── 1. F1 Manual Racing (Legacy Preserved) ─────────────────────────────────
  static LayoutModel f1Manual() {
    final now = DateTime.now();
    return LayoutModel(
      id: 'f1_manual',
      name: '1. F1 Manual Racing',
      createdAt: now,
      updatedAt: now,
      controls: [
        // Left Steering Wheel
        const ControlDefinition(
          id: 'wheel_man',
          type: ControlType.steeringWheel,
          nx: 0.02,
          ny: 0.20,
          nw: 0.28,
          nh: 0.62,
          appearance: ControlAppearance(label: 'STEER'),
          behaviour: ControlBehaviour(gamepadAction: 'axis_steer'),
        ),
        // Left Shoulder: LB Bumper (F1 25 Menu Left / Tab Left)
        const ControlDefinition(
          id: 'btn_lb_man',
          type: ControlType.btnLb,
          nx: 0.02,
          ny: 0.02,
          nw: 0.13,
          nh: 0.14,
          appearance: ControlAppearance(
            label: 'LB',
            foregroundColor: Color(0xFF00E5FF),
            shape: ControlShape.roundedRectangle,
          ),
          behaviour: ControlBehaviour(gamepadAction: 'btn_lb'),
        ),
        // Pit limiter (Left Top)
        const ControlDefinition(
          id: 'btn_pit_man',
          type: ControlType.pitLimiter,
          nx: 0.16,
          ny: 0.02,
          nw: 0.12,
          nh: 0.14,
          appearance: ControlAppearance(
              label: 'PIT', foregroundColor: Color(0xFFFFD600)),
          behaviour: ControlBehaviour(gamepadAction: 'btn_pit_limiter'),
        ),
        // Central Cockpit Dashboard
        const ControlDefinition(
          id: 'dash_center',
          type: ControlType.centralDashboard,
          nx: 0.31,
          ny: 0.16,
          nw: 0.38,
          nh: 0.68,
          appearance: ControlAppearance(
            backgroundColor: Color(0xFF0D0D11),
            borderColor: Color(0xFF22222A),
            cornerRadius: 16.0,
          ),
          behaviour: ControlBehaviour(),
        ),
        // Gear Up Paddle (Top left-center)
        const ControlDefinition(
          id: 'gearup_man',
          type: ControlType.gearUp,
          nx: 0.31,
          ny: 0.02,
          nw: 0.18,
          nh: 0.12,
          appearance: ControlAppearance(
              label: 'GEAR ▲', foregroundColor: Color(0xFF00E5FF)),
          behaviour: ControlBehaviour(gamepadAction: 'btn_gear_up'),
        ),
        // Gear Down Paddle (Top right-center)
        const ControlDefinition(
          id: 'geardown_man',
          type: ControlType.gearDown,
          nx: 0.51,
          ny: 0.02,
          nw: 0.18,
          nh: 0.12,
          appearance: ControlAppearance(
              label: 'GEAR ▼', foregroundColor: Color(0xFFFFB300)),
          behaviour: ControlBehaviour(gamepadAction: 'btn_gear_down'),
        ),
        // DRS Button (Bottom left-center)
        const ControlDefinition(
          id: 'drs_man',
          type: ControlType.drs,
          nx: 0.31,
          ny: 0.86,
          nw: 0.18,
          nh: 0.12,
          appearance: ControlAppearance(
              label: 'DRS ⚡', foregroundColor: Color(0xFF00E676)),
          behaviour: ControlBehaviour(gamepadAction: 'btn_drs'),
        ),
        // ERS Button (Bottom right-center)
        const ControlDefinition(
          id: 'ers_man',
          type: ControlType.ers,
          nx: 0.51,
          ny: 0.86,
          nw: 0.18,
          nh: 0.12,
          appearance: ControlAppearance(
              label: 'ERS ⚡', foregroundColor: Color(0xFFE040FB)),
          behaviour: ControlBehaviour(gamepadAction: 'btn_ers'),
        ),
        // Look Left (Bottom Left)
        const ControlDefinition(
          id: 'btn_look_l',
          type: ControlType.lookLeft,
          nx: 0.02,
          ny: 0.85,
          nw: 0.13,
          nh: 0.12,
          appearance: ControlAppearance(label: 'LOOK ◀'),
          behaviour: ControlBehaviour(gamepadAction: 'btn_look_left'),
        ),
        // Joint ABXY Button Cluster (Bottom Left-Mid)
        const ControlDefinition(
          id: 'abxy_man',
          type: ControlType.abxyGroup,
          nx: 0.16,
          ny: 0.84,
          nw: 0.13,
          nh: 0.14,
          appearance: ControlAppearance(label: 'ABXY'),
          behaviour: ControlBehaviour(gamepadAction: 'abxy'),
        ),
        // Flashback (Right Top-Mid)
        const ControlDefinition(
          id: 'btn_flash_man',
          type: ControlType.flashback,
          nx: 0.71,
          ny: 0.02,
          nw: 0.12,
          nh: 0.14,
          appearance: ControlAppearance(
              label: 'REWIND', foregroundColor: Color(0xFFFF9100)),
          behaviour: ControlBehaviour(gamepadAction: 'btn_flashback'),
        ),
        // Right Shoulder: RB Bumper (F1 25 Menu Right / Tab Right)
        const ControlDefinition(
          id: 'btn_rb_man',
          type: ControlType.btnRb,
          nx: 0.85,
          ny: 0.02,
          nw: 0.13,
          nh: 0.14,
          appearance: ControlAppearance(
            label: 'RB',
            foregroundColor: Color(0xFF00E5FF),
            shape: ControlShape.roundedRectangle,
          ),
          behaviour: ControlBehaviour(gamepadAction: 'btn_rb'),
        ),
        // Throttle Pedal (Right inner)
        const ControlDefinition(
          id: 'throttle_man',
          type: ControlType.throttlePedalV,
          nx: 0.72,
          ny: 0.18,
          nw: 0.12,
          nh: 0.66,
          appearance: ControlAppearance(
              label: 'GAS', foregroundColor: Color(0xFF00C853)),
          behaviour: ControlBehaviour(
            minValue: 0.0,
            maxValue: 1.0,
            gamepadAction: 'axis_throttle',
            pedalStyle: PedalStyle.verticalSlider,
          ),
        ),
        // Brake Pedal (Right outer)
        const ControlDefinition(
          id: 'brake_man',
          type: ControlType.brakePedalV,
          nx: 0.86,
          ny: 0.18,
          nw: 0.12,
          nh: 0.66,
          appearance: ControlAppearance(
              label: 'BRK', foregroundColor: Color(0xFFE53935)),
          behaviour: ControlBehaviour(
            minValue: 0.0,
            maxValue: 1.0,
            gamepadAction: 'axis_brake',
            pedalStyle: PedalStyle.verticalSlider,
          ),
        ),
      ],
    );
  }

  // ── 2. F1 Automatic Drive ──────────────────────────────────────────────────
  static LayoutModel f1Automatic() {
    final now = DateTime.now();
    return LayoutModel(
      id: 'f1_auto',
      name: '2. F1 Automatic Drive',
      createdAt: now,
      updatedAt: now,
      controls: [
        // Left: Analogue Steering Joystick (L3)
        const ControlDefinition(
          id: 'stick_auto',
          type: ControlType.joystickLeft,
          nx: 0.04,
          ny: 0.38,
          nw: 0.22,
          nh: 0.54,
          appearance: ControlAppearance(
              label: 'STEER / L3', shape: ControlShape.circle),
          behaviour: ControlBehaviour(gamepadAction: 'axis_steer'),
        ),
        // Left: D-Pad 4-way
        const ControlDefinition(
          id: 'dpad_auto',
          type: ControlType.dpadGroup,
          nx: 0.04,
          ny: 0.03,
          nw: 0.18,
          nh: 0.32,
          appearance: ControlAppearance(),
          behaviour: ControlBehaviour(gamepadAction: 'dpad'),
        ),
        // Centre: Central Cockpit Dashboard
        const ControlDefinition(
          id: 'dash_auto',
          type: ControlType.centralDashboard,
          nx: 0.28,
          ny: 0.16,
          nw: 0.42,
          nh: 0.68,
          appearance: ControlAppearance(
            backgroundColor: Color(0xFF0D0D11),
            borderColor: Color(0xFF22222A),
            cornerRadius: 16.0,
          ),
          behaviour: ControlBehaviour(),
        ),
        // Top Center: Back / View
        const ControlDefinition(
          id: 'btn_back_auto',
          type: ControlType.btnBack,
          nx: 0.30,
          ny: 0.02,
          nw: 0.18,
          nh: 0.11,
          appearance: ControlAppearance(
              label: '⧉ VIEW', shape: ControlShape.roundedRectangle),
          behaviour: ControlBehaviour(gamepadAction: 'btn_back'),
        ),
        // Top Center: Start / Menu / Enter
        const ControlDefinition(
          id: 'btn_start_auto',
          type: ControlType.btnStart,
          nx: 0.52,
          ny: 0.02,
          nw: 0.18,
          nh: 0.11,
          appearance: ControlAppearance(
              label: '☰ MENU', shape: ControlShape.roundedRectangle),
          behaviour: ControlBehaviour(gamepadAction: 'btn_start'),
        ),
        // Bottom: DRS & ERS
        const ControlDefinition(
          id: 'drs_auto',
          type: ControlType.drs,
          nx: 0.30,
          ny: 0.86,
          nw: 0.19,
          nh: 0.12,
          appearance: ControlAppearance(
              label: 'DRS ⚡', foregroundColor: Color(0xFF00E676)),
          behaviour: ControlBehaviour(gamepadAction: 'btn_drs'),
        ),
        const ControlDefinition(
          id: 'ers_auto',
          type: ControlType.ers,
          nx: 0.51,
          ny: 0.86,
          nw: 0.19,
          nh: 0.12,
          appearance: ControlAppearance(
              label: 'ERS ⚡', foregroundColor: Color(0xFFE040FB)),
          behaviour: ControlBehaviour(gamepadAction: 'btn_ers'),
        ),
        // Right: Full Joint ABXY Diamond Cluster
        const ControlDefinition(
          id: 'abxy_cluster_auto',
          type: ControlType.abxyGroup,
          nx: 0.74,
          ny: 0.02,
          nw: 0.22,
          nh: 0.30,
          appearance: ControlAppearance(label: 'ABXY'),
          behaviour: ControlBehaviour(gamepadAction: 'abxy'),
        ),
        // Right: Gas (Throttle) Pedal
        const ControlDefinition(
          id: 'throttle_auto',
          type: ControlType.throttlePedalV,
          nx: 0.73,
          ny: 0.36,
          nw: 0.12,
          nh: 0.58,
          appearance: ControlAppearance(
              label: 'GAS', foregroundColor: Color(0xFF00C853)),
          behaviour: ControlBehaviour(
            minValue: 0.0,
            maxValue: 1.0,
            gamepadAction: 'axis_throttle',
            pedalStyle: PedalStyle.verticalSlider,
          ),
        ),
        // Right: Brake Pedal
        const ControlDefinition(
          id: 'brake_auto',
          type: ControlType.brakePedalV,
          nx: 0.86,
          ny: 0.36,
          nw: 0.12,
          nh: 0.58,
          appearance: ControlAppearance(
              label: 'BRK', foregroundColor: Color(0xFFE53935)),
          behaviour: ControlBehaviour(
            minValue: 0.0,
            maxValue: 1.0,
            gamepadAction: 'axis_brake',
            pedalStyle: PedalStyle.verticalSlider,
          ),
        ),
      ],
    );
  }

  // ── 3. Pro Cockpit Rig ─────────────────────────────────────────────────────
  static LayoutModel f1ProCockpit() {
    final now = DateTime.now();
    return LayoutModel(
      id: 'f1_pro_cockpit',
      name: '3. Pro Cockpit Rig',
      createdAt: now,
      updatedAt: now,
      controls: [
        const ControlDefinition(
          id: 'wheel_pro',
          type: ControlType.steeringWheel,
          nx: 0.03,
          ny: 0.18,
          nw: 0.26,
          nh: 0.60,
          appearance: ControlAppearance(label: 'STEER'),
          behaviour: ControlBehaviour(gamepadAction: 'axis_steer'),
        ),
        const ControlDefinition(
          id: 'dash_pro',
          type: ControlType.centralDashboard,
          nx: 0.30,
          ny: 0.15,
          nw: 0.40,
          nh: 0.70,
          appearance: ControlAppearance(
            backgroundColor: Color(0xFF0A0A0E),
            borderColor: Color(0xFF1E1E26),
            cornerRadius: 16.0,
          ),
          behaviour: ControlBehaviour(),
        ),
        const ControlDefinition(
          id: 'gearup_pro',
          type: ControlType.gearUp,
          nx: 0.31,
          ny: 0.02,
          nw: 0.18,
          nh: 0.11,
          appearance: ControlAppearance(
              label: 'GEAR ▲', foregroundColor: Color(0xFF00E5FF)),
          behaviour: ControlBehaviour(gamepadAction: 'btn_gear_up'),
        ),
        const ControlDefinition(
          id: 'geardown_pro',
          type: ControlType.gearDown,
          nx: 0.51,
          ny: 0.02,
          nw: 0.18,
          nh: 0.11,
          appearance: ControlAppearance(
              label: 'GEAR ▼', foregroundColor: Color(0xFFFFB300)),
          behaviour: ControlBehaviour(gamepadAction: 'btn_gear_down'),
        ),
        const ControlDefinition(
          id: 'drs_pro',
          type: ControlType.drs,
          nx: 0.04,
          ny: 0.82,
          nw: 0.12,
          nh: 0.14,
          appearance: ControlAppearance(
              label: 'DRS', foregroundColor: Color(0xFF00E676)),
          behaviour: ControlBehaviour(gamepadAction: 'btn_drs'),
        ),
        const ControlDefinition(
          id: 'ers_pro',
          type: ControlType.ers,
          nx: 0.17,
          ny: 0.82,
          nw: 0.12,
          nh: 0.14,
          appearance: ControlAppearance(
              label: 'ERS', foregroundColor: Color(0xFFE040FB)),
          behaviour: ControlBehaviour(gamepadAction: 'btn_ers'),
        ),
        const ControlDefinition(
          id: 'throttle_pro',
          type: ControlType.throttlePedalV,
          nx: 0.72,
          ny: 0.20,
          nw: 0.12,
          nh: 0.65,
          appearance: ControlAppearance(
              label: 'GAS', foregroundColor: Color(0xFF00C853)),
          behaviour: ControlBehaviour(gamepadAction: 'axis_throttle'),
        ),
        const ControlDefinition(
          id: 'brake_pro',
          type: ControlType.brakePedalV,
          nx: 0.86,
          ny: 0.20,
          nw: 0.12,
          nh: 0.65,
          appearance: ControlAppearance(
              label: 'BRK', foregroundColor: Color(0xFFE53935)),
          behaviour: ControlBehaviour(gamepadAction: 'axis_brake'),
        ),
        const ControlDefinition(
          id: 'mfd_pro',
          type: ControlType.mfd,
          nx: 0.72,
          ny: 0.03,
          nw: 0.12,
          nh: 0.13,
          appearance: ControlAppearance(
              label: 'MFD', foregroundColor: Color(0xFF00E5FF)),
          behaviour: ControlBehaviour(gamepadAction: 'btn_mfd'),
        ),
        const ControlDefinition(
          id: 'flash_pro',
          type: ControlType.flashback,
          nx: 0.86,
          ny: 0.03,
          nw: 0.12,
          nh: 0.13,
          appearance: ControlAppearance(
              label: 'FLASH', foregroundColor: Color(0xFFFF9100)),
          behaviour: ControlBehaviour(gamepadAction: 'btn_flashback'),
        ),
      ],
    );
  }

  // ── 4. Xbox Gamepad Classic ────────────────────────────────────────────────
  static LayoutModel xboxClassic() {
    final now = DateTime.now();
    return LayoutModel(
      id: 'xbox_classic',
      name: '4. Xbox Gamepad Classic',
      createdAt: now,
      updatedAt: now,
      controls: [
        // Left Trigger LT (Brake) & Left Bumper LB (Gear Down)
        const ControlDefinition(
          id: 'xbox_lt',
          type: ControlType.btnL2,
          nx: 0.03,
          ny: 0.03,
          nw: 0.16,
          nh: 0.13,
          appearance:
              ControlAppearance(label: 'LT (BRK)', shape: ControlShape.pill),
          behaviour: ControlBehaviour(gamepadAction: 'axis_brake'),
        ),
        const ControlDefinition(
          id: 'xbox_lb',
          type: ControlType.btnLb,
          nx: 0.03,
          ny: 0.18,
          nw: 0.16,
          nh: 0.10,
          appearance: ControlAppearance(
              label: 'LB', shape: ControlShape.roundedRectangle),
          behaviour: ControlBehaviour(gamepadAction: 'btn_lb'),
        ),
        // Left Stick (Steering / L3)
        const ControlDefinition(
          id: 'xbox_stick_l',
          type: ControlType.joystickLeft,
          nx: 0.04,
          ny: 0.32,
          nw: 0.20,
          nh: 0.34,
          appearance:
              ControlAppearance(label: 'LS / L3', shape: ControlShape.circle),
          behaviour: ControlBehaviour(gamepadAction: 'axis_steer'),
        ),
        // D-Pad
        const ControlDefinition(
          id: 'xbox_dpad',
          type: ControlType.dpadGroup,
          nx: 0.05,
          ny: 0.68,
          nw: 0.18,
          nh: 0.30,
          appearance: ControlAppearance(),
          behaviour: ControlBehaviour(gamepadAction: 'dpad'),
        ),
        // Centre: Speed & Gear Display Gauges
        const ControlDefinition(
          id: 'xbox_dash',
          type: ControlType.centralDashboard,
          nx: 0.26,
          ny: 0.16,
          nw: 0.48,
          nh: 0.68,
          appearance: ControlAppearance(
            backgroundColor: Color(0xFF0D0D11),
            borderColor: Color(0xFF22222A),
            cornerRadius: 16.0,
          ),
          behaviour: ControlBehaviour(),
        ),
        // Centre Buttons: Back (View) & Start (Menu)
        const ControlDefinition(
          id: 'xbox_back',
          type: ControlType.btnBack,
          nx: 0.30,
          ny: 0.02,
          nw: 0.18,
          nh: 0.11,
          appearance: ControlAppearance(
              label: '⧉ VIEW', shape: ControlShape.roundedRectangle),
          behaviour: ControlBehaviour(gamepadAction: 'btn_back'),
        ),
        const ControlDefinition(
          id: 'xbox_start',
          type: ControlType.btnStart,
          nx: 0.52,
          ny: 0.02,
          nw: 0.18,
          nh: 0.11,
          appearance: ControlAppearance(
              label: '☰ MENU', shape: ControlShape.roundedRectangle),
          behaviour: ControlBehaviour(gamepadAction: 'btn_start'),
        ),
        // Right Trigger RT (Gas) & Right Bumper RB (Gear Up)
        const ControlDefinition(
          id: 'xbox_rt',
          type: ControlType.btnR2,
          nx: 0.81,
          ny: 0.03,
          nw: 0.16,
          nh: 0.13,
          appearance: ControlAppearance(
              label: 'RT (GAS)',
              foregroundColor: Color(0xFF00E676),
              shape: ControlShape.pill),
          behaviour: ControlBehaviour(gamepadAction: 'axis_throttle'),
        ),
        const ControlDefinition(
          id: 'xbox_rb',
          type: ControlType.btnRb,
          nx: 0.81,
          ny: 0.18,
          nw: 0.16,
          nh: 0.10,
          appearance: ControlAppearance(
              label: 'RB',
              foregroundColor: Color(0xFF00E5FF),
              shape: ControlShape.roundedRectangle),
          behaviour: ControlBehaviour(gamepadAction: 'btn_rb'),
        ),
        // Joint ABXY Diamond Cluster (Right Upper)
        const ControlDefinition(
          id: 'xbox_abxy_group',
          type: ControlType.abxyGroup,
          nx: 0.77,
          ny: 0.30,
          nw: 0.20,
          nh: 0.34,
          appearance: ControlAppearance(label: 'ABXY'),
          behaviour: ControlBehaviour(gamepadAction: 'abxy'),
        ),
        // Right Stick (RS / R3 / Look)
        const ControlDefinition(
          id: 'xbox_stick_r',
          type: ControlType.joystickRight,
          nx: 0.77,
          ny: 0.66,
          nw: 0.19,
          nh: 0.32,
          appearance:
              ControlAppearance(label: 'RS / R3', shape: ControlShape.circle),
          behaviour: ControlBehaviour(gamepadAction: 'look'),
        ),
      ],
    );
  }

  // ── 2. PS5 Classic Controller ──────────────────────────────────────────────
  static LayoutModel ps5Classic() {
    final now = DateTime.now();
    return LayoutModel(
      id: 'ps5_classic',
      name: 'PS5 Classic',
      createdAt: now,
      updatedAt: now,
      controls: [
        // L1 & L2 Triggers (Top left)
        const ControlDefinition(
          id: 'ps5_l2',
          type: ControlType.btnL2,
          nx: 0.03,
          ny: 0.03,
          nw: 0.16,
          nh: 0.13,
          appearance:
              ControlAppearance(label: 'L2 (BRK)', shape: ControlShape.pill),
          behaviour: ControlBehaviour(gamepadAction: 'axis_brake'),
        ),
        const ControlDefinition(
          id: 'ps5_l1',
          type: ControlType.btnL1,
          nx: 0.03,
          ny: 0.18,
          nw: 0.16,
          nh: 0.10,
          appearance: ControlAppearance(
              label: 'L1 (GEAR ▼)', shape: ControlShape.roundedRectangle),
          behaviour: ControlBehaviour(gamepadAction: 'btn_gear_down'),
        ),
        // PS5 D-Pad (Left upper/mid)
        const ControlDefinition(
          id: 'ps5_dpad',
          type: ControlType.dpadGroup,
          nx: 0.03,
          ny: 0.30,
          nw: 0.18,
          nh: 0.34,
          appearance: ControlAppearance(),
          behaviour: ControlBehaviour(gamepadAction: 'dpad'),
        ),
        // Left Analogue Stick (L3) (Left lower)
        const ControlDefinition(
          id: 'ps5_stick_l',
          type: ControlType.joystickLeft,
          nx: 0.05,
          ny: 0.66,
          nw: 0.18,
          nh: 0.32,
          appearance: ControlAppearance(
              label: 'STEER / L3', shape: ControlShape.circle),
          behaviour: ControlBehaviour(gamepadAction: 'axis_steer'),
        ),

        // Centre: Central Cockpit Dashboard
        const ControlDefinition(
          id: 'ps5_dash',
          type: ControlType.centralDashboard,
          nx: 0.25,
          ny: 0.04,
          nw: 0.50,
          nh: 0.70,
          appearance: ControlAppearance(
            backgroundColor: Color(0xFF0A0A0E),
            borderColor: Color(0xFF1E1E26),
            cornerRadius: 16.0,
          ),
          behaviour: ControlBehaviour(),
        ),

        // Touchpad Button (Centre bottom)
        const ControlDefinition(
          id: 'ps5_touchpad',
          type: ControlType.btnTouchpad,
          nx: 0.35,
          ny: 0.77,
          nw: 0.30,
          nh: 0.19,
          appearance: ControlAppearance(
            label: 'TOUCHPAD',
            foregroundColor: Color(0xFF64B5F6),
            shape: ControlShape.roundedRectangle,
          ),
          behaviour: ControlBehaviour(gamepadAction: 'btn_touchpad'),
        ),
        // Create / Share Button (Centre-left top)
        const ControlDefinition(
          id: 'ps5_share',
          type: ControlType.btnShare,
          nx: 0.27,
          ny: 0.77,
          nw: 0.07,
          nh: 0.10,
          appearance: ControlAppearance(label: '⧉', shape: ControlShape.circle),
          behaviour: ControlBehaviour(gamepadAction: 'btn_share'),
        ),
        // Options Button (Centre-right top)
        const ControlDefinition(
          id: 'ps5_options',
          type: ControlType.btnOptions,
          nx: 0.66,
          ny: 0.77,
          nw: 0.07,
          nh: 0.10,
          appearance: ControlAppearance(label: '☰', shape: ControlShape.circle),
          behaviour: ControlBehaviour(gamepadAction: 'btn_pause'),
        ),

        // R1 & R2 Triggers (Top right)
        const ControlDefinition(
          id: 'ps5_r2',
          type: ControlType.btnR2,
          nx: 0.81,
          ny: 0.03,
          nw: 0.16,
          nh: 0.13,
          appearance: ControlAppearance(
            label: 'R2 (GAS)',
            foregroundColor: Color(0xFF00E676),
            shape: ControlShape.pill,
          ),
          behaviour: ControlBehaviour(gamepadAction: 'axis_throttle'),
        ),
        const ControlDefinition(
          id: 'ps5_r1',
          type: ControlType.btnR1,
          nx: 0.81,
          ny: 0.18,
          nw: 0.16,
          nh: 0.10,
          appearance: ControlAppearance(
            label: 'R1 (GEAR ▲)',
            foregroundColor: Color(0xFF00E5FF),
            shape: ControlShape.roundedRectangle,
          ),
          behaviour: ControlBehaviour(gamepadAction: 'btn_gear_up'),
        ),

        // PS5 Face Buttons (Right upper)
        // Triangle (top)
        const ControlDefinition(
          id: 'btn_triangle',
          type: ControlType.btnTriangle,
          nx: 0.86,
          ny: 0.30,
          nw: 0.08,
          nh: 0.11,
          appearance: ControlAppearance(
            label: '▲',
            foregroundColor: Color(0xFF00E676),
            shape: ControlShape.circle,
          ),
          behaviour: ControlBehaviour(gamepadAction: 'btn_drs'),
        ),
        // Square (left)
        const ControlDefinition(
          id: 'btn_square',
          type: ControlType.btnSquare,
          nx: 0.78,
          ny: 0.40,
          nw: 0.08,
          nh: 0.11,
          appearance: ControlAppearance(
            label: '■',
            foregroundColor: Color(0xFFFF4081),
            shape: ControlShape.circle,
          ),
          behaviour: ControlBehaviour(gamepadAction: 'btn_radio'),
        ),
        // Circle (right)
        const ControlDefinition(
          id: 'btn_circle',
          type: ControlType.btnCircle,
          nx: 0.90,
          ny: 0.40,
          nw: 0.08,
          nh: 0.11,
          appearance: ControlAppearance(
            label: '●',
            foregroundColor: Color(0xFFFF1744),
            shape: ControlShape.circle,
          ),
          behaviour: ControlBehaviour(gamepadAction: 'btn_mfd'),
        ),
        // Cross (bottom)
        const ControlDefinition(
          id: 'btn_cross',
          type: ControlType.btnCross,
          nx: 0.86,
          ny: 0.50,
          nw: 0.08,
          nh: 0.11,
          appearance: ControlAppearance(
            label: '✖',
            foregroundColor: Color(0xFF2979FF),
            shape: ControlShape.circle,
          ),
          behaviour: ControlBehaviour(gamepadAction: 'btn_ers'),
        ),

        // Right Analogue Stick (R3) (Right lower)
        const ControlDefinition(
          id: 'ps5_stick_r',
          type: ControlType.joystickRight,
          nx: 0.77,
          ny: 0.66,
          nw: 0.18,
          nh: 0.32,
          appearance:
              ControlAppearance(label: 'LOOK / R3', shape: ControlShape.circle),
          behaviour: ControlBehaviour(gamepadAction: 'look'),
        ),
      ],
    );
  }

  // ── 3. Minimal Racing Layout ───────────────────────────────────────────────
  static LayoutModel minimalRacing() {
    final now = DateTime.now();
    return LayoutModel(
      id: 'minimal_racing',
      name: 'Minimal Racing',
      createdAt: now,
      updatedAt: now,
      controls: [
        // Left Steer Slider
        const ControlDefinition(
          id: 'wheel_min',
          type: ControlType.steeringWheel,
          nx: 0.04,
          ny: 0.15,
          nw: 0.32,
          nh: 0.70,
          appearance: ControlAppearance(label: 'STEER'),
          behaviour: ControlBehaviour(gamepadAction: 'axis_steer'),
        ),
        // Center Speed & Gear
        const ControlDefinition(
          id: 'speed_min',
          type: ControlType.speedGauge,
          nx: 0.42,
          ny: 0.12,
          nw: 0.16,
          nh: 0.22,
          appearance: ControlAppearance(),
          behaviour: ControlBehaviour(),
        ),
        const ControlDefinition(
          id: 'gear_min',
          type: ControlType.gearDisplay,
          nx: 0.44,
          ny: 0.36,
          nw: 0.12,
          nh: 0.24,
          appearance: ControlAppearance(),
          behaviour: ControlBehaviour(),
        ),
        const ControlDefinition(
          id: 'drs_min',
          type: ControlType.drs,
          nx: 0.40,
          ny: 0.64,
          nw: 0.20,
          nh: 0.18,
          appearance: ControlAppearance(
              label: 'DRS ⚡', foregroundColor: Color(0xFF00E676)),
          behaviour: ControlBehaviour(gamepadAction: 'btn_drs'),
        ),
        // Right Pedals
        const ControlDefinition(
          id: 'throttle_min',
          type: ControlType.throttlePedalV,
          nx: 0.68,
          ny: 0.15,
          nw: 0.13,
          nh: 0.70,
          appearance: ControlAppearance(
              label: 'GAS', foregroundColor: Color(0xFF00C853)),
          behaviour: ControlBehaviour(gamepadAction: 'axis_throttle'),
        ),
        const ControlDefinition(
          id: 'brake_min',
          type: ControlType.brakePedalV,
          nx: 0.83,
          ny: 0.15,
          nw: 0.13,
          nh: 0.70,
          appearance: ControlAppearance(
              label: 'BRK', foregroundColor: Color(0xFFE53935)),
          behaviour: ControlBehaviour(gamepadAction: 'axis_brake'),
        ),
      ],
    );
  }

  // ── 4. Left-Handed Driver Layout ───────────────────────────────────────────
  static LayoutModel leftHanded() {
    final now = DateTime.now();
    return LayoutModel(
      id: 'left_handed',
      name: 'Left-Handed',
      createdAt: now,
      updatedAt: now,
      controls: [
        // Left Pedals (Brake outer left, Throttle inner left)
        const ControlDefinition(
          id: 'brake_lh',
          type: ControlType.brakePedalV,
          nx: 0.03,
          ny: 0.18,
          nw: 0.11,
          nh: 0.66,
          appearance: ControlAppearance(
              label: 'BRK', foregroundColor: Color(0xFFE53935)),
          behaviour: ControlBehaviour(gamepadAction: 'axis_brake'),
        ),
        const ControlDefinition(
          id: 'throttle_lh',
          type: ControlType.throttlePedalV,
          nx: 0.16,
          ny: 0.18,
          nw: 0.11,
          nh: 0.66,
          appearance: ControlAppearance(
              label: 'GAS', foregroundColor: Color(0xFF00C853)),
          behaviour: ControlBehaviour(gamepadAction: 'axis_throttle'),
        ),
        // Center Cockpit Dashboard
        const ControlDefinition(
          id: 'dash_lh',
          type: ControlType.centralDashboard,
          nx: 0.32,
          ny: 0.16,
          nw: 0.38,
          nh: 0.68,
          appearance: ControlAppearance(),
          behaviour: ControlBehaviour(),
        ),
        // Shift Paddles
        const ControlDefinition(
          id: 'gearup_lh',
          type: ControlType.gearUp,
          nx: 0.32,
          ny: 0.02,
          nw: 0.18,
          nh: 0.12,
          appearance: ControlAppearance(label: 'GEAR ▲'),
          behaviour: ControlBehaviour(gamepadAction: 'btn_gear_up'),
        ),
        const ControlDefinition(
          id: 'geardown_lh',
          type: ControlType.gearDown,
          nx: 0.52,
          ny: 0.02,
          nw: 0.18,
          nh: 0.12,
          appearance: ControlAppearance(label: 'GEAR ▼'),
          behaviour: ControlBehaviour(gamepadAction: 'btn_gear_down'),
        ),
        // Right Steering Wheel
        const ControlDefinition(
          id: 'wheel_lh',
          type: ControlType.steeringWheel,
          nx: 0.70,
          ny: 0.22,
          nw: 0.28,
          nh: 0.56,
          appearance: ControlAppearance(label: 'STEER'),
          behaviour: ControlBehaviour(gamepadAction: 'axis_steer'),
        ),
      ],
    );
  }

  // ── 5. F1 Gyro Motion Cockpit ───────────────────────────────────────────────
  static LayoutModel f1GyroMotion() {
    final now = DateTime.now();
    return LayoutModel(
      id: 'f1_gyro',
      name: 'F1 Gyro Motion Cockpit',
      createdAt: now,
      updatedAt: now,
      controls: [
        // Center Large F1 Steering Wheel that tracks gyro tilt
        const ControlDefinition(
          id: 'wheel_gyro',
          type: ControlType.steeringWheel,
          nx: 0.28,
          ny: 0.16,
          nw: 0.44,
          nh: 0.72,
          appearance: ControlAppearance(label: 'GYRO WHEEL'),
          behaviour:
              ControlBehaviour(gamepadAction: 'axis_steer', useGyro: true),
        ),
        // Left Bumper: LB
        const ControlDefinition(
          id: 'btn_lb_gyro',
          type: ControlType.btnLb,
          nx: 0.02,
          ny: 0.02,
          nw: 0.13,
          nh: 0.14,
          appearance: ControlAppearance(
            label: 'LB',
            foregroundColor: Color(0xFF00E5FF),
            shape: ControlShape.roundedRectangle,
          ),
          behaviour: ControlBehaviour(gamepadAction: 'btn_lb'),
        ),
        // Right Bumper: RB
        const ControlDefinition(
          id: 'btn_rb_gyro',
          type: ControlType.btnRb,
          nx: 0.85,
          ny: 0.02,
          nw: 0.13,
          nh: 0.14,
          appearance: ControlAppearance(
            label: 'RB',
            foregroundColor: Color(0xFF00E5FF),
            shape: ControlShape.roundedRectangle,
          ),
          behaviour: ControlBehaviour(gamepadAction: 'btn_rb'),
        ),
        // Left: Brake Pedal
        const ControlDefinition(
          id: 'brake_gyro',
          type: ControlType.brakePedalV,
          nx: 0.03,
          ny: 0.20,
          nw: 0.12,
          nh: 0.68,
          appearance: ControlAppearance(
            label: 'BRK',
            foregroundColor: Color(0xFFE53935),
          ),
          behaviour: ControlBehaviour(
            minValue: 0.0,
            maxValue: 1.0,
            gamepadAction: 'axis_brake',
            pedalStyle: PedalStyle.verticalSlider,
          ),
        ),
        // Left: DRS
        const ControlDefinition(
          id: 'btn_drs_gyro',
          type: ControlType.drs,
          nx: 0.16,
          ny: 0.22,
          nw: 0.11,
          nh: 0.20,
          appearance: ControlAppearance(
            label: 'DRS ⚡',
            foregroundColor: Color(0xFF00E676),
          ),
          behaviour: ControlBehaviour(gamepadAction: 'btn_drs'),
        ),
        // Left: Pit Limiter
        const ControlDefinition(
          id: 'btn_pit_gyro',
          type: ControlType.pitLimiter,
          nx: 0.16,
          ny: 0.44,
          nw: 0.11,
          nh: 0.18,
          appearance: ControlAppearance(
            label: 'PIT',
            foregroundColor: Color(0xFFFFD600),
          ),
          behaviour: ControlBehaviour(gamepadAction: 'btn_pit_limiter'),
        ),
        // Right: Throttle Pedal
        const ControlDefinition(
          id: 'throttle_gyro',
          type: ControlType.throttlePedalV,
          nx: 0.85,
          ny: 0.20,
          nw: 0.12,
          nh: 0.68,
          appearance: ControlAppearance(
            label: 'GAS',
            foregroundColor: Color(0xFF00C853),
          ),
          behaviour: ControlBehaviour(
            minValue: 0.0,
            maxValue: 1.0,
            gamepadAction: 'axis_throttle',
            pedalStyle: PedalStyle.verticalSlider,
          ),
        ),
        // Right: Gear Up
        const ControlDefinition(
          id: 'gear_up_gyro',
          type: ControlType.gearUp,
          nx: 0.73,
          ny: 0.22,
          nw: 0.11,
          nh: 0.20,
          appearance: ControlAppearance(label: 'GEAR ▲'),
          behaviour: ControlBehaviour(gamepadAction: 'btn_gear_up'),
        ),
        // Right: Gear Down
        const ControlDefinition(
          id: 'gear_down_gyro',
          type: ControlType.gearDown,
          nx: 0.73,
          ny: 0.44,
          nw: 0.11,
          nh: 0.20,
          appearance: ControlAppearance(label: 'GEAR ▼'),
          behaviour: ControlBehaviour(gamepadAction: 'btn_gear_down'),
        ),
        // Right: Rewind
        const ControlDefinition(
          id: 'btn_flash_gyro',
          type: ControlType.flashback,
          nx: 0.73,
          ny: 0.66,
          nw: 0.11,
          nh: 0.18,
          appearance: ControlAppearance(
            label: 'REWIND',
            foregroundColor: Color(0xFFFF9100),
          ),
          behaviour: ControlBehaviour(gamepadAction: 'btn_flashback'),
        ),
      ],
    );
  }
}
