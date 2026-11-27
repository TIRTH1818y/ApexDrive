// lib/core/models/control_type.dart
// Enum of all supported control types in the ApexDrive library.

enum ControlCategory {
  steering,
  pedals,
  shifting,
  racing,
  gamepad,
  dashboard,
}

enum ControlType {
  // --- Steering ---
  steeringWheel,
  virtualJoystick,
  joystickLeft,
  joystickRight,
  dpadSteering,
  dpadGroup,
  steeringButtons,
  steeringCentre,
  steeringCalibration,

  // --- Pedals ---
  throttlePedalV,
  brakePedalV,
  throttleSliderH,
  brakeSliderH,
  clutchPedal,
  combinedPedal,

  // --- Shifting ---
  gearUp,
  gearDown,
  sequentialShifter,
  neutral,

  // --- PS5 / Gamepad Controls ---
  btnTriangle,
  btnCircle,
  btnCross,
  btnSquare,
  btnL1,
  btnL2,
  btnR1,
  btnR2,
  btnL3,
  btnR3,
  btnTouchpad,
  btnOptions,
  btnShare,

  // --- Xbox & Joint Button Groups ---
  btnA,
  btnB,
  btnX,
  btnY,
  btnLb,
  btnRb,
  btnBack,
  btnStart,
  abxyGroup,
  psFaceGroup,

  // --- Racing actions ---
  drs,
  ers,
  mfd,
  radio,
  pitLimiter,
  camera,
  pauseMenu,
  flashback,
  lookLeft,
  lookRight,
  customButton,
  customAxis,

  // --- Dashboard ---
  centralDashboard,
  speedGauge,
  rpmGauge,
  gearDisplay,
  shiftLight,
  throttleBar,
  brakeBar,
  steeringIndicator,
  lapCard,
  positionCard,
  lapTimer,
  tyreCard,
  energyCard,
  connectionStatus,
  customLabel,
}

extension ControlTypeInfo on ControlType {
  ControlCategory get category {
    switch (this) {
      case ControlType.steeringWheel:
      case ControlType.virtualJoystick:
      case ControlType.joystickLeft:
      case ControlType.joystickRight:
      case ControlType.dpadSteering:
      case ControlType.dpadGroup:
      case ControlType.steeringButtons:
      case ControlType.steeringCentre:
      case ControlType.steeringCalibration:
        return ControlCategory.steering;

      case ControlType.throttlePedalV:
      case ControlType.brakePedalV:
      case ControlType.throttleSliderH:
      case ControlType.brakeSliderH:
      case ControlType.clutchPedal:
      case ControlType.combinedPedal:
        return ControlCategory.pedals;

      case ControlType.gearUp:
      case ControlType.gearDown:
      case ControlType.sequentialShifter:
      case ControlType.neutral:
        return ControlCategory.shifting;

      case ControlType.btnTriangle:
      case ControlType.btnCircle:
      case ControlType.btnCross:
      case ControlType.btnSquare:
      case ControlType.btnL1:
      case ControlType.btnL2:
      case ControlType.btnR1:
      case ControlType.btnR2:
      case ControlType.btnL3:
      case ControlType.btnR3:
      case ControlType.btnTouchpad:
      case ControlType.btnOptions:
      case ControlType.btnShare:
      case ControlType.btnA:
      case ControlType.btnB:
      case ControlType.btnX:
      case ControlType.btnY:
      case ControlType.btnLb:
      case ControlType.btnRb:
      case ControlType.btnBack:
      case ControlType.btnStart:
      case ControlType.abxyGroup:
      case ControlType.psFaceGroup:
        return ControlCategory.gamepad;

      case ControlType.drs:
      case ControlType.ers:
      case ControlType.mfd:
      case ControlType.radio:
      case ControlType.pitLimiter:
      case ControlType.camera:
      case ControlType.pauseMenu:
      case ControlType.flashback:
      case ControlType.lookLeft:
      case ControlType.lookRight:
      case ControlType.customButton:
      case ControlType.customAxis:
        return ControlCategory.racing;

      default:
        return ControlCategory.dashboard;
    }
  }

