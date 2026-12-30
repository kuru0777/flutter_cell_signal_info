import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_cell_signal_info/flutter_cell_signal_info.dart';

import '../icons.dart';
import '../radio_model.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/field.dart';

/// One turn on the spot that compares the measured signal by direction.
class TurnPage extends StatefulWidget {
  const TurnPage({super.key, required this.model, required this.onDemo});

  final RadioModel model;
  final VoidCallback onDemo;

  @override
  State<TurnPage> createState() => _TurnPageState();
}

class _TurnPageState extends State<TurnPage> {
  StreamSubscription<HeadingReading>? _headings;
  HeadingReading? _heading;
  bool _noCompass = false;
  bool _running = false;
  TurnSurvey _survey = TurnSurvey();
  CellularInfo? _lastRead;

  @override
  void initState() {
    super.initState();
    widget.model.addListener(_onReading);
    _headings = widget.model.source.headings().listen(
      (heading) => setState(() => _heading = heading),
      onError: (Object _) => setState(() => _noCompass = true),
    );
  }

  @override
  void dispose() {
    widget.model.removeListener(_onReading);
    unawaited(_headings?.cancel());
    super.dispose();
  }

  void _onReading() {
    final info = widget.model.cellular;
    // The model also speaks up for Wi-Fi; only a new cellular read counts.
    if (identical(info, _lastRead)) return;
    _lastRead = info;
    final cell = info?.servingCell;
    final heading = _heading;
    final dbm = cell?.dbm;
    if (!_running || cell == null || heading == null || dbm == null) return;
    _survey.add(
      headingDegrees: heading.degrees,
      dbm: dbm,
      measuredAt: cell.measuredAt,
      cell: (cell.technology, cell.channel, cell.physicalCellId),
    );
    setState(() {
      if (_survey.result != null) _running = false;
    });
  }

  void _start() => setState(() {
    _survey = TurnSurvey();
    _running = true;
  });

  @override
  Widget build(BuildContext context) {
    final strings = Strings.of(context);
    if (_noCompass) {
      return MessageField(
        color: Inks.none,
        icon: AppIcons.turn,
        title: strings.noCompass,
        body: strings.noCompassBody,
      );
    }
    final result = _survey.result;
    final facing = _heading == null
        ? null
        : _survey.sectorAt(_heading!.degrees);
    final (title, body) = switch (result) {
      _ when _running => (
        facing != null && facing.count < _survey.samplesPerSector
            ? strings.turnHold
            : strings.turnNext,
        null,
      ),
      null => (strings.turnTitle, strings.turnBody),
      final r when _survey.cellChanged => (
        strings.turnUnclear,
        strings.turnMovedBody,
      ),
      final r when !r.isClear => (strings.turnUnclear, strings.turnUnclearBody),
      final r => (
        strings.turnFace(strings.point(r.best.centerDegrees)),
        strings.turnLead(r.advantageDb.toStringAsFixed(0)),
      ),
    };
    return ColorField(
      color: result != null && result.isClear ? Inks.good : Inks.moderate,
      child: LayoutBuilder(
        builder: (context, box) => ListView(
          padding: const EdgeInsets.fromLTRB(pageMargin, 24, pageMargin, 24),
          children: [
            Semantics(
              liveRegion: true,
              child: Text(title, style: AppText.heading),
            ),
            if (body != null) ...[
              const SizedBox(height: 10),
              Text(body, style: AppText.body),
            ],
            if (widget.model.source.isDemo) DemoTag(onLeave: widget.onDemo),
            const SizedBox(height: 16),
            Center(
              child: SizedBox.square(
                dimension: math.min(box.maxWidth - 2 * pageMargin, 420),
                child: Semantics(
                  label: '${(_survey.progress * 100).round()}%',
                  child: CustomPaint(
                    painter: RosePainter(
                      survey: _survey,
                      heading: _heading?.degrees ?? 0,
                      progress: _survey.progress,
                      facing: _running ? facing?.index : null,
                      best: result != null && result.isClear
                          ? result.best.index
                          : null,
                      points: [for (final p in strings.points) p],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _running
                  ? () => setState(() => _running = false)
                  : _start,
              icon: Icon(
                _running
                    ? AppIcons.stop
                    : result == null
                    ? AppIcons.start
                    : AppIcons.restart,
                color: Inks.paper,
              ),
              label: Text(
                _running
                    ? strings.turnStop
                    : result == null
                    ? strings.turnStart
                    : strings.turnAgain,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              strings.turnCaveat,
              style: AppText.body.copyWith(fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}

/// The survey from above. The way the phone faces is always up, and the rose
/// turns under it like a compass card.
///
/// A slice grows with the strength measured in it, on the range that this turn
/// covered, and is hatched until it holds enough measurements.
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
      final done = sector.count >= survey.samplesPerSector;
      canvas.drawPath(
        _slice(
          center,
          inner,
          inner + (outer - inner) * share,
          from,
          width * math.min(1, sector.count / survey.samplesPerSector),
        ),
        Paint()
          ..color = sector.index == best
              ? Inks.blue
              : Inks.ink.withValues(alpha: done ? 1 : 0.6),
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
