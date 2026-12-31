import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter_cell_signal_info/flutter_cell_signal_info.dart';
import 'package:material_ui/material_ui.dart';

import '../icons.dart';
import '../radio_source.dart';
import '../theme.dart';

/// The way so far from above, north up, over the ground where the tower likely
/// stands. It has no streets, because loading them would tell a map server where you are.
class TowerMap extends StatelessWidget {
  const TowerMap({
    super.key,
    required this.places,
    required this.count,
    required this.estimate,
    required this.others,
    this.nearby = const [],
    this.north = 'N',
    required this.position,
    required this.heading,
  });

  final List<SearchPlace> places;

  /// Changes when a place got another reading.
  final int count;
  final TowerEstimate? estimate;
  final Iterable<TowerEstimate> others;

  /// Recorded towers around the phone, drawn as outlines of what may be.
  final List<TowerEstimate> nearby;

  /// The letter for north, which is up.
  final String north;
  final PhonePosition? position;
  final double? heading;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.infinite, painter: _TowerPainter(this));
}

class _TowerPainter extends CustomPainter {
  _TowerPainter(this.map);

  final TowerMap map;

  static const _perDegree = 111320.0;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..clipRect(Offset.zero & size)
      ..drawRect(Offset.zero & size, Paint()..color = Inks.ink);
    final position = map.position;
    final places = map.places;
    final home = places.isNotEmpty
        ? (places.first.latitude, places.first.longitude)
        : position != null
        ? (position.latitude, position.longitude)
        : map.estimate != null
        ? (map.estimate!.latitude, map.estimate!.longitude)
        : null;
    if (home == null) return;
    final perLongitude = _perDegree * math.cos(home.$1 * math.pi / 180);
    Offset meters(double latitude, double longitude) => Offset(
      (longitude - home.$2) * perLongitude,
      (home.$1 - latitude) * _perDegree,
    );

    final estimate = map.estimate;
    final tower = estimate == null
        ? null
        : meters(estimate.latitude, estimate.longitude);
    final phone = position == null
        ? null
        : meters(position.latitude, position.longitude);
    final route = [for (final p in places) meters(p.latitude, p.longitude)];
    var view = Rect.fromCircle(
      center: phone ?? route.firstOrNull ?? tower!,
      radius: 100,
    );
    for (final point in route) {
      view = view.expandToInclude(Rect.fromCircle(center: point, radius: 40));
    }
    if (tower != null) {
      view = view.expandToInclude(
        Rect.fromCircle(
          center: tower,
          radius: estimate!.isRecorded ? estimate.radiusMeters : 60,
        ),
      );
      for (final spot in estimate.spots) {
        if (spot.likelihood < 0.4) continue;
        view = view.expandToInclude(
          Rect.fromCircle(
            center: meters(spot.latitude, spot.longitude),
            radius: spot.sizeMeters / 2,
          ),
        );
      }
    }
    if (tower == null) {
      // The nearest ones show how far apart the towers are around here.
      for (final near in map.nearby.take(3)) {
        view = view.expandToInclude(
          Rect.fromCircle(
            center: meters(near.latitude, near.longitude),
            radius: 60,
          ),
        );
      }
    }
    const margin = 28.0;
    final scale = math.min(
      (size.width - 2 * margin) / view.width,
      (size.height - 2 * margin) / view.height,
    );
    Offset at(Offset point) =>
        size.center(Offset.zero) + (point - view.center) * scale;

    // A record knows only its area.
    if (tower != null && estimate!.isRecorded) {
      canvas
        ..drawCircle(
          at(tower),
          estimate.radiusMeters * scale,
          Paint()..color = Inks.blue.withValues(alpha: 0.35),
        )
        ..drawCircle(
          at(tower),
          estimate.halfRadiusMeters * scale,
          Paint()..color = Inks.blue.withValues(alpha: 0.6),
        );
    }

    // Where it could be, brighter where it is likelier.
    if (estimate != null) {
      canvas.saveLayer(
        null,
        Paint()..imageFilter = ImageFilter.blur(sigmaX: 7, sigmaY: 7),
      );
      final spots = [...estimate.spots]
        ..sort((a, b) => a.likelihood.compareTo(b.likelihood));
      for (final spot in spots) {
        canvas.drawCircle(
          at(meters(spot.latitude, spot.longitude)),
          math.max(spot.sizeMeters * 0.75 * scale, 5),
          Paint()..color = Color.lerp(Inks.ink, Inks.blue, spot.likelihood)!,
        );
      }
      canvas.restore();
    }

