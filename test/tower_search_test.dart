import 'dart:math' as math;

import 'package:flutter_cell_signal_info/flutter_cell_signal_info.dart';
import 'package:flutter_test/flutter_test.dart';

const _metersPerDegree = 111320.0;
const _latitude = 0.01;
const _longitude = 0.01;

CellReading lte(int dbm, {int site = 77, int side = 0, int? timing}) =>
    CellReading(
      technology: CellTechnology.lte,
      connection: CellConnection.primary,
      level: SignalLevel.good,
      dbm: dbm,
      mcc: '001',
      mnc: '01',
      areaCode: 1,
      cellId: (site << 8) + side,
      physicalCellId: side,
      channel: 1300,
      timingAdvance: timing,
    );

double _gauss(math.Random random) =>
    math.sqrt(-2 * math.log(1 - random.nextDouble())) *
    math.cos(2 * math.pi * random.nextDouble());

/// Strength that buildings add or take, smooth over some 50 metres.
class _Buildings {
  _Buildings(math.Random random) {
    for (var i = 0; i < 40; i++) {
      _waves.add((
        _gauss(random) / 50,
        _gauss(random) / 50,
        random.nextDouble() * 2 * math.pi,
      ));
    }
  }

  final _waves = <(double, double, double)>[];

  double at(double x, double y) =>
      7 *
      math.sqrt(2 / _waves.length) *
      _waves.fold(0.0, (sum, w) => sum + math.cos(w.$1 * x + w.$2 * y + w.$3));
}

/// A walk of [length] metres through a grid of streets, near a tower with three
/// sides whose power and surroundings the search does not know. Returns the
/// estimate and how far off it is.
(TowerEstimate?, double) walk(int seed, double length, {bool timing = false}) {
  final random = math.Random(seed);
  final slope = 28 + 14 * random.nextDouble();
  final power = -100 + 10 * _gauss(random);
  final sides = [for (var i = 0; i < 3; i++) _Buildings(random)];
  final away = 150 * math.pow(10, random.nextDouble());
  final towards = random.nextDouble() * 2 * math.pi;
  final towerX = away * math.sin(towards);
  final towerY = away * math.cos(towards);
  final turned = random.nextDouble() * 120;
  var x = 0.0;
  var y = 0.0;
  var way = random.nextInt(4);
  var block = 100 + 200 * random.nextDouble();
  TowerSearch? search;
  for (var walked = 0.0; walked < length; walked += 15) {
    x += 15 * const [0, 1, 0, -1][way];
    y += 15 * const [1, 0, -1, 0][way];
    block -= 15;
    if (block < 0) {
      way = (way + (random.nextBool() ? 1 : 3)) % 4;
      block = 100 + 250 * random.nextDouble();
    }
    final dx = x - towerX;
    final dy = y - towerY;
    final distance = math.sqrt(dx * dx + dy * dy + 625);
    var best = -999.0;
    var side = 0;
    for (var i = 0; i < 3; i++) {
      var off = (math.atan2(dx, dy) * 180 / math.pi - turned - 120 * i) % 360;
      if (off > 180) off -= 360;
      final dbm =
          power -
          slope * math.log(distance / 1000) / math.ln10 -
          math.min(12 * off * off / (65 * 65), 25) +
          sides[i].at(x, y);
      if (dbm > best) (best, side) = (dbm, i);
    }
    if (best < -122) continue;
    final cell = lte(
      (best + 2 * _gauss(random)).round().clamp(-140, -44),
      side: side,
      timing: timing
          ? (distance * (1 + 0.15 * random.nextDouble()) / 78.07).floor()
          : null,
    );
    (search ??= TowerSearch(cell)).add(
      cell,
      latitude: _latitude + (y + 4 * _gauss(random)) / _metersPerDegree,
      longitude: _longitude + (x + 4 * _gauss(random)) / _metersPerDegree,
      accuracyMeters: 8,
    );
  }
  final estimate = search?.estimate();
  return (
    estimate,
    estimate == null
        ? double.nan
        : estimate.distanceFrom(
            _latitude + towerY / _metersPerDegree,
            _longitude + towerX / _metersPerDegree,
          ),
  );
}

