import 'dart:math' as math;

import 'package:flutter_cell_signal_info/flutter_cell_signal_info.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// The whole log as one shape over time, on the same fixed scale as the columns
/// of the first screen. A blue line marks a change of cell.
class Timeline extends StatelessWidget {
  const Timeline({super.key, required this.samples});

  final List<SignalSample> samples;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 150,
    width: double.infinity,
    child: CustomPaint(
      painter: _TimelinePainter(
        samples,
        DefaultTextStyle.of(context).style.color!,
      ),
    ),
  );
}

class _TimelinePainter extends CustomPainter {
  _TimelinePainter(this.samples, this.color);

  final List<SignalSample> samples;
  final Color color;

  static const _weakest = -125.0;
  static const _strongest = -60.0;

  @override
  void paint(Canvas canvas, Size size) {
    double y(num dbm) =>
        size.height *
        (1 - ((dbm - _weakest) / (_strongest - _weakest)).clamp(0.02, 1.0));
    for (final dbm in const [-120, -100, -80]) {
      canvas.drawLine(
        Offset(0, y(dbm)),
        Offset(size.width, y(dbm)),
        Paint()..color = color.withValues(alpha: 0.18),
      );
      final text = TextPainter(
        text: TextSpan(
          text: '\u2212${dbm.abs()}',
          style: AppText.body.copyWith(
            fontSize: 12,
            height: 1,
            color: color.withValues(alpha: 0.75),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text
        ..paint(canvas, Offset(0, y(dbm) - text.height - 2))
        ..dispose();
    }
    if (samples.isEmpty) return;

    const left = 38.0;
    final start = samples.first.at;
    // At least half a minute wide, so that the first readings don't jump about.
    final span = math.max(
      samples.last.at.difference(start).inMilliseconds,
      30000,
    );
    double x(DateTime at) =>
        left + (size.width - left) * at.difference(start).inMilliseconds / span;

    final line = Path();
    final changes = <double>[];
    for (final (index, sample) in samples.indexed) {
      final before = index == 0 ? null : samples[index - 1];
      final at = Offset(x(sample.at), y(sample.cell.dbm!));
      // No line across the time that the app was not looking.
      final gap =
          before == null ||
          sample.at.difference(before.at) > const Duration(seconds: 30);
      gap ? line.moveTo(at.dx, at.dy) : line.lineTo(at.dx, at.dy);
      if (before != null && before.cell.airId != sample.cell.airId) {
        changes.add(at.dx);
      }
    }
    for (final at in changes) {
      canvas.drawRect(
        Rect.fromLTWH(at - 1.5, 0, 3, size.height),
        Paint()..color = const Color(0xFF4C74FF),
      );
    }
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
    final last = samples.last;
    canvas.drawCircle(
      Offset(x(last.at), y(last.cell.dbm!)),
      5,
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_TimelinePainter old) =>
      old.samples.length != samples.length ||
      old.samples.lastOrNull != samples.lastOrNull ||
      old.color != color;
}