    for (final near in map.nearby) {
      final center = at(meters(near.latitude, near.longitude));
      canvas.drawCircle(
        center,
        15,
        Paint()
          ..color = Inks.none
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
      _icon(canvas, center, 18, Inks.none);
    }

    // Colours compare the places with each other, weakest to strongest.
    final strengths = [for (final p in places) p.meanDbm];
    final low = strengths.isEmpty ? 0.0 : strengths.reduce(math.min);
    final high = strengths.isEmpty ? 0.0 : strengths.reduce(math.max);
    const inks = [Inks.poor, Inks.moderate, Inks.good, Inks.great];
    for (final (index, place) in places.indexed) {
      final share = (place.meanDbm - low) / math.max(high - low, 6);
      canvas.drawCircle(
        at(route[index]),
        6,
        Paint()..color = inks[(share * 3.99).floor().clamp(0, 3)],
      );
    }

    for (final other in map.others) {
      _icon(canvas, at(meters(other.latitude, other.longitude)), 22, Inks.none);
    }
    if (tower != null) _icon(canvas, at(tower), 40, Colors.white);

    if (phone != null) {
      final center = at(phone);
      canvas
        ..save()
        ..translate(center.dx, center.dy)
        ..rotate((map.heading ?? 0) * math.pi / 180)
        ..drawPath(
          Path()
            ..moveTo(0, -15)
            ..lineTo(11, 12)
            ..lineTo(0, 6)
            ..lineTo(-11, 12)
            ..close(),
          Paint()
            ..color = Inks.ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5
            ..strokeJoin = StrokeJoin.round,
        )
        ..drawPath(
          Path()
            ..moveTo(0, -15)
            ..lineTo(11, 12)
            ..lineTo(0, 6)
            ..lineTo(-11, 12)
            ..close(),
          Paint()..color = Colors.white,
        )
        ..restore();
    }
    _scale(canvas, size, scale);
    final letter = TextPainter(
      text: TextSpan(
        text: map.north,
        style: AppText.strong.copyWith(
          fontSize: 13,
          height: 1,
          color: Inks.paper,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final tip = Offset(size.width - 22 - letter.width, 14 + letter.height / 2);
    canvas.drawPath(
      Path()
        ..moveTo(tip.dx - 5, tip.dy - 6)
        ..lineTo(tip.dx, tip.dy + 5)
        ..lineTo(tip.dx - 10, tip.dy + 5)
        ..close(),
      Paint()..color = Inks.paper,
    );
    letter
      ..paint(canvas, Offset(size.width - 14 - letter.width, 14))
      ..dispose();
  }

  void _icon(Canvas canvas, Offset center, double size, Color color) {
    final icon = AppIcons.cells;
    final text = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontFamily: icon.fontFamily,
          fontSize: size,
          height: 1,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    text
      ..paint(canvas, center - Offset(text.width / 2, text.height / 2))
      ..dispose();
  }

  /// A bar of a round length, about a quarter of the width.
  void _scale(Canvas canvas, Size size, double scale) {
    final wanted = size.width / 4 / scale;
    final power = math.pow(10, (math.log(wanted) / math.ln10).floor());
    final length =
        power *
        (wanted / power >= 5
            ? 5
            : wanted / power >= 2
            ? 2
            : 1);
    final width = length * scale;
    final y = size.height - 14;
    canvas.drawRect(
      Rect.fromLTWH(14, y - 3, width.toDouble(), 3),
      Paint()..color = Inks.paper,
    );
    final text = TextPainter(
      text: TextSpan(
        text: distanceLabel(length.toDouble()),
        style: AppText.strong.copyWith(
          fontSize: 13,
          height: 1,
          color: Inks.paper,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    text
      ..paint(canvas, Offset(14, y - 8 - text.height))
      ..dispose();
  }

  @override
  bool shouldRepaint(_TowerPainter old) =>
      old.map.count != map.count ||
      old.map.places.length != map.places.length ||
      old.map.estimate != map.estimate ||
      old.map.nearby != map.nearby ||
      old.map.position != map.position ||
      old.map.heading != map.heading;
}

/// `640 m` or `1.4 km`, never finer than an estimate deserves.
String distanceLabel(double meters) => meters >= 1000
    ? '${(meters / 1000).toStringAsFixed(meters % 1000 == 0 ? 0 : 1)} km'
    : meters >= 100
    ? '${(meters / 10).round() * 10} m'
    : '${meters.round()} m';
