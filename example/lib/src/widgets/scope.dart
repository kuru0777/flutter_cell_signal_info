import 'dart:math' as math;

import 'package:flutter_cell_signal_info/flutter_cell_signal_info.dart';
import 'package:material_ui/material_ui.dart';

import '../icons.dart';
import '../theme.dart';

/// The likely tower, for the camera's picture.
class TowerMark {
  const TowerMark(this.bearing, this.label);

  /// Degrees from north.
  final double bearing;
  final String label;

  double turnFrom(double heading) {
    final turn = (bearing - heading) % 360;
    return turn > 180 ? turn - 360 : turn;
  }
}

/// The measured directions laid over the camera's picture.
///
/// The columns at the bottom are the half of the horizon in front of the phone,
/// so each stands in the direction it was measured in. The blue one is the
/// best, and a blue arrow leads to it while it is out of the picture.
class Scope extends StatelessWidget {
  const Scope({
    super.key,
    required this.camera,
    required this.survey,
    required this.heading,
    required this.progress,
    required this.best,
    required this.points,
    this.tower,
  });

  final Widget camera;
  final TurnSurvey survey;
  final double heading;
  final double progress;
  final SurveySector? best;
  final List<String> points;

  /// Where the tower probably is, in yellow, once a search found out.
  final TowerMark? tower;

  /// About half of what a phone's main camera sees across an upright picture.
  static const halfView = 26.0;

  @override
  Widget build(BuildContext context) {
    final turn = best?.turnFrom(heading);
    final tower = this.tower;
    final towerTurn = tower?.turnFrom(heading);
    return Stack(
      fit: StackFit.expand,
      children: [
        camera,
        IgnorePointer(
          child: ExcludeSemantics(
            child: CustomPaint(
              painter: _ScopePainter(
                survey: survey,
                heading: heading,
                progress: progress,
                best: best,
                points: points,
              ),
            ),
          ),
        ),
        if (tower != null)
          Align(
            alignment: Alignment(
              (towerTurn! / halfView).clamp(-1.0, 1.0),
              -0.92,
            ),
            child: ColoredBox(
              color: Inks.moderate,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (towerTurn < -halfView)
                      const Icon(AppIcons.left, size: 18, color: Inks.ink),
                    const Icon(AppIcons.cells, size: 18, color: Inks.ink),
                    const SizedBox(width: 6),
                    Text(
                      tower.label,
                      style: AppText.strong.copyWith(
                        fontSize: 14,
                        color: Inks.ink,
                      ),
                    ),
                    if (towerTurn > halfView)
                      const Icon(AppIcons.right, size: 18, color: Inks.ink),
                  ],
                ),
              ),
            ),
          ),
        if (turn != null && turn.abs() > halfView)
          Align(
            alignment: Alignment(turn > 0 ? 1 : -1, -0.35),
            child: ExcludeSemantics(
              child: ColoredBox(
                color: Inks.blue,
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Icon(
                    turn > 0 ? AppIcons.right : AppIcons.left,
                    size: 44,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ScopePainter extends CustomPainter {
  _ScopePainter({
    required this.survey,
    required this.heading,
    required this.progress,
    required this.best,
    required this.points,
  });

  final TurnSurvey survey;
  final double heading;
  final double progress;
  final SurveySector? best;
  final List<String> points;

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.width / 2;
    final top = size.height * 0.62;
    const letters = 30.0;
    final ground = size.height - letters;

    // The best direction, where it really is in the picture.
    final turn = best?.turnFrom(heading);
    if (turn != null && turn.abs() <= Scope.halfView) {
      final x = middle + turn / Scope.halfView * middle;
      canvas
        ..drawRect(
          Rect.fromLTRB(x - 5, 0, x + 5, top),
          Paint()..color = Inks.blue,
        )
        ..drawCircle(
          Offset(x, size.height * 0.32),
          34,
          Paint()
            ..color = Inks.blue
            ..style = PaintingStyle.stroke
            ..strokeWidth = 10,
        );
    }

    // The tape stands on ink, because nothing is known about the picture.
    canvas.drawRect(
      Rect.fromLTRB(0, top, size.width, size.height),
      Paint()..color = Inks.ink.withValues(alpha: 0.82),
    );
    final perDegree = size.width / 180;
    final width = 360 / survey.sectorCount * perDegree;
    final means = [for (final s in survey.sectors) ?s.meanDbm];
    final high = means.isEmpty ? 0.0 : means.reduce(math.max);
    final low = means.isEmpty ? 0.0 : means.reduce(math.min);
    final spread = math.max(high - low, 6.0);
    final room = ground - top - 14;
    canvas
      ..save()
      ..clipRect(Rect.fromLTRB(0, top, size.width, size.height));
    for (final sector in survey.sectors) {
      final x = middle + sector.turnFrom(heading) * perDegree;
      // The slice behind the phone shows at both edges.
      for (final at in [x, x - 360 * perDegree, x + 360 * perDegree]) {
        if (at + width / 2 < 0 || at - width / 2 > size.width) continue;
        final mean = sector.meanDbm;
        final done = math.min(1, sector.count / survey.samplesPerSector);
        final height = mean == null
            ? 5.0
            : room * (0.3 + 0.7 * (1 - (high - mean) / spread));
        canvas.drawRect(
          Rect.fromLTRB(
            at - width / 2 + 2,
            ground - height,
            at + width / 2 - 2,
            ground,
          ),
          Paint()
            ..color = sector == best
                ? Inks.blue
                : Inks.paper.withValues(
                    alpha: mean == null ? 0.35 : 0.3 + 0.62 * done,
                  ),
        );
      }
    }
    for (final (index, point) in points.indexed) {
      if (index.isOdd) continue;
      var away = (index * 45 - heading) % 360;
      if (away > 180) away -= 360;
      final text = TextPainter(
        text: TextSpan(
          text: point.characters.first.toUpperCase(),
          style: AppText.strong.copyWith(color: Inks.paper, height: 1),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text
        ..paint(
          canvas,
          Offset(
            middle + away * perDegree - text.width / 2,
            ground + (letters - text.height) / 2,
          ),
        )
        ..dispose();
    }
    canvas
      ..restore()
      // Straight ahead.
      ..drawPath(
        Path()
          ..moveTo(middle - 11, top)
          ..lineTo(middle + 11, top)
          ..lineTo(middle, top + 13)
          ..close(),
        Paint()..color = Inks.moderate,
      );
  }

  @override
  bool shouldRepaint(_ScopePainter old) =>
      old.heading != heading ||
      old.progress != progress ||
      old.best != best ||
      old.survey != survey;
}
