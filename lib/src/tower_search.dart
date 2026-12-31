import 'dart:math' as math;
import 'dart:typed_data';

import 'cell_reading.dart';

/// Where a tower probably stands, worked out by a [TowerSearch].
class TowerEstimate {
  const TowerEstimate._({
    required this.latitude,
    required this.longitude,
    required this.radiusMeters,
    required this.halfRadiusMeters,
    required this.usedTiming,
    required this.spots,
  }) : isRecorded = false;

  /// A place that comes from a cell database and not from a [TowerSearch].
  ///
  /// Databases average the positions of phones that heard the cell, so the
  /// place is the middle of the covered area. The tower can stand at its edge;
  /// [radiusMeters] says how far that may be.
  const TowerEstimate.recorded({
    required this.latitude,
    required this.longitude,
    required this.radiusMeters,
  }) : halfRadiusMeters = radiusMeters * 0.55,
       usedTiming = false,
       spots = const [],
       isRecorded = true;

  /// Whether it was looked up instead of measured.
  final bool isRecorded;

  /// The middle of the likeliest ground, in degrees.
  final double latitude;

  /// The middle of the likeliest ground, in degrees.
  final double longitude;

  /// The circle around the centre that holds the tower in four of five cases, as
  /// far as the model behind it fits the surroundings.
  final double radiusMeters;

  /// The smaller circle that holds the tower in every second case.
  final double halfRadiusMeters;

  /// Whether the modem's timing advance helped. It makes the result a lot
  /// tighter.
  final bool usedTiming;

  /// Everywhere the tower could well be, for drawing on a map. The shape says
  /// more than the circle: a straight way leaves one patch on either side.
  final List<LikelySpot> spots;

  /// How far the centre is from a place, in metres.
  double distanceFrom(double latitude, double longitude) {
    final (east, north) = _offset(latitude, longitude);
    return math.sqrt(east * east + north * north);
  }

  /// Which way the centre is from a place, in degrees from true north.
  double bearingFrom(double latitude, double longitude) {
    final (east, north) = _offset(latitude, longitude);
    return math.atan2(east, north) * 180 / math.pi % 360;
  }

  (double, double) _offset(double fromLatitude, double fromLongitude) =>
      _Plane(fromLatitude, fromLongitude).toMeters(latitude, longitude);
}

/// A patch of ground where the tower could be.
class LikelySpot {
  const LikelySpot._(
    this.latitude,
    this.longitude,
    this.sizeMeters,
    this.likelihood,
  );

  /// The middle of the patch, in degrees.
  final double latitude;

  /// The middle of the patch, in degrees.
  final double longitude;

  /// How wide the patch is, in metres.
  final double sizeMeters;

  /// How likely the ground here is next to the best spot, up to 1.
  final double likelihood;
}

/// One place where a [TowerSearch] measured.
class SearchPlace {
  SearchPlace._(this._cell, this.latitude, this.longitude);

  final Object _cell;

  /// Mean position of the measurements, in degrees.
  double latitude;

  /// Mean position of the measurements, in degrees.
  double longitude;

  int _count = 0;
  double _dbm = 0;
  double? _nearest;
  double? _farthest;

  /// Mean strength in dBm.
  double get meanDbm => _dbm;
}

/// Works out where a cell tower probably stands, from the strength measured in
/// many places.
///
/// One place is not enough: a phone measures how strong a cell is, but not from
/// which side it comes. So the person walks or drives around while the app feeds
/// in each reading together with the phone's position. The search then asks for
/// every point around: if the tower stood here, how well would these strengths
/// fit?
///
/// ```dart
/// final search = TowerSearch(cell);
/// // For each new reading:
/// search.add(cell, latitude: position.latitude, longitude: position.longitude);
///
/// final estimate = search.estimate(); // null until there is enough to go by
/// print('${estimate?.radiusMeters.round()} m around the centre');
/// ```
///
/// **The result is an estimate, with an honest circle around it.** It rests on
/// these published models and assumptions, not on a measurement of direction:
///
/// * Strength falls with distance as in 3GPP's urban macro model (TR 36.942):
///   about -100 dBm at 1 km on 2 GHz, and 25 to 40 dB less per tenfold distance.
///   The level of each cell may be off by 12 dB either way, so what counts is
///   how the strength changes from place to place.
/// * Buildings raise or lower the strength by 7 dB, for some 50 metres at a time.
/// * Where the modem reports a timing advance, the tower is not farther than
///   that path.
/// * Before any measurement, a spot within a kilometre is as likely as another,
///   and one farther out is less so.
///
/// A straight road can't tell the left side from the right one. The circle stays
/// wide until the route has turned a corner. Small indoor cells break the model.
///
/// The search holds the places it was given in memory and sends them nowhere.
class TowerSearch {
  /// Starts a search for the tower of [cell].
  TowerSearch(CellReading cell) : site = siteOf(cell);

