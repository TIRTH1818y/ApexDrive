// lib/core/models/telemetry_model.dart
// Live telemetry data parsed from F1 25 UDP packets.
// Fields are nullable – do not display data that wasn't received.

class TelemetryState {
  final double? speed; // km/h or mph depending on settings
  final double? rpm;
  final int? gear; // 0=R, 1=N, 2..9=actual gear
  final double? throttle; // 0..1
  final double? brake; // 0..1
  final double? steering; // -1..1
  final double? ersDeployLevel; // 0..1
  final double? fuelLevel; // kg remaining
  final int? position; // race position
  final int? currentLap;
  final Duration? lastLapTime;
  final Duration? currentLapTime;
  final Duration? bestLapTime;
  final double? tyreWearFl;
  final double? tyreWearFr;
  final double? tyreWearRl;
  final double? tyreWearRr;
  final double? tyreTempFl;
  final double? tyreTempFr;
  final double? tyreTempRl;
  final double? tyreTempRr;
  final bool? drsAllowed;
  final int? sessionType; // from F1 25 packet
  final int? totalLaps;
  final double? ersStoreEnergy; // Joules or scaled value
  final double? fuelRemainingLaps;
  final DateTime receivedAt;

  // Compatibility getters for UI convenience
  bool get drsAvailable => drsAllowed == true;
  bool get drsEngaged => drsActive == true;
  double get speedKmh => speed ?? 0.0;
  double get rpmPercent => ((rpm ?? 0.0) / 13500.0).clamp(0.0, 1.0);
  bool? get drsActive => drsAllowed;
  int? get ersDeployMode =>
      (ersDeployLevel != null && ersDeployLevel! > 0) ? 1 : 0;
  double? get tyreTempFL => tyreTempFl;
  double? get tyreTempFR => tyreTempFr;
  double? get tyreTempRL => tyreTempRl;
  double? get tyreTempRR => tyreTempRr;

  /// Formatted gear indicator ('R', 'N', '1'..'8', or '-' if missing/stale)
  String get gearString {
    if (gear == null) return '-';
    if (gear == -1) return 'R';
    if (gear == 0) return 'N';
    return '$gear';
  }

  /// Whether telemetry contains a valid gear value
  bool get hasValidGear => gear != null;

  const TelemetryState({
    this.speed,
    this.rpm,
    this.gear,
    this.throttle,
    this.brake,
    this.steering,
    this.ersDeployLevel,
    this.fuelLevel,
    this.position,
    this.currentLap,
    this.totalLaps,
    this.ersStoreEnergy,
    this.fuelRemainingLaps,
    this.lastLapTime,
    this.currentLapTime,
    this.bestLapTime,
    this.tyreWearFl,
    this.tyreWearFr,
    this.tyreWearRl,
    this.tyreWearRr,
    this.tyreTempFl,
    this.tyreTempFr,
    this.tyreTempRl,
    this.tyreTempRr,
    this.drsAllowed,
    this.sessionType,
    required this.receivedAt,
  });

  static TelemetryState empty() => TelemetryState(receivedAt: DateTime.now());

