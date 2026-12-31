import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../radio_model.dart';
import '../strings.dart';
import '../theme.dart';
import 'field.dart';

/// The last readings as columns that stand on the bottom of the colour field.
/// The newest is solid.
class HistoryColumns extends StatelessWidget {
  const HistoryColumns({super.key, required this.history});

  final List<int> history;

  @override
  Widget build(BuildContext context) {
    if (history.isEmpty) return const SizedBox(height: 120);
    final low = history.reduce(math.min);
    final high = history.reduce(math.max);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: pageMargin),
          child: Text(
            Strings.of(context).history(low, high).replaceAll('-', '\u2212'),
            style: AppText.strong.copyWith(fontSize: 15),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 104,
          width: double.infinity,
          child: CustomPaint(painter: _ColumnsPainter(List.of(history))),
        ),
      ],
    );
  }
}

class _ColumnsPainter extends CustomPainter {
  _ColumnsPainter(this.history);

  final List<int> history;

  @override
  void paint(Canvas canvas, Size size) {
    // A fixed scale, so that a height means the same thing all the time.
    const weakest = -125.0;
    const strongest = -60.0;
    const gap = 2.0;
    final step = size.width / RadioModel.historyLength;
    for (final (index, dbm) in history.indexed) {
      final fromRight = history.length - index;
      final share = ((dbm - weakest) / (strongest - weakest)).clamp(0.04, 1.0);
      final left = size.width - fromRight * step;
      final newest = index == history.length - 1;
      canvas.drawRect(
        Rect.fromLTRB(
          left + gap / 2,
          size.height * (1 - share),
          left + step - gap / 2,
          size.height,
        ),
        Paint()..color = Inks.ink.withValues(alpha: newest ? 1 : 0.42),
      );
    }
  }

  @override
  bool shouldRepaint(_ColumnsPainter old) => old.history != history;
}
