import 'dart:math' as math;

/// What the phone measured while it faced one slice of the horizon.
class SurveySector {
  SurveySector._(this.index, this.centerDegrees);

  /// Position in the survey, clockwise from north.
  final int index;

  /// The middle of the slice, in degrees from north.
  final double centerDegrees;

  /// How far to turn from a heading to face this slice: 0 to 180 degrees to the
  /// right, or down to -180 to the left.
  double turnFrom(double headingDegrees) {
    final turn = (centerDegrees - headingDegrees) % 360;
    return turn > 180 ? turn - 360 : turn;
  }

  int _count = 0;
  double _mean = 0;
  double _squares = 0;

  /// How many separate measurements the slice holds.
  int get count => _count;

  /// Their mean in dBm, or `null` while there are none.
  double? get meanDbm => _count == 0 ? null : _mean;

  void _add(int dbm) {
    // Welford's running mean and sum of squared deviations.
    _count++;
    final delta = dbm - _mean;
    _mean += delta / _count;
    _squares += delta * (dbm - _mean);
  }
}

/// The outcome of a finished [TurnSurvey].
class SurveyResult {
  const SurveyResult._({
    required this.best,
    required this.advantageDb,
    required this.isClear,
  });

  /// The slice with the highest mean.
  final SurveySector best;

  /// How far [best] is above the mean of all slices, in dB.
  final double advantageDb;

  /// Whether the difference is large enough to mean anything. When this is
  /// false, no direction was better than the others and [best] is only noise.
  final bool isClear;
}

/// Finds which way to face for a stronger signal, from real measurements.
///
/// Android has no API for the direction of a cell tower, and this class does
/// not claim one. The person turns around slowly while the app feeds in each
/// signal reading with the heading at that moment. The survey averages the
/// readings per slice of the horizon and says which one was strongest.
///
/// That is a statement about the spot, the phone and the body that shields it.
/// Walls and reflections shape it, so the best direction to face is often
/// **not** where the tower stands. Don't use it to aim a directional antenna.
///
/// ```dart
/// final survey = TurnSurvey();
/// survey.add(headingDegrees: 94, dbm: -88, measuredAt: cell.measuredAt);
/// // ... after a full turn
/// final result = survey.result;
/// if (result != null && result.isClear) {
///   print('Face ${result.best.centerDegrees}°');
/// }
/// ```
class TurnSurvey {
  /// Creates an empty survey.
  ///
  /// The horizon is cut into [sectorCount] slices, and each needs
  /// [samplesPerSector] measurements. A result is clear only when the best slice
  /// is at least [minAdvantageDb] above the mean.
  TurnSurvey({
    this.sectorCount = 12,
    this.samplesPerSector = 3,
    this.minAdvantageDb = 3,
  }) : assert(sectorCount >= 4, 'A survey needs at least 4 sectors'),
       assert(samplesPerSector >= 1, 'A sector needs at least 1 sample'),
       sectors = List.unmodifiable([
         for (var i = 0; i < sectorCount; i++)
           SurveySector._(i, i * 360 / sectorCount),
       ]);

  /// How many slices the horizon is cut into.
  final int sectorCount;

  /// How many measurements each slice needs.
  final int samplesPerSector;

  /// The smallest lead, in dB, that counts as a clear result.
  final double minAdvantageDb;

  /// The slices, clockwise from north. The first is centred on north.
  final List<SurveySector> sectors;

  DateTime? _lastMeasuredAt;
  Object? _cell;
  bool _cellChanged = false;

  /// Whether the phone moved to another cell during the survey. Readings from
  /// two cells can't be compared, so [result] is then never clear.
  bool get cellChanged => _cellChanged;

  /// The slice that a heading falls in.
  SurveySector sectorAt(double headingDegrees) {
    final width = 360 / sectorCount;
    final index = ((headingDegrees % 360) / width).round() % sectorCount;
    return sectors[index];
  }

  /// Adds one reading and returns whether it counted.
  ///
  /// Android often repeats its last measurement. Pass [measuredAt] so that a
  /// repeat is dropped and not counted twice. Pass anything that identifies the
  /// serving cell as [cell], such as its `globalId`, to have a change noticed.
  bool add({
    required double headingDegrees,
    required int dbm,
    DateTime? measuredAt,
    Object? cell,
  }) {
    if (measuredAt != null && measuredAt == _lastMeasuredAt) return false;
    _lastMeasuredAt = measuredAt ?? _lastMeasuredAt;
    if (cell != null) {
      if (_cell != null && _cell != cell) _cellChanged = true;
      _cell = cell;
    }
    sectorAt(headingDegrees)._add(dbm);
    return true;
  }

  /// How much of the turn is done, 0 to 1.
  double get progress {
    var done = 0;
    for (final sector in sectors) {
      done += math.min(sector.count, samplesPerSector);
    }
    return done / (sectorCount * samplesPerSector);
  }

  /// The outcome, or `null` until every slice has its measurements.
  SurveyResult? get result {
    if (sectors.any((sector) => sector.count < samplesPerSector)) return null;
    final best = sectors.reduce((a, b) => b._mean > a._mean ? b : a);
    final mean =
        sectors.fold(0.0, (sum, sector) => sum + sector._mean) / sectorCount;
    final advantage = best._mean - mean;

    // The lead also has to beat the scatter inside the slices: two standard
    // errors of the best slice's mean.
    final squares = sectors.fold(0.0, (sum, sector) => sum + sector._squares);
    final freedom = sectors.fold(0, (sum, sector) => sum + sector.count - 1);
    final variance = freedom == 0 ? 0.0 : squares / freedom;
    final noise = 2 * math.sqrt(variance / best.count);

    return SurveyResult._(
      best: best,
      advantageDb: advantage,
      isClear:
          !_cellChanged && advantage >= minAdvantageDb && advantage >= noise,
    );
  }
}