  String get displayName {
    switch (this) {
      case ControlType.steeringWheel:
        return 'Steering Wheel';
      case ControlType.virtualJoystick:
        return 'Virtual Joystick';
      case ControlType.joystickLeft:
        return 'Left Stick (L3)';
      case ControlType.joystickRight:
        return 'Right Stick (R3)';
      case ControlType.dpadSteering:
        return 'D-Pad Steer';
      case ControlType.dpadGroup:
        return 'PS5 D-Pad';
      case ControlType.steeringButtons:
        return 'L/R Buttons';
      case ControlType.steeringCentre:
        return 'Centre Button';
      case ControlType.steeringCalibration:
        return 'Calibration';

      case ControlType.throttlePedalV:
        return 'Throttle (Vert)';
      case ControlType.brakePedalV:
        return 'Brake (Vert)';
      case ControlType.throttleSliderH:
        return 'Throttle (Horiz)';
      case ControlType.brakeSliderH:
        return 'Brake (Horiz)';
      case ControlType.clutchPedal:
        return 'Clutch';
      case ControlType.combinedPedal:
        return 'Combined Pedal';

      case ControlType.gearUp:
        return 'Gear Up';
      case ControlType.gearDown:
        return 'Gear Down';
      case ControlType.sequentialShifter:
        return 'Seq. Shifter';
      case ControlType.neutral:
        return 'Neutral';

      case ControlType.btnTriangle:
        return 'Triangle (▲)';
      case ControlType.btnCircle:
        return 'Circle (●)';
      case ControlType.btnCross:
        return 'Cross (✖)';
      case ControlType.btnSquare:
        return 'Square (■)';
      case ControlType.btnL1:
        return 'L1 Shoulder';
      case ControlType.btnL2:
        return 'L2 Trigger';
      case ControlType.btnR1:
        return 'R1 Shoulder';
      case ControlType.btnR2:
        return 'R2 Trigger';
      case ControlType.btnL3:
        return 'L3 Click';
      case ControlType.btnR3:
        return 'R3 Click';
      case ControlType.btnTouchpad:
        return 'PS5 Touchpad';
      case ControlType.btnOptions:
        return 'Options / Menu';
      case ControlType.btnShare:
        return 'Create / Share';
      case ControlType.btnA:
        return 'A Button';
      case ControlType.btnB:
        return 'B Button';
      case ControlType.btnX:
        return 'X Button';
      case ControlType.btnY:
        return 'Y Button';
      case ControlType.btnLb:
        return 'LB (Left Bumper)';
      case ControlType.btnRb:
        return 'RB (Right Bumper)';
      case ControlType.btnBack:
        return 'Back / View';
      case ControlType.btnStart:
        return 'Start / Enter';
      case ControlType.abxyGroup:
        return 'ABXY Diamond Pad';
      case ControlType.psFaceGroup:
        return 'PS Face Diamond Pad';

      case ControlType.drs:
        return 'DRS';
      case ControlType.ers:
        return 'ERS';
      case ControlType.mfd:
        return 'MFD';
      case ControlType.radio:
        return 'Radio';
      case ControlType.pitLimiter:
        return 'Pit Limiter';
      case ControlType.camera:
        return 'Camera';
      case ControlType.pauseMenu:
        return 'Pause/Menu';
      case ControlType.flashback:
        return 'Flashback';
      case ControlType.lookLeft:
        return 'Look Left';
      case ControlType.lookRight:
        return 'Look Right';
      case ControlType.customButton:
        return 'Custom Button';
      case ControlType.customAxis:
        return 'Custom Axis';

      case ControlType.centralDashboard:
        return 'Central Cockpit Dash';
      case ControlType.speedGauge:
        return 'Speed Gauge';
      case ControlType.rpmGauge:
        return 'RPM Gauge';
      case ControlType.gearDisplay:
        return 'Gear Display';
      case ControlType.shiftLight:
        return 'Shift Light';
      case ControlType.throttleBar:
        return 'Throttle Bar';
      case ControlType.brakeBar:
        return 'Brake Bar';
      case ControlType.steeringIndicator:
        return 'Steering Indicator';
      case ControlType.lapCard:
        return 'Lap Card';
      case ControlType.positionCard:
        return 'Position Card';
      case ControlType.lapTimer:
        return 'Lap Timer';
      case ControlType.tyreCard:
        return 'Tyre Card';
      case ControlType.energyCard:
        return 'Energy Card';
      case ControlType.connectionStatus:
        return 'Connection Status';
      case ControlType.customLabel:
        return 'Custom Label';
    }
  }

  bool get isAnalogue {
    switch (this) {
      case ControlType.steeringWheel:
      case ControlType.virtualJoystick:
      case ControlType.joystickLeft:
      case ControlType.joystickRight:
      case ControlType.throttlePedalV:
      case ControlType.brakePedalV:
      case ControlType.throttleSliderH:
      case ControlType.brakeSliderH:
      case ControlType.clutchPedal:
      case ControlType.combinedPedal:
      case ControlType.btnL2:
      case ControlType.btnR2:
      case ControlType.customAxis:
        return true;
      default:
        return false;
    }
  }

  bool get isDashboard {
    return category == ControlCategory.dashboard;
  }

  bool get isOptional {
    switch (this) {
      case ControlType.radio:
      case ControlType.camera:
      case ControlType.pauseMenu:
      case ControlType.flashback:
      case ControlType.lookLeft:
      case ControlType.lookRight:
      case ControlType.customButton:
      case ControlType.customAxis:
      case ControlType.btnShare:
      case ControlType.btnTouchpad:
      case ControlType.btnOptions:
      case ControlType.btnL3:
      case ControlType.btnR3:
      case ControlType.steeringCalibration:
      case ControlType.steeringCentre:
      case ControlType.connectionStatus:
      case ControlType.customLabel:
        return true;
      default:
        return false;
    }
  }
}
