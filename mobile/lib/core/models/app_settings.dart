// lib/core/models/app_settings.dart
// All persisted application settings.

import 'dart:ui';

class AppSettings {
  // ── Steering ──────────────────────────────────────────────────────────────
  final double steeringSensitivity;
  final double
      steeringMaxAngle; // Total lock-to-lock angle in degrees (e.g. 180 = 0.5 turn, 360 = 1 turn, 720 = 2 turns)
  final double steeringDeadZone;
  final bool steeringInverted;
  final String steeringResponseCurve;
  final bool steeringCentreSmoothing;
  final double joystickSensitivity;

  /// Helper: lock-to-lock rotations (turns), e.g. 1.0 = 360°, 0.5 = 180°, 2.0 = 720°
  double get steeringTurns => (steeringMaxAngle / 360.0);

  // ── Pedals ────────────────────────────────────────────────────────────────
  final double pedalSensitivity;
  final bool pedalInverted;
  final double pedalDeadZone;
  final double pedalMinOutput;
  final double pedalMaxOutput;
  final String pedalResponseCurve;
  final bool combinedPedalMode;

  // ── Appearance ────────────────────────────────────────────────────────────
  final Color backgroundColor;
  final Color accentColor;
  final Color buttonColor;
  final Color pressedColor;
  final Color textColor;
  final double buttonOpacity;
  final String gaugeStyle;
  final bool dashboardVisible;
  final double brightness;
  final double contrast;

  // ── Gameplay ──────────────────────────────────────────────────────────────
  final String defaultLayoutId;
  final bool leftHandedMode;
  final bool forceLandscape;
  final bool hideOptionalControls;
  final double shiftLightThresholdLow; // 0..1 of max RPM
  final double shiftLightThresholdHigh;
  final bool speedInMph;
  final bool quickSettingsAvailable;

  // ── Network ───────────────────────────────────────────────────────────────
  final String pcAddress;
  final int port;
  final String? pairingToken;
  final bool autoReconnect;
  final int heartbeatIntervalMs;
  final int connectionTimeoutMs;
  final bool telemetryEnabled;

  // ── Gyroscope Motion Steering ─────────────────────────────────────────────
  final bool gyroSteeringEnabled;
  final double gyroSensitivity;
  final double gyroDeadZone;
  final bool gyroInverted;
  final double gyroSmoothing; // 0.0 = raw/instant, 0.8 = ultra-smooth
  final double
      gyroMaxAngleDegrees; // tilt degrees required for 100% steering lock
  final double gyroCalibrationOffset; // resting phone angle offset
  final bool gyroAutoCenter;

  // ── Theme & Display ────────────────────────────────────────────────────────
  final String
      appThemeMode; // 'f1_red', 'electric_cyan', 'racing_gold', 'neon_emerald', 'stealth_purple'
  final String telemetryOrientation; // 'auto', 'portrait', 'landscape'

  // ── Onboarding & Game Profile ──────────────────────────────────────────────
  final bool hasCompletedOnboarding;
  final String activeGameProfileId;
  final bool hapticsEnabled;

  // ── Active profile ────────────────────────────────────────────────────────
  final String activeProfileId;

  const AppSettings({
    this.steeringSensitivity = 1.0,
    this.steeringMaxAngle = 360.0,
    this.steeringDeadZone = 0.05,
    this.steeringInverted = false,
    this.steeringResponseCurve = 'linear',
    this.steeringCentreSmoothing = true,
    this.joystickSensitivity = 1.0,
    this.gyroSteeringEnabled = false,
    this.gyroSensitivity = 1.2,
    this.gyroDeadZone = 0.04,
    this.gyroInverted = false,
    this.gyroSmoothing = 0.35,
    this.gyroMaxAngleDegrees = 35.0,
    this.gyroCalibrationOffset = 0.0,
    this.gyroAutoCenter = true,
    this.appThemeMode = 'apex_blue',
    this.telemetryOrientation = 'auto',
    this.pedalSensitivity = 1.0,
    this.pedalInverted = false,
    this.pedalDeadZone = 0.02,
    this.pedalMinOutput = 0.0,
    this.pedalMaxOutput = 1.0,
    this.pedalResponseCurve = 'linear',
    this.combinedPedalMode = false,
    this.backgroundColor = const Color(0xFF0B0E14),
    this.accentColor = const Color(0xFF4F8BFF),
    this.buttonColor = const Color(0xFF181D2B),
    this.pressedColor = const Color(0xFF2E4370),
    this.textColor = const Color(0xFFF4F6FA),
    this.buttonOpacity = 0.90,
    this.gaugeStyle = 'arc',
    this.dashboardVisible = true,
    this.brightness = 1.0,
    this.contrast = 1.0,
    this.defaultLayoutId = 'classic_gamepad',
    this.leftHandedMode = false,
    this.forceLandscape = true,
    this.hideOptionalControls = false,
    this.shiftLightThresholdLow = 0.75,
    this.shiftLightThresholdHigh = 0.92,
    this.speedInMph = false,
    this.quickSettingsAvailable = true,
    this.pcAddress = '192.168.1.100',
    this.port = 9731,
    this.pairingToken,
    this.autoReconnect = true,
    this.heartbeatIntervalMs = 1000,
    this.connectionTimeoutMs = 5000,
    this.telemetryEnabled = true,
    this.hasCompletedOnboarding = false,
    this.activeGameProfileId = 'universal_xinput',
    this.hapticsEnabled = true,
    this.activeProfileId = 'default',
  });