  TelemetryState copyWith({
    double? speed,
    double? rpm,
    int? gear,
    double? throttle,
    double? brake,
    double? steering,
    double? ersDeployLevel,
    double? fuelLevel,
    int? position,
    int? currentLap,
    int? totalLaps,
    double? ersStoreEnergy,
    double? fuelRemainingLaps,
    Duration? lastLapTime,
    Duration? currentLapTime,
    Duration? bestLapTime,
    double? tyreWearFl,
    double? tyreWearFr,
    double? tyreWearRl,
    double? tyreWearRr,
    double? tyreTempFl,
    double? tyreTempFr,
    double? tyreTempRl,
    double? tyreTempRr,
    bool? drsAllowed,
    int? sessionType,
    DateTime? receivedAt,
  }) =>
      TelemetryState(
        speed: speed ?? this.speed,
        rpm: rpm ?? this.rpm,
        gear: gear ?? this.gear,
        throttle: throttle ?? this.throttle,
        brake: brake ?? this.brake,
        steering: steering ?? this.steering,
        ersDeployLevel: ersDeployLevel ?? this.ersDeployLevel,
        fuelLevel: fuelLevel ?? this.fuelLevel,
        position: position ?? this.position,
        currentLap: currentLap ?? this.currentLap,
        totalLaps: totalLaps ?? this.totalLaps,
        ersStoreEnergy: ersStoreEnergy ?? this.ersStoreEnergy,
        fuelRemainingLaps: fuelRemainingLaps ?? this.fuelRemainingLaps,
        lastLapTime: lastLapTime ?? this.lastLapTime,
        currentLapTime: currentLapTime ?? this.currentLapTime,
        bestLapTime: bestLapTime ?? this.bestLapTime,
        tyreWearFl: tyreWearFl ?? this.tyreWearFl,
        tyreWearFr: tyreWearFr ?? this.tyreWearFr,
        tyreWearRl: tyreWearRl ?? this.tyreWearRl,
        tyreWearRr: tyreWearRr ?? this.tyreWearRr,
        tyreTempFl: tyreTempFl ?? this.tyreTempFl,
        tyreTempFr: tyreTempFr ?? this.tyreTempFr,
        tyreTempRl: tyreTempRl ?? this.tyreTempRl,
        tyreTempRr: tyreTempRr ?? this.tyreTempRr,
        drsAllowed: drsAllowed ?? this.drsAllowed,
        sessionType: sessionType ?? this.sessionType,
        receivedAt: receivedAt ?? this.receivedAt,
      );

  /// Merge incoming partial telemetry dictionary without overwriting valid data
  TelemetryState mergeWith(Map<String, dynamic> j) {
    return copyWith(
      speed: j.containsKey('speed') && j['speed'] != null
          ? (j['speed'] as num).toDouble()
          : speed,
      rpm: j.containsKey('rpm') && j['rpm'] != null
          ? (j['rpm'] as num).toDouble()
          : rpm,
      gear: j.containsKey('gear') && j['gear'] != null
          ? (j['gear'] as num).toInt()
          : gear,
      throttle: j.containsKey('throttle') && j['throttle'] != null
          ? (j['throttle'] as num).toDouble()
          : throttle,
      brake: j.containsKey('brake') && j['brake'] != null
          ? (j['brake'] as num).toDouble()
          : brake,
      steering: j.containsKey('steering') && j['steering'] != null
          ? (j['steering'] as num).toDouble()
          : steering,
      ersDeployLevel:
          j.containsKey('ersDeployLevel') && j['ersDeployLevel'] != null
              ? (j['ersDeployLevel'] as num).toDouble()
              : ersDeployLevel,
      fuelLevel: j.containsKey('fuelLevel') && j['fuelLevel'] != null
          ? (j['fuelLevel'] as num).toDouble()
          : fuelLevel,
      position: j.containsKey('position') && j['position'] != null
          ? (j['position'] as num).toInt()
          : position,
      currentLap: j.containsKey('currentLap') && j['currentLap'] != null
          ? (j['currentLap'] as num).toInt()
          : currentLap,
      totalLaps: j.containsKey('totalLaps') && j['totalLaps'] != null
          ? (j['totalLaps'] as num).toInt()
          : totalLaps,
      ersStoreEnergy:
          j.containsKey('ersStoreEnergy') && j['ersStoreEnergy'] != null
              ? (j['ersStoreEnergy'] as num).toDouble()
              : ersStoreEnergy,
      fuelRemainingLaps:
          j.containsKey('fuelRemainingLaps') && j['fuelRemainingLaps'] != null
              ? (j['fuelRemainingLaps'] as num).toDouble()
              : fuelRemainingLaps,
      lastLapTime: j.containsKey('lastLapTimeMs') && j['lastLapTimeMs'] != null
          ? Duration(milliseconds: (j['lastLapTimeMs'] as num).toInt())
          : lastLapTime,
      currentLapTime:
          j.containsKey('currentLapTimeMs') && j['currentLapTimeMs'] != null
              ? Duration(milliseconds: (j['currentLapTimeMs'] as num).toInt())
              : currentLapTime,
      bestLapTime: j.containsKey('bestLapTimeMs') && j['bestLapTimeMs'] != null
          ? Duration(milliseconds: (j['bestLapTimeMs'] as num).toInt())
          : bestLapTime,
      tyreWearFl: j.containsKey('tyreWearFl') && j['tyreWearFl'] != null
          ? (j['tyreWearFl'] as num).toDouble()
          : tyreWearFl,
      tyreWearFr: j.containsKey('tyreWearFr') && j['tyreWearFr'] != null
          ? (j['tyreWearFr'] as num).toDouble()
          : tyreWearFr,
      tyreWearRl: j.containsKey('tyreWearRl') && j['tyreWearRl'] != null
          ? (j['tyreWearRl'] as num).toDouble()
          : tyreWearRl,
      tyreWearRr: j.containsKey('tyreWearRr') && j['tyreWearRr'] != null
          ? (j['tyreWearRr'] as num).toDouble()
          : tyreWearRr,
      tyreTempFl: j.containsKey('tyreTempFl') && j['tyreTempFl'] != null
          ? (j['tyreTempFl'] as num).toDouble()
          : tyreTempFl,
      tyreTempFr: j.containsKey('tyreTempFr') && j['tyreTempFr'] != null
          ? (j['tyreTempFr'] as num).toDouble()
          : tyreTempFr,
      tyreTempRl: j.containsKey('tyreTempRl') && j['tyreTempRl'] != null
          ? (j['tyreTempRl'] as num).toDouble()
          : tyreTempRl,
      tyreTempRr: j.containsKey('tyreTempRr') && j['tyreTempRr'] != null
          ? (j['tyreTempRr'] as num).toDouble()
          : tyreTempRr,
      drsAllowed: j.containsKey('drsAllowed')
          ? (j['drsAllowed'] is bool
              ? j['drsAllowed'] as bool
              : (j['drsAllowed'] as num?)?.toInt() == 1)
          : drsAllowed,
      sessionType: j.containsKey('sessionType') && j['sessionType'] != null
          ? (j['sessionType'] as num).toInt()
          : sessionType,
      receivedAt: DateTime.now(),
    );
  }

