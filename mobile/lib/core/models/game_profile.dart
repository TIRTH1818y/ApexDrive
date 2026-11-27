// lib/core/models/game_profile.dart
// Game compatibility profiles and mapping presets for PC gaming categories.

import 'package:flutter/material.dart';

class GameProfile {
  final String id;
  final String name;
  final String categoryLabel;
  final String description;
  final String examples;
  final String recommendedLayoutId;
  final IconData icon;
  final bool requiresXInput;
  final bool supportsTelemetry;
  final String compatibilityNote;
  final Map<String, String> keyMappings;

  const GameProfile({
    required this.id,
    required this.name,
    required this.categoryLabel,
    required this.description,
    required this.examples,
    required this.recommendedLayoutId,
    required this.icon,
    required this.requiresXInput,
    required this.supportsTelemetry,
    required this.compatibilityNote,
    required this.keyMappings,
  });

  static const List<GameProfile> presets = [
    GameProfile(
      id: 'universal_xinput',
      name: 'Standard PC Games',
      categoryLabel: 'Universal XInput',
      description:
          'Works out-of-the-box with games that accept Xbox controllers.',
      examples: 'Steam, Xbox App, Rocket League, Indie & Arcade games',
      recommendedLayoutId: 'classic_gamepad',
      icon: Icons.sports_esports_rounded,
      requiresXInput: true,
      supportsTelemetry: false,
      compatibilityNote:
          'Requires ApexDrive Windows Hub running with the ViGEmBus driver installed on your PC.',
      keyMappings: {
        'Left Stick': 'Move / Steer',
        'Right Stick': 'Camera / Aim',
        'LT / RT': 'Left / Right Analog Triggers',
        'LB / RB': 'Left / Right Bumpers',
        'A / B / X / Y': 'Standard Face Actions',
      },
    ),
    GameProfile(
      id: 'racing',
      name: 'Racing & Driving',
      categoryLabel: 'Racing',
      description:
          'Smooth steering wheel or tilt gyro with gas, brake, and gears.',
      examples: 'EA SPORTS F1, Forza Horizon 5, Assetto Corsa, Dirt Rally',
      recommendedLayoutId: 'racing_controller',
      icon: Icons.directions_car_rounded,
      requiresXInput: true,
      supportsTelemetry: true,
      compatibilityNote:
          'Steering and pedals use standard analog XInput. Live speed/RPM telemetry requires UDP port 20777 enabled (F1 22–25).',
      keyMappings: {
        'Wheel / Tilt': 'Steering Axis (Left Stick X)',
        'Gas Pedal': 'Accelerate (Right Trigger)',
        'Brake Pedal': 'Brake / Reverse (Left Trigger)',
        'Gear ▲ / ▼': 'Shift Up (RB) / Down (LB)',
        'A / B / X': 'Nitro / Handbrake / Rewind',
      },
    ),
    GameProfile(
      id: 'open_world',
      name: 'Open World',
      categoryLabel: 'Open World',
      description:
          'Full dual-stick movement, vehicle driving, and camera control.',
      examples: 'GTA V, Red Dead Redemption 2, Cyberpunk 2077, Watch Dogs',
      recommendedLayoutId: 'classic_gamepad',
      icon: Icons.public_rounded,
      requiresXInput: true,
      supportsTelemetry: false,
      compatibilityNote:
          'Set the game input option to Controller / Gamepad. Seamless switching between walking and driving.',
      keyMappings: {
        'Left Stick': 'Walk / Steer Vehicles',
        'Right Stick': 'Free Camera / Aim',
        'RT / LT': 'Gas or Fire / Brake or Aim',
        'A / B / X / Y': 'Sprint / Reload / Enter Vehicle',
        'D-Pad': 'Radio / Weapon Wheel / Phone',
      },
    ),
    GameProfile(
      id: 'fps',
      name: 'FPS & Shooters',
      categoryLabel: 'Shooter / FPS',
      description:
          'Dual thumbsticks with fast Shoot (RT), Aim (LT), and tactical buttons.',
      examples: 'Call of Duty, Halo Infinite, Apex Legends, Battlefield, DOOM',
      recommendedLayoutId: 'fps_controller',
      icon: Icons.gps_fixed_rounded,
      requiresXInput: true,
      supportsTelemetry: false,
      compatibilityNote:
          'Works in shooters that support controller input on PC. Games that restrict input strictly to mouse & keyboard are not natively compatible.',
      keyMappings: {
        'Left Stick': 'Strafe & Move (L3 = Sprint)',
        'Right Stick': 'Precision Aim & Look (R3 = Melee)',
        'RT / LT': 'Fire / Aim Down Sights',
        'X / A / B / Y': 'Reload / Jump / Crouch / Swap',
        'LB / RB': 'Tactical / Lethal Equipment',
      },
    ),
    GameProfile(
      id: 'action_adventure',
      name: 'Action & Adventure',
      categoryLabel: 'Action / RPG',
      description:
          'Comfortable layout for combat, dodging, parrying, and exploration.',
      examples: 'Elden Ring, The Witcher 3, God of War, Hades, Tomb Raider',
      recommendedLayoutId: 'classic_gamepad',
      icon: Icons.shield_rounded,
      requiresXInput: true,
      supportsTelemetry: false,
      compatibilityNote:
          'Uses standard Xbox button prompts. You can customize any button label or action in the Layout Editor.',
      keyMappings: {
        'Left / Right Stick': 'Character & Camera Control',
        'RB / RT': 'Light / Heavy Attack',
        'LB / LT': 'Block / Parry / Skill',
        'A / B': 'Interact / Dodge Roll',
        'D-Pad': 'Quick Potions & Gear',
      },
    ),
    GameProfile(
      id: 'custom_game',
      name: 'Custom Mapping',
      categoryLabel: 'Custom',
      description:
          'Tailor any button or axis when a game uses non-standard controls.',
      examples: 'Older PC games, Simulators, Emulators, Custom Remaps',
      recommendedLayoutId: 'custom_layout',
      icon: Icons.tune_rounded,
      requiresXInput: false,
      supportsTelemetry: false,
      compatibilityNote:
          'Note: Games without native controller support require Steam Input or a PC remapping tool alongside ApexDrive.',
      keyMappings: {
        'Custom Buttons': 'Remap to any Xbox or Custom ID',
        'Analogue Controls': 'Adjust deadzone & curve per control',
      },
    ),
  ];

  static GameProfile byId(String? id) => presets.firstWhere(
        (p) => p.id == id,
        orElse: () => presets.first,
      );
}
