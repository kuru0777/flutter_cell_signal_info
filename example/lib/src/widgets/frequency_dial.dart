import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_cell_signal_info/flutter_cell_signal_info.dart';

import '../theme.dart';

/// A tuner scale of the mobile bands. The needle stands at the frequency of the
/// serving cell and the short marks at those of the other cells.
class FrequencyDial extends StatelessWidget {
  const FrequencyDial({super.key, required this.serving, required this.others});

  final CellReading serving;
  final Iterable<CellReading> others;

  @override
  Widget build(BuildContext context) {
    final color = DefaultTextStyle.of(context).style.color!;
    final mhz = serving.frequencyMhz!;
    final figure = mhz == mhz.roundToDouble()
        ? mhz.round().toString()
        : mhz.toStringAsFixed(1);
    return Semantics(
      label: '$figure MHz ${serving.bandLabel ?? ''}',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(figure, style: AppText.heading),
              const SizedBox(width: 6),
              const Text('MHz', style: AppText.strong),
              const Spacer(),
              if (serving.bandLabel != null)
                Text(serving.bandLabel!, style: AppText.figure),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 92,
            width: double.infinity,
            child: CustomPaint(
              painter: _DialPainter(
                needle: mhz,
                marks: [for (final cell in others) ?cell.frequencyMhz],
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DialPainter extends CustomPainter {
  _DialPainter({
    required this.needle,
    required this.marks,
    required this.color,
  });

  final double needle;
  final List<double> marks;
  final Color color;

  // A log scale gives the crowded low bands the room they need.
  static const _low = 600.0;
  static const _high = 4000.0;
  static const _labels = [700, 900, 1200, 1800, 2600, 3500];

  double _x(double mhz, double width) =>
      width * (math.log(mhz / _low) / math.log(_high / _low)).clamp(0.0, 1.0);

  @override
  void paint(Canvas canvas, Size size) {
    const base = 62.0;
    final line = Paint()
      ..color = color
      ..strokeWidth = 1.5;
    for (var mhz = 600; mhz <= 4000; mhz += 100) {
      final x = _x(mhz.toDouble(), size.width).clamp(1.0, size.width - 1);
      final tall = _labels.contains(mhz);
      canvas.drawLine(
        Offset(x, base),
        Offset(x, base - (tall ? 22 : 11)),
        line,
      );
    }
    canvas.drawLine(Offset(0, base), Offset(size.width, base), line);
    for (final mhz in _labels) {
      final text = TextPainter(
        text: TextSpan(
          text: '$mhz',
          style: AppText.strong.copyWith(fontSize: 13, color: color),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final x = (_x(mhz.toDouble(), size.width) - text.width / 2).clamp(
        0.0,
        size.width - text.width,
      );
      text
        ..paint(canvas, Offset(x, base + 8))
        ..dispose();
    }
    final mark = Paint()..color = Inks.moderate;
    for (final mhz in marks) {
      final x = _x(mhz, size.width).clamp(3.0, size.width - 3);
      canvas.drawRect(Rect.fromLTRB(x - 3, base - 34, x + 3, base), mark);
    }
    final x = _x(needle, size.width).clamp(3.0, size.width - 3);
    canvas.drawRect(
      Rect.fromLTRB(x - 3, 0, x + 3, base + 4),
      Paint()..color = Inks.blue,
    );
  }

  @override
  bool shouldRepaint(_DialPainter old) =>
      old.needle != needle || old.marks != marks || old.color != color;
}
