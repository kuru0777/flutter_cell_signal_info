import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_cell_signal_info/flutter_cell_signal_info.dart';

import 'hunt_model.dart';
import 'radio_model.dart';
import 'radio_source.dart';
import 'records_model.dart';

/// The search for where the towers stand, from readings taken on the way.
///
/// This is the only part of the app that reads the position. It does so from
/// the press of the button until the next one, and only while the app is in view.
class TowerModel extends ChangeNotifier {
  TowerModel(this.radio, this.hunt, this.records) {
    radio.addListener(_onRadio);
    records.addListener(_onRecords);
    hunt.addListener(notifyListeners);
  }

  final RadioModel radio;
  final HuntModel hunt;
  final RecordsModel records;

  StreamSubscription<PhonePosition>? _positions;
  bool searching = false;

  /// Why there is no position, or `null` when there is no problem.
  Object? problem;

  PhonePosition? position;
  DateTime? _positionAt;
  CellularInfo? _lastRead;
  DateTime? _lastMeasuredAt;

  /// A drive passes many towers, and each keeps its own search.
  final Map<Object, TowerSearch> _searches = {};
  final Map<Object, TowerEstimate?> _estimates = {};

  /// What the records say, kept so that a lookup runs once per tower.
  final Map<Object, TowerEstimate?> _recorded = {};

  CellReading? get _cell =>
      hunt.target ?? hunt.live ?? radio.cellular?.servingCell;

  Object? get _site {
    final cell = _cell;
    return cell == null ? null : TowerSearch.siteOf(cell);
  }

  TowerEstimate? _recordOf(CellReading cell) =>
      _recorded.putIfAbsent(TowerSearch.siteOf(cell), () {
        // The demo's cells are made up, so nothing real is known of them.
        return radio.source.isDemo ? null : records.lookUp(cell);
      });

  /// Whether there are records and the tower in question is not in them.
  bool get isUnrecorded {
    final cell = _cell;
    return cell?.cellId != null &&
        records.records != null &&
        !radio.source.isDemo &&
        _recordOf(cell!) == null;
  }

  /// How many recorded cells belong to the network of the cell in question.
  int get networkCells {
    final cell = _cell;
    return cell == null ? 0 : records.records?.countOfNetwork(cell) ?? 0;
  }

  List<TowerEstimate> _nearby = const [];
  Object? _nearbySite;
  PhonePosition? _nearbyFrom;

  /// Recorded towers of the same network around the phone. The tower in question
  /// may be none of them, but the network has to stand somewhere near.
  List<TowerEstimate> get nearby {
    final cell = _cell;
    final position = this.position;
    final records = this.records.records;
    if (cell == null ||
        position == null ||
        records == null ||
        radio.source.isDemo) {
      return const [];
    }
    final from = _nearbyFrom;
    if (from == null ||
        _nearbySite != _site ||
        TowerEstimate.recorded(
              latitude: from.latitude,
              longitude: from.longitude,
              radiusMeters: 1,
            ).distanceFrom(position.latitude, position.longitude) >
            200) {
      _nearbySite = _site;
      _nearbyFrom = position;
      _nearby = records.near(
        cell,
        latitude: position.latitude,
        longitude: position.longitude,
      );
    }
    return _nearby;
  }

  /// The search for the tower in question: the hunted one, or the one in use.
  TowerSearch? get search => _searches[_site];

  /// The measured place, or until there is one, the recorded place.
  TowerEstimate? get estimate {
    final cell = _cell;
    return cell == null
        ? null
        : _estimates[TowerSearch.siteOf(cell)] ?? _recordOf(cell);
  }

  /// Whether the estimate says a side to look at. Inside the smaller
  /// circle every side is possible.
  bool get hasWay {
    final estimate = this.estimate;
    final position = this.position;
    return estimate != null &&
        position != null &&
        estimate.halfRadiusMeters <
            estimate.distanceFrom(position.latitude, position.longitude);
  }

  /// Every other tower that was located on the way.
  Iterable<TowerEstimate> get others => [
    for (final MapEntry(:key, :value) in _estimates.entries)
      if (key != _site && value != null) value,
  ];

  void start() {
    searching = true;
    problem = null;
    wake();
    notifyListeners();
  }

  void stop() {
    searching = false;
    sleep();
    notifyListeners();
  }

  void sleep() {
    unawaited(_positions?.cancel());
    _positions = null;
    _positionAt = null;
  }

  void wake() {
    if (!searching) return;
    _positions ??= radio.source.positions().listen(
      (value) {
        position = value;
        _positionAt = DateTime.now();
        notifyListeners();
      },
      onError: (Object error) {
        problem = error;
        stop();
      },
    );
  }

  /// Drops everything, for another source.
  void reset() {
    stop();
    problem = null;
    position = null;
    _nearbyFrom = null;
    _searches.clear();
    _estimates.clear();
    _recorded.clear();
  }

  void _onRecords() {
    _recorded.clear();
    _nearbyFrom = null;
    notifyListeners();
  }

  void _onRadio() {
    final info = radio.cellular;
    if (identical(info, _lastRead)) return;
    _lastRead = info;
    final position = this.position;
    final at = _positionAt;
    // A reading belongs to where the phone is now, not to where it last knew.
    if (!searching || info == null || position == null || at == null) return;
    if (DateTime.now().difference(at) > const Duration(seconds: 6)) return;
    final serving = info.servingCell;
    final target = hunt.target?.airId;
    final hunted = target == null
        ? null
        : info.cells.where((cell) => cell.airId == target).firstOrNull;
    if (serving?.measuredAt != null && serving!.measuredAt == _lastMeasuredAt) {
      return;
    }
    _lastMeasuredAt = serving?.measuredAt;
    for (final cell in {?serving, ?hunted}) {
      final site = TowerSearch.siteOf(cell);
      final search = _searches[site] ??= TowerSearch(cell);
      final record = _recordOf(cell);
      if (record != null) search.expectNear(record);
      final before = search.places.length;
      final counted = search.add(
        cell,
        latitude: position.latitude,
        longitude: position.longitude,
        accuracyMeters: position.accuracyMeters,
      );
      // The more places, the longer it takes and the less one more adds.
      final places = search.places.length;
      if (counted && places > before && places % (1 + places ~/ 50) == 0) {
        _estimates[site] = search.estimate();
      }
    }
    notifyListeners();
  }

  bool _disposed = false;

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    radio.removeListener(_onRadio);
    hunt.removeListener(notifyListeners);
    records.removeListener(_onRecords);
    unawaited(_positions?.cancel());
    super.dispose();
  }
}