  AppSettings copyWith({
    double? steeringSensitivity,
    double? steeringMaxAngle,
    double? steeringDeadZone,
    bool? steeringInverted,
    String? steeringResponseCurve,
    bool? steeringCentreSmoothing,
    double? joystickSensitivity,
    bool? gyroSteeringEnabled,
    double? gyroSensitivity,
    double? gyroDeadZone,
    bool? gyroInverted,
    double? gyroSmoothing,
    double? gyroMaxAngleDegrees,
    double? gyroCalibrationOffset,
    bool? gyroAutoCenter,
    String? appThemeMode,
    String? telemetryOrientation,
    double? pedalSensitivity,
    bool? pedalInverted,
    double? pedalDeadZone,
    double? pedalMinOutput,
    double? pedalMaxOutput,
    String? pedalResponseCurve,
    bool? combinedPedalMode,
    Color? backgroundColor,
    Color? accentColor,
    Color? buttonColor,
    Color? pressedColor,
    Color? textColor,
    double? buttonOpacity,
    String? gaugeStyle,
    bool? dashboardVisible,
    double? brightness,
    double? contrast,
    String? defaultLayoutId,
    bool? leftHandedMode,
    bool? forceLandscape,
    bool? hideOptionalControls,
    double? shiftLightThresholdLow,
    double? shiftLightThresholdHigh,
    bool? speedInMph,
    bool? quickSettingsAvailable,
    String? pcAddress,
    int? port,
    String? pairingToken,
    bool? autoReconnect,
    int? heartbeatIntervalMs,
    int? connectionTimeoutMs,
    bool? telemetryEnabled,
    bool? hasCompletedOnboarding,
    String? activeGameProfileId,
    bool? hapticsEnabled,
    String? activeProfileId,
  }) =>
      AppSettings(
        steeringSensitivity: steeringSensitivity ?? this.steeringSensitivity,
        steeringMaxAngle: steeringMaxAngle ?? this.steeringMaxAngle,
        steeringDeadZone: steeringDeadZone ?? this.steeringDeadZone,
        steeringInverted: steeringInverted ?? this.steeringInverted,
        steeringResponseCurve:
            steeringResponseCurve ?? this.steeringResponseCurve,
        steeringCentreSmoothing:
            steeringCentreSmoothing ?? this.steeringCentreSmoothing,
        joystickSensitivity: joystickSensitivity ?? this.joystickSensitivity,
        gyroSteeringEnabled: gyroSteeringEnabled ?? this.gyroSteeringEnabled,
        gyroSensitivity: gyroSensitivity ?? this.gyroSensitivity,
        gyroDeadZone: gyroDeadZone ?? this.gyroDeadZone,
        gyroInverted: gyroInverted ?? this.gyroInverted,
        gyroSmoothing: gyroSmoothing ?? this.gyroSmoothing,
        gyroMaxAngleDegrees: gyroMaxAngleDegrees ?? this.gyroMaxAngleDegrees,
        gyroCalibrationOffset:
            gyroCalibrationOffset ?? this.gyroCalibrationOffset,
        gyroAutoCenter: gyroAutoCenter ?? this.gyroAutoCenter,
        appThemeMode: appThemeMode ?? this.appThemeMode,
        telemetryOrientation: telemetryOrientation ?? this.telemetryOrientation,
        pedalSensitivity: pedalSensitivity ?? this.pedalSensitivity,
        pedalInverted: pedalInverted ?? this.pedalInverted,
        pedalDeadZone: pedalDeadZone ?? this.pedalDeadZone,
        pedalMinOutput: pedalMinOutput ?? this.pedalMinOutput,
        pedalMaxOutput: pedalMaxOutput ?? this.pedalMaxOutput,
        pedalResponseCurve: pedalResponseCurve ?? this.pedalResponseCurve,
        combinedPedalMode: combinedPedalMode ?? this.combinedPedalMode,
        backgroundColor: backgroundColor ?? this.backgroundColor,
        accentColor: accentColor ?? this.accentColor,
        buttonColor: buttonColor ?? this.buttonColor,
        pressedColor: pressedColor ?? this.pressedColor,
        textColor: textColor ?? this.textColor,
        buttonOpacity: buttonOpacity ?? this.buttonOpacity,
        gaugeStyle: gaugeStyle ?? this.gaugeStyle,
        dashboardVisible: dashboardVisible ?? this.dashboardVisible,
        brightness: brightness ?? this.brightness,
        contrast: contrast ?? this.contrast,
        defaultLayoutId: defaultLayoutId ?? this.defaultLayoutId,
        leftHandedMode: leftHandedMode ?? this.leftHandedMode,
        forceLandscape: forceLandscape ?? this.forceLandscape,
        hideOptionalControls: hideOptionalControls ?? this.hideOptionalControls,
        shiftLightThresholdLow:
            shiftLightThresholdLow ?? this.shiftLightThresholdLow,
        shiftLightThresholdHigh:
            shiftLightThresholdHigh ?? this.shiftLightThresholdHigh,
        speedInMph: speedInMph ?? this.speedInMph,
        quickSettingsAvailable:
            quickSettingsAvailable ?? this.quickSettingsAvailable,
        pcAddress: pcAddress ?? this.pcAddress,
        port: port ?? this.port,
        pairingToken: pairingToken ?? this.pairingToken,
        autoReconnect: autoReconnect ?? this.autoReconnect,
        heartbeatIntervalMs: heartbeatIntervalMs ?? this.heartbeatIntervalMs,
        connectionTimeoutMs: connectionTimeoutMs ?? this.connectionTimeoutMs,
        telemetryEnabled: telemetryEnabled ?? this.telemetryEnabled,
        hasCompletedOnboarding:
            hasCompletedOnboarding ?? this.hasCompletedOnboarding,
        activeGameProfileId: activeGameProfileId ?? this.activeGameProfileId,
        hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
        activeProfileId: activeProfileId ?? this.activeProfileId,
      );