  /// What the search follows: all cells of one LTE site, or a single cell.
  final Object site;

  /// The places measured so far.
  List<SearchPlace> get places => List.unmodifiable(_places);
  final List<SearchPlace> _places = [];

  /// Fewest places that an estimate needs.
  static const minPlaces = 8;

  /// Narrowest spread of places, in metres, that an estimate needs.
  static const minSpreadMeters = 200.0;

  static const _placeMeters = 40.0;
  static const _maxPlaces = 250;

  _Plane? _plane;

  /// What tells the tower of a cell from others.
  ///
  /// An LTE cell identity holds the number of its base station in all but the
  /// last eight bits, so the three sides of one tower count together. On other
  /// technologies the split is not fixed, and it is the cell itself.
  static Object siteOf(CellReading cell) =>
      cell.technology == CellTechnology.lte && cell.cellId != null
      ? (cell.technology, cell.mcc, cell.mnc, cell.cellId! >> 8)
      : cell.cellId != null
      ? (cell.technology, cell.mcc, cell.mnc, cell.cellId)
      : cell.airId;

  /// Adds a reading that was taken at a position, in degrees, and returns
  /// whether it counted.
  ///
  /// It does not when it belongs to another tower, has no strength, or when the
  /// position is more than 60 metres uncertain. A stay in one place counts as
  /// one place, however long it is.
  bool add(
    CellReading cell, {
    required double latitude,
    required double longitude,
    double? accuracyMeters,
  }) {
    final dbm = cell.dbm;
    if (dbm == null || siteOf(cell) != site) return false;
    if (accuracyMeters != null && accuracyMeters > 60) return false;
    final plane = _plane ??= _Plane(latitude, longitude);
    final (east, north) = plane.toMeters(latitude, longitude);
    SearchPlace? place;
    for (final other in _places) {
      if (other._cell != cell.airId) continue;
      final (x, y) = plane.toMeters(other.latitude, other.longitude);
      if ((x - east).abs() < _placeMeters / 2 &&
          (y - north).abs() < _placeMeters / 2) {
        place = other;
        break;
      }
    }
    if (place == null) {
      if (_places.length >= _maxPlaces) return false;
      place = SearchPlace._(cell.airId, latitude, longitude);
      _places.add(place);
    }
    final count = ++place._count;
    place
      .._dbm += (dbm - place._dbm) / count
      ..latitude += (latitude - place.latitude) / count
      ..longitude += (longitude - place.longitude) / count;
    final range = cell.distance;
    if (range != null) {
      place
        .._nearest = math.min(
          place._nearest ?? range.minMeters,
          range.minMeters,
        )
        .._farthest = math.min(
          place._farthest ?? range.maxMeters,
          range.maxMeters,
        );
    }
    _megahertz ??= cell.frequencyMhz;
    return true;
  }

  double? _megahertz;
  TowerEstimate? _record;

  /// Tells the search where a database has the tower. The measurements then
  /// start from there, and outweigh it once they say something else.
  // ignore: use_setters_to_change_properties
  void expectNear(TowerEstimate record) => _record = record;

  /// The longer side of the area that the places cover, in metres.
  double get spreadMeters {
    final plane = _plane;
    if (plane == null) return 0;
    final points = [
      for (final p in _places) plane.toMeters(p.latitude, p.longitude),
    ];
    double side(Iterable<double> v) => v.reduce(math.max) - v.reduce(math.min);
    return math.max(
      side(points.map((p) => p.$1)),
      side(points.map((p) => p.$2)),
    );
  }

  // The model. Strength at 1 km on 2 GHz: 15 dBm per subcarrier, 13 dB of
  // antenna gain after losses, minus 128.1 dB of path.
  static const _levelAtKilometer = -100.0;
  static const _levelSpread = 12.0;

  // Around that, neighbouring places go up and down together: behind the same
  // houses, and on the same side of an antenna that favours one direction.
  static const _houses = (spread: 7.0, meters: 50.0);
  static const _antenna = (spread: 2.0, meters: 300.0);
  static const _noise = 2.0;
  static const _slopes = [25.0, 30.0, 35.0, 40.0];

