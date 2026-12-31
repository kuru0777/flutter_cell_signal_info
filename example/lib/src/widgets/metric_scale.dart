import 'package:material_ui/material_ui.dart';

import '../strings.dart';
import '../theme.dart';
import 'field.dart';

/// A measurement on the full range that the standard allows for it.
class MetricScale extends StatelessWidget {
  const MetricScale({
    super.key,
    required this.name,
    required this.hint,
    required this.value,
    required this.unit,
    required this.min,
    required this.max,
  });

  final String name;
  final String hint;
  final num? value;
  final String unit;
  final int min;
  final int max;

  @override
  Widget build(BuildContext context) {
    final color = DefaultTextStyle.of(context).style.color!;
    final value = this.value;
    final figure = value == null
        ? null
        : signed(value == value.roundToDouble() ? value.round() : value);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(name, style: AppText.strong),
                const SizedBox(width: 8),
                Expanded(child: Text(hint, style: AppText.body)),
                if (figure == null)
                  Text(
                    Strings.of(context).notReported,
                    style: AppText.body.copyWith(
                      color: color.withValues(alpha: 0.62),
                    ),
                  )
                else ...[
                  Text(figure, style: AppText.figure),
                  const SizedBox(width: 4),
                  Text(unit, style: AppText.body),
                ],
              ],
            ),
            const SizedBox(height: 8),
            ExcludeSemantics(
              child: SizedBox(
                height: 14,
                width: double.infinity,
                child: CustomPaint(
                  painter: _ScalePainter(
                    share: value == null
                        ? null
                        : ((value - min) / (max - min)).clamp(0.0, 1.0),
                    track: color.withValues(alpha: 0.16),
                    mark: color,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScalePainter extends CustomPainter {
  _ScalePainter({required this.share, required this.track, required this.mark});

  final double? share;
  final Color track;
  final Color mark;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Rect.fromLTWH(0, size.height / 2 - 2, size.width, 4),
      Paint()..color = track,
    );
    final share = this.share;
    if (share == null) return;
    canvas.drawRect(
      Rect.fromLTWH(0, size.height / 2 - 2, size.width * share, 4),
      Paint()..color = mark,
    );
    canvas.drawRect(
      Rect.fromLTWH((size.width - 5) * share, 0, 5, size.height),
      Paint()..color = mark,
    );
  }

  @override
  bool shouldRepaint(_ScalePainter old) =>
      old.share != share || old.track != track || old.mark != mark;
}