  Map<String, dynamic> toJson() => {
        'steeringSensitivity': steeringSensitivity,
        'steeringMaxAngle': steeringMaxAngle,
        'steeringDeadZone': steeringDeadZone,
        'steeringInverted': steeringInverted,
        'steeringResponseCurve': steeringResponseCurve,
        'steeringCentreSmoothing': steeringCentreSmoothing,
        'joystickSensitivity': joystickSensitivity,
        'gyroSteeringEnabled': gyroSteeringEnabled,
        'gyroSensitivity': gyroSensitivity,
        'gyroDeadZone': gyroDeadZone,
        'gyroInverted': gyroInverted,
        'gyroSmoothing': gyroSmoothing,
        'gyroMaxAngleDegrees': gyroMaxAngleDegrees,
        'gyroCalibrationOffset': gyroCalibrationOffset,
        'gyroAutoCenter': gyroAutoCenter,
        'appThemeMode': appThemeMode,
        'telemetryOrientation': telemetryOrientation,
        'pedalSensitivity': pedalSensitivity,
        'pedalInverted': pedalInverted,
        'pedalDeadZone': pedalDeadZone,
        'pedalMinOutput': pedalMinOutput,
        'pedalMaxOutput': pedalMaxOutput,
        'pedalResponseCurve': pedalResponseCurve,
        'combinedPedalMode': combinedPedalMode,
        'backgroundColor': backgroundColor.toARGB32(),
        'accentColor': accentColor.toARGB32(),
        'buttonColor': buttonColor.toARGB32(),
        'pressedColor': pressedColor.toARGB32(),
        'textColor': textColor.toARGB32(),
        'buttonOpacity': buttonOpacity,
        'gaugeStyle': gaugeStyle,
        'dashboardVisible': dashboardVisible,
        'brightness': brightness,
        'contrast': contrast,
        'defaultLayoutId': defaultLayoutId,
        'leftHandedMode': leftHandedMode,
        'forceLandscape': forceLandscape,
        'hideOptionalControls': hideOptionalControls,
        'shiftLightThresholdLow': shiftLightThresholdLow,
        'shiftLightThresholdHigh': shiftLightThresholdHigh,
        'speedInMph': speedInMph,
        'quickSettingsAvailable': quickSettingsAvailable,
        'pcAddress': pcAddress,
        'port': port,
        'pairingToken': pairingToken,
        'autoReconnect': autoReconnect,
        'heartbeatIntervalMs': heartbeatIntervalMs,
        'connectionTimeoutMs': connectionTimeoutMs,
        'telemetryEnabled': telemetryEnabled,
        'hasCompletedOnboarding': hasCompletedOnboarding,
        'activeGameProfileId': activeGameProfileId,
        'hapticsEnabled': hapticsEnabled,
        'activeProfileId': activeProfileId,
      };

