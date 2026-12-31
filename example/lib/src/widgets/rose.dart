import 'dart:math' as math;

import 'package:flutter_cell_signal_info/flutter_cell_signal_info.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// The survey from above. The way the phone faces is always up, and the rose
/// turns under it like a compass card.
///
/// A slice grows with the strength measured in it, on the range that this turn
/// covered, and is pale until it holds enough measurements.
class RosePainter extends CustomPainter {
  RosePainter({
    required this.survey,
    required this.heading,
    required this.progress,
    required this.facing,
    required this.best,
    required this.points,
  });

  final TurnSurvey survey;
  final double heading;
  final double progress;
  final int? facing;
  final int? best;
  final List<String> points;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final outer = size.width / 2 - 26;
    final inner = outer * 0.2;
    final sweep = 2 * math.pi / survey.sectorCount;
    double angle(double degrees) => (degrees - heading - 90) * math.pi / 180;

    final means = [for (final s in survey.sectors) ?s.meanDbm];
    final low = means.isEmpty ? 0.0 : means.reduce(math.min);
    final high = means.isEmpty ? 0.0 : means.reduce(math.max);
    // Below 6 dB of spread the slices stay close in size, as they should.
    final spread = math.max(high - low, 6.0);

    const gap = 0.022;
    for (final sector in survey.sectors) {
      final from = angle(sector.centerDegrees) - sweep / 2 + gap;
      final width = sweep - 2 * gap;
      canvas.drawPath(
        _slice(center, inner, outer, from, width),
        Paint()
          ..color = Inks.ink.withValues(
            alpha: sector.index == facing ? 0.26 : 0.1,
          ),
      );
      final mean = sector.meanDbm;
      if (mean == null) continue;
      final share = 0.4 + 0.6 * (1 - (high - mean) / spread);
      final done = math.min(1, sector.count / survey.samplesPerSector);
      canvas.drawPath(
        _slice(center, inner, inner + (outer - inner) * share, from, width),
        Paint()
          ..color = sector.index == best
              ? Inks.blue
              : Inks.ink.withValues(alpha: done == 1 ? 1 : 0.2 + 0.4 * done),
      );
    }

    for (final (index, point) in points.indexed) {
      if (index.isOdd) continue;
      final at = angle(index * 45);
      final text = TextPainter(
        text: TextSpan(
          text: point.characters.first.toUpperCase(),
          style: AppText.strong.copyWith(color: Inks.ink),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text
        ..paint(
          canvas,
          center +
              Offset(math.cos(at), math.sin(at)) * (outer + 13) -
              Offset(text.width / 2, text.height / 2),
        )
        ..dispose();
    }

    // The phone, seen from above, pointing up.
    canvas.drawPath(
      Path()
        ..moveTo(center.dx, center.dy - inner * 0.62)
        ..lineTo(center.dx + inner * 0.46, center.dy + inner * 0.5)
        ..lineTo(center.dx, center.dy + inner * 0.24)
        ..lineTo(center.dx - inner * 0.46, center.dy + inner * 0.5)
        ..close(),
      Paint()..color = Inks.ink,
    );
  }

  static Path _slice(
    Offset center,
    double inner,
    double outer,
    double from,
    double sweep,
  ) => Path()
    ..arcTo(Rect.fromCircle(center: center, radius: outer), from, sweep, true)
    ..arcTo(
      Rect.fromCircle(center: center, radius: inner),
      from + sweep,
      -sweep,
      false,
    )
    ..close();

  @override
  bool shouldRepaint(RosePainter old) =>
      old.heading != heading ||
      old.progress != progress ||
      old.facing != facing ||
      old.best != best ||
      old.survey != survey;
}