void main() {
  group('TowerSearch', () {
    test('keeps to the cells of one LTE site', () {
      expect(
        TowerSearch.siteOf(lte(-90, side: 0)),
        TowerSearch.siteOf(lte(-80, side: 2)),
      );
      expect(
        TowerSearch.siteOf(lte(-90)),
        isNot(TowerSearch.siteOf(lte(-90, site: 78))),
      );
      final search = TowerSearch(lte(-90));
      bool add(CellReading cell, {double? accuracy}) =>
          search.add(cell, latitude: 0, longitude: 0, accuracyMeters: accuracy);
      expect(add(lte(-90)), isTrue);
      expect(add(lte(-90, side: 1)), isTrue);
      expect(add(lte(-90, site: 78)), isFalse);
      expect(add(lte(-90), accuracy: 200), isFalse);
    });

    test('counts a stay as one place', () {
      final search = TowerSearch(lte(-90));
      for (var i = 0; i < 50; i++) {
        search.add(
          lte(i.isEven ? -90 : -94),
          latitude: i / 50 * 5 / _metersPerDegree,
          longitude: 0,
        );
      }
      expect(search.places.single.meanDbm, closeTo(-92, 0.01));
      expect(search.estimate(), isNull);
    });

    test('says nothing before the phone has moved enough', () {
      final search = TowerSearch(lte(-90));
      for (var i = 0; i < 12; i++) {
        search.add(lte(-90), latitude: i * 45 / _metersPerDegree, longitude: 0);
        expect(
          search.estimate(),
          i * 45 < TowerSearch.minSpreadMeters || i + 1 < TowerSearch.minPlaces
              ? isNull
              : isNotNull,
        );
      }
    });

    // The model's own errors are part of these walks: other slopes, other power,
    // three-sided antennas and buildings.
    for (final (length, timing, median) in const [
      (2000.0, false, 350.0),
      (5000.0, false, 300.0),
      (2000.0, true, 100.0),
    ]) {
      test('after $length m ${timing ? 'with' : 'without'} timing, the circle '
          'holds the tower as often as it says', () {
        final errors = <double>[];
        var held = 0;
        var close = 0;
        for (var seed = 0; seed < 80; seed++) {
          final (estimate, error) = walk(seed, length, timing: timing);
          if (estimate == null) continue;
          expect(estimate.usedTiming, timing);
          errors.add(error);
          if (error <= estimate.radiusMeters) held++;
          if (error <= estimate.halfRadiusMeters) close++;
        }
        errors.sort();
        expect(errors.length, greaterThan(75));
        expect(held / errors.length, greaterThanOrEqualTo(0.8));
        expect(close / errors.length, greaterThanOrEqualTo(0.5));
        expect(errors[errors.length ~/ 2], lessThan(median));
      });
    }

    test('ignores a timing advance that never changes', () {
      final search = TowerSearch(lte(-90));
      for (var i = 0; i < 20; i++) {
        search.add(
          lte(-90, timing: 0),
          latitude: i * 45 / _metersPerDegree,
          longitude: 0,
        );
      }
      expect(search.estimate()!.usedTiming, isFalse);
    });
  });

  test('a record narrows the search, and gives way to measurements', () {
    TowerEstimate? straight(TowerEstimate? record) {
      final search = TowerSearch(lte(-90));
      if (record != null) search.expectNear(record);
      // Along a straight road the strength peaks beside the tower, but on which
      // side of the road it stands stays open.
      for (var i = 0; i <= 20; i++) {
        final x = (i - 10) * 60.0;
        final distance = math.sqrt(x * x + 300 * 300);
        search.add(
          lte((-100 - 34 * math.log(distance / 1000) / math.ln10).round()),
          latitude: 0,
          longitude: x / _metersPerDegree,
        );
      }
      return search.estimate();
    }

    TowerEstimate record(double north) => TowerEstimate.recorded(
      latitude: north / _metersPerDegree,
      longitude: 0,
      radiusMeters: 400,
    );

    final alone = straight(null)!;
    final helped = straight(record(300))!;
    double off(TowerEstimate e) => e.distanceFrom(300 / _metersPerDegree, 0);
    expect(off(helped), lessThan(off(alone)));
    expect(off(helped), lessThan(150));
    expect(helped.radiusMeters, lessThan(alone.radiusMeters));
    expect(helped.isRecorded, isFalse);
    // A record that is kilometres off does not drag the result along.
    expect(off(straight(record(8000))!), lessThan(1000));
  });

  test('an estimate knows its way and distance from a place', () {
    final (estimate, _) = walk(3, 2000);
    final south = estimate!.latitude - 1000 / _metersPerDegree;
    expect(estimate.distanceFrom(south, estimate.longitude), closeTo(1000, 1));
    expect(estimate.bearingFrom(south, estimate.longitude), closeTo(0, 0.01));
    final east = estimate.longitude + 1000 / _metersPerDegree;
    expect(estimate.bearingFrom(estimate.latitude, east), closeTo(270, 0.01));
  });
}