  /// The likely place of the tower, or `null` while there is too little to go
  /// by. Takes from some milliseconds to a tenth of a second; call it after
  /// new places, not on every frame.
  TowerEstimate? estimate() {
    final plane = _plane;
    if (plane == null ||
        _places.length < minPlaces ||
        spreadMeters < minSpreadMeters) {
      return null;
    }
    final count = _places.length;
    final xs = List<double>.filled(count, 0);
    final ys = List<double>.filled(count, 0);
    final cells = <Object, int>{};
    final cellOf = List<int>.filled(count, 0);
    var middleX = 0.0;
    var middleY = 0.0;
    for (final (i, place) in _places.indexed) {
      final (x, y) = plane.toMeters(place.latitude, place.longitude);
      xs[i] = x;
      ys[i] = y;
      cellOf[i] = cells.putIfAbsent(place._cell, () => cells.length);
      middleX += x / count;
      middleY += y / count;
    }
    // Lower frequencies carry farther (the 21 log f term of the same model).
    final level =
        _levelAtKilometer -
        21 * math.log((_megahertz ?? 2000) / 2000) / math.ln10;
    final timed = _timingIsAlive;

    final root = _spreadRoot(xs, ys, cellOf);
    final rest = List<double>.generate(count, (i) => _places[i]._dbm - level);
    _solve(root, rest);
    var restSquares = 0.0;
    for (final value in rest) {
      restSquares += value * value;
    }

    final record = _record;
    final (recordX, recordY) = record == null
        ? (0.0, 0.0)
        : plane.toMeters(record.latitude, record.longitude);

    const rings = 44;
    const spokes = 72;
    const inner = 15.0;
    const outer = 15000.0;
    final weights = List<double>.filled(
      rings * spokes,
      double.negativeInfinity,
    );
    final logs = Float64List(count);
    (double, double) at(int index) {
      final r =
          inner * math.pow(outer / inner, (index ~/ spokes) / (rings - 1));
      final a = index % spokes * 2 * math.pi / spokes;
      return (middleX + r * math.sin(a), middleY + r * math.cos(a));
    }

    for (var index = 0; index < weights.length; index++) {
      final (x, y) = at(index);
      var timing = 0.0;
      for (var i = 0; i < count; i++) {
        final dx = x - xs[i];
        final dy = y - ys[i];
        // The antenna hangs some 25 m up, so nothing is nearer than that.
        final d = math.sqrt(dx * dx + dy * dy + 625);
        logs[i] = math.log(d / 1000) / math.ln10;
        if (timed) timing += _timingFit(_places[i], d);
      }
      // How far off the strengths are, with neighbours counted together.
      _solve(root, logs);
      var both = 0.0;
      var logSquares = 0.0;
      for (var i = 0; i < count; i++) {
        both += rest[i] * logs[i];
        logSquares += logs[i] * logs[i];
      }
      // Averages over the slopes instead of trusting one of them.
      var fit = double.negativeInfinity;
      for (final slope in _slopes) {
        final squares =
            restSquares + 2 * slope * both + slope * slope * logSquares;
        fit = _logSum(fit, -squares / 2);
      }
      // Any spot within a kilometre is as likely as another before measuring,
      // and farther ones less so. The rings grow, so their area counts.
      final dx = x - middleX;
      final dy = y - middleY;
      final r2 = dx * dx + dy * dy;
      weights[index] =
          fit +
          timing * 0.7 / (1 + count / 150) +
          math.log(r2) -
          1.5 * math.log(r2 + 1e6);
      if (record != null) {
        // Falls off slowly, because a record can be plain wrong.
        final off =
            (math.pow(x - recordX, 2) + math.pow(y - recordY, 2)) /
            math.pow(record.halfRadiusMeters, 2);
        weights[index] -= 1.5 * math.log(1 + off);
      }
    }

    final best = weights.reduce(math.max);
    var total = 0.0;
    for (var i = 0; i < weights.length; i++) {
      total += weights[i] = math.exp(weights[i] - best);
    }
    // Per square metre, because the outer patches are larger.
    double ground(int i) {
      final (x, y) = at(i);
      return weights[i] / (math.pow(x - middleX, 2) + math.pow(y - middleY, 2));
    }

    var top = 0.0;
    for (var i = 0; i < weights.length; i++) {
      top = math.max(top, ground(i));
    }
    // The middle of the likeliest ground. The mean would be pulled away by the
    // many unlikely places far out.
    var share = 0.0;
    var east = 0.0;
    var north = 0.0;
    for (var i = 0; i < weights.length; i++) {
      if (ground(i) < 0.5 * top) continue;
      final (x, y) = at(i);
      share += weights[i];
      east += weights[i] * x;
      north += weights[i] * y;
    }
    east /= share;
    north /= share;
    final far = [
      for (var i = 0; i < weights.length; i++)
        if (weights[i] > 1e-6)
          (
            math.sqrt(
              math.pow(at(i).$1 - east, 2) + math.pow(at(i).$2 - north, 2),
            ),
            weights[i],
          ),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    var held = 0.0;
    var radius = 0.0;
    double? half;
    for (final (distance, weight) in far) {
      held += weight;
      radius = distance;
      if (held >= 0.5 * total) half ??= distance;
      if (held >= 0.8 * total) break;
    }
    final spots = <LikelySpot>[];
    for (var i = 0; i < weights.length; i++) {
      final likelihood = ground(i) / top;
      if (likelihood < 0.08) continue;
      final (x, y) = at(i);
      final (latitude, longitude) = plane.toDegrees(x, y);
      final r = math.sqrt(math.pow(x - middleX, 2) + math.pow(y - middleY, 2));
      spots.add(
        LikelySpot._(
          latitude,
          longitude,
          r * (math.pow(outer / inner, 1 / (rings - 1)) - 1),
          likelihood,
        ),
      );
    }
    final (latitude, longitude) = plane.toDegrees(east, north);
    return TowerEstimate._(
      latitude: latitude,
      longitude: longitude,
      radiusMeters: math.max(radius, 50),
      halfRadiusMeters: math.max(half ?? radius, 40),
      usedTiming: timed,
      spots: List.unmodifiable(spots),
    );
  }

  /// The lower triangular root of how the places vary together (Cholesky), row
  /// by row.
  static List<Float64List> _spreadRoot(
    List<double> xs,
    List<double> ys,
    List<int> cellOf,
  ) {
    double together(int i, int j) {
      final dx = xs[i] - xs[j];
      final dy = ys[i] - ys[j];
      final apart = math.sqrt(dx * dx + dy * dy);
      final houses =
          _houses.spread * _houses.spread * math.exp(-apart / _houses.meters);
      // The sides of a tower share the houses around, but each has its own
      // antenna and power.
      if (cellOf[i] != cellOf[j]) return houses / 2;
      return houses +
          _antenna.spread *
              _antenna.spread *
              math.exp(-apart / _antenna.meters) +
          _levelSpread * _levelSpread +
          (i == j ? _noise * _noise : 0);
    }

    final root = [for (var i = 0; i < xs.length; i++) Float64List(i + 1)];
    for (var i = 0; i < xs.length; i++) {
      final row = root[i];
      for (var j = 0; j <= i; j++) {
        final other = root[j];
        var sum = together(i, j);
        for (var k = 0; k < j; k++) {
          sum -= row[k] * other[k];
        }
        row[j] = i == j ? math.sqrt(math.max(sum, 1e-6)) : sum / other[j];
      }
    }
    return root;
  }

  /// Replaces [values] by the solution of root * x = values.
  static void _solve(List<Float64List> root, List<double> values) {
    for (var i = 0; i < values.length; i++) {
      final row = root[i];
      var sum = values[i];
      for (var k = 0; k < i; k++) {
        sum -= row[k] * values[k];
      }
      values[i] = sum / row[i];
    }
  }

  /// Some phones report the same timing advance everywhere. That says nothing.
  bool get _timingIsAlive {
    final values = {for (final p in _places) ?p._nearest};
    return values.length > 1;
  }

  static double _timingFit(SearchPlace place, double distance) {
    final near = place._nearest;
    final far = place._farthest;
    if (near == null || far == null) return 0;
    // A path is longer than the straight line when it goes around things, and
    // never shorter.
    final fit = distance > far
        ? -math.pow((distance - far) / 80, 2) / 2
        : distance < near
        ? -(near - distance) / 200
        : 0.0;
    // One wrong value must not rule out the right place.
    return math.max(fit, -4.0) / 2;
  }

  static double _logSum(double a, double b) {
    if (a == double.negativeInfinity) return b;
    final high = math.max(a, b);
    return high + math.log(1 + math.exp(math.min(a, b) - high));
  }
}

/// A flat map around a point. Good to a few metres within the reach of a tower.
class _Plane {
  _Plane(this._latitude, this._longitude)
    : _perLongitude =
          _perDegree * math.max(math.cos(_latitude * math.pi / 180), 0.01);

  static const _perDegree = 111320.0;

  final double _latitude;
  final double _longitude;
  final double _perLongitude;

  (double, double) toMeters(double latitude, double longitude) {
    // The short way around, also across the date line.
    final away = (longitude - _longitude + 540) % 360 - 180;
    return (away * _perLongitude, (latitude - _latitude) * _perDegree);
  }

  (double, double) toDegrees(double east, double north) => (
    _latitude + north / _perDegree,
    (_longitude + east / _perLongitude + 540) % 360 - 180,
  );
}