  /// Parse from hub-forwarded telemetry JSON.
  factory TelemetryState.fromJson(Map<String, dynamic> j) => TelemetryState(
        speed: (j['speed'] as num?)?.toDouble(),
        rpm: (j['rpm'] as num?)?.toDouble(),
        gear: (j['gear'] as num?)?.toInt(),
        throttle: (j['throttle'] as num?)?.toDouble(),
        brake: (j['brake'] as num?)?.toDouble(),
        steering: (j['steering'] as num?)?.toDouble(),
        ersDeployLevel: (j['ersDeployLevel'] as num?)?.toDouble(),
        fuelLevel: (j['fuelLevel'] as num?)?.toDouble(),
        position: (j['position'] as num?)?.toInt(),
        currentLap: (j['currentLap'] as num?)?.toInt(),
        totalLaps: (j['totalLaps'] as num?)?.toInt(),
        ersStoreEnergy: (j['ersStoreEnergy'] as num?)?.toDouble(),
        fuelRemainingLaps: (j['fuelRemainingLaps'] as num?)?.toDouble(),
        lastLapTime: j['lastLapTimeMs'] != null
            ? Duration(milliseconds: (j['lastLapTimeMs'] as num).toInt())
            : null,
        currentLapTime: j['currentLapTimeMs'] != null
            ? Duration(milliseconds: (j['currentLapTimeMs'] as num).toInt())
            : null,
        bestLapTime: j['bestLapTimeMs'] != null
            ? Duration(milliseconds: (j['bestLapTimeMs'] as num).toInt())
            : null,
        tyreWearFl: (j['tyreWearFl'] as num?)?.toDouble(),
        tyreWearFr: (j['tyreWearFr'] as num?)?.toDouble(),
        tyreWearRl: (j['tyreWearRl'] as num?)?.toDouble(),
        tyreWearRr: (j['tyreWearRr'] as num?)?.toDouble(),
        tyreTempFl: (j['tyreTempFl'] as num?)?.toDouble(),
        tyreTempFr: (j['tyreTempFr'] as num?)?.toDouble(),
        tyreTempRl: (j['tyreTempRl'] as num?)?.toDouble(),
        tyreTempRr: (j['tyreTempRr'] as num?)?.toDouble(),
        drsAllowed: j['drsAllowed'] is bool
            ? j['drsAllowed'] as bool
            : (j['drsAllowed'] as num?)?.toInt() == 1,
        sessionType: (j['sessionType'] as num?)?.toInt(),
        receivedAt: DateTime.now(),
      );
}