  factory AppSettings.fromJson(Map<String, dynamic> j) => AppSettings(
        steeringSensitivity:
            (j['steeringSensitivity'] as num?)?.toDouble() ?? 1.0,
        steeringMaxAngle: (j['steeringMaxAngle'] as num?)?.toDouble() ?? 360.0,
        steeringDeadZone: (j['steeringDeadZone'] as num?)?.toDouble() ?? 0.05,
        steeringInverted: j['steeringInverted'] as bool? ?? false,
        steeringResponseCurve:
            j['steeringResponseCurve'] as String? ?? 'linear',
        steeringCentreSmoothing: j['steeringCentreSmoothing'] as bool? ?? true,
        joystickSensitivity:
            (j['joystickSensitivity'] as num?)?.toDouble() ?? 1.0,
        gyroSteeringEnabled: j['gyroSteeringEnabled'] as bool? ?? false,
        gyroSensitivity: (j['gyroSensitivity'] as num?)?.toDouble() ?? 1.2,
        gyroDeadZone: (j['gyroDeadZone'] as num?)?.toDouble() ?? 0.04,
        gyroInverted: j['gyroInverted'] as bool? ?? false,
        gyroSmoothing: (j['gyroSmoothing'] as num?)?.toDouble() ?? 0.35,
        gyroMaxAngleDegrees:
            (j['gyroMaxAngleDegrees'] as num?)?.toDouble() ?? 35.0,
        gyroCalibrationOffset:
            (j['gyroCalibrationOffset'] as num?)?.toDouble() ?? 0.0,
        gyroAutoCenter: j['gyroAutoCenter'] as bool? ?? true,
        appThemeMode: j['appThemeMode'] as String? ?? 'apex_blue',
        telemetryOrientation: j['telemetryOrientation'] as String? ?? 'auto',
        pedalSensitivity: (j['pedalSensitivity'] as num?)?.toDouble() ?? 1.0,
        pedalInverted: j['pedalInverted'] as bool? ?? false,
        pedalDeadZone: (j['pedalDeadZone'] as num?)?.toDouble() ?? 0.02,
        pedalMinOutput: (j['pedalMinOutput'] as num?)?.toDouble() ?? 0.0,
        pedalMaxOutput: (j['pedalMaxOutput'] as num?)?.toDouble() ?? 1.0,
        pedalResponseCurve: j['pedalResponseCurve'] as String? ?? 'linear',
        combinedPedalMode: j['combinedPedalMode'] as bool? ?? false,
        backgroundColor: Color(j['backgroundColor'] as int? ?? 0xFF0B0E14),
        accentColor: Color(j['accentColor'] as int? ?? 0xFF4F8BFF),
        buttonColor: Color(j['buttonColor'] as int? ?? 0xFF181D2B),
        pressedColor: Color(j['pressedColor'] as int? ?? 0xFF2E4370),
        textColor: Color(j['textColor'] as int? ?? 0xFFF4F6FA),
        buttonOpacity: (j['buttonOpacity'] as num?)?.toDouble() ?? 0.90,
        gaugeStyle: j['gaugeStyle'] as String? ?? 'arc',
        dashboardVisible: j['dashboardVisible'] as bool? ?? true,
        brightness: (j['brightness'] as num?)?.toDouble() ?? 1.0,
        contrast: (j['contrast'] as num?)?.toDouble() ?? 1.0,
        defaultLayoutId: j['defaultLayoutId'] as String? ?? 'classic_gamepad',
        leftHandedMode: j['leftHandedMode'] as bool? ?? false,
        forceLandscape: j['forceLandscape'] as bool? ?? true,
        hideOptionalControls: j['hideOptionalControls'] as bool? ?? false,
        shiftLightThresholdLow:
            (j['shiftLightThresholdLow'] as num?)?.toDouble() ?? 0.75,
        shiftLightThresholdHigh:
            (j['shiftLightThresholdHigh'] as num?)?.toDouble() ?? 0.92,
        speedInMph: j['speedInMph'] as bool? ?? false,
        quickSettingsAvailable: j['quickSettingsAvailable'] as bool? ?? true,
        pcAddress: j['pcAddress'] as String? ?? '192.168.1.100',
        port: j['port'] as int? ?? 9731,
        pairingToken: j['pairingToken'] as String?,
        autoReconnect: j['autoReconnect'] as bool? ?? true,
        heartbeatIntervalMs: j['heartbeatIntervalMs'] as int? ?? 1000,
        connectionTimeoutMs: j['connectionTimeoutMs'] as int? ?? 5000,
        telemetryEnabled: j['telemetryEnabled'] as bool? ?? true,
        hasCompletedOnboarding: j['hasCompletedOnboarding'] as bool? ?? false,
        activeGameProfileId:
            j['activeGameProfileId'] as String? ?? 'universal_xinput',
        hapticsEnabled: j['hapticsEnabled'] as bool? ?? true,
        activeProfileId: j['activeProfileId'] as String? ?? 'default',
      );
}
