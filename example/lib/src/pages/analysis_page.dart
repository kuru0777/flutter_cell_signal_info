import 'package:flutter_cell_signal_info/flutter_cell_signal_info.dart';
import 'package:material_ui/material_ui.dart';

import '../icons.dart';
import '../radio_model.dart';
import '../strings.dart';
import '../theme.dart';
import '../update_model.dart';
import '../widgets/cell_facts.dart';
import '../widgets/field.dart';
import '../widgets/timeline.dart';
import '../widgets/update_notice.dart';

/// What the measurements say is wrong, what to do about it, and the log behind
/// it.
class AnalysisPage extends StatelessWidget {
  const AnalysisPage({
    super.key,
    required this.model,
    required this.onDemo,
    required this.onExport,
    required this.updates,
  });

  final RadioModel model;
  final VoidCallback onDemo;

  /// Gets the log as CSV.
  final ValueChanged<String> onExport;
  final UpdateModel updates;

  @override
  Widget build(BuildContext context) {
    final strings = Strings.of(context);
    final info = model.cellular!;
    final log = model.log;
    final findings = SignalFinding.of(info, log);
    final (title, body) = findings.isEmpty
        ? (strings.clear, strings.clearBody)
        : strings.findings[findings.first]!;
    final summary = log.summary();
    final cells = log.cells;
    return FieldScroll(
      color: Inks.of(info.servingCell!.level),
      children: [
        ColorField(
          color: Inks.of(info.servingCell!.level),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(pageMargin, 20, pageMargin, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (model.source.isDemo) DemoTag(onLeave: onDemo),
                const SizedBox(height: 8),
                Semantics(
                  header: true,
                  child: Text(title, style: AppText.heading),
                ),
                const SizedBox(height: 12),
                Text(body, style: AppText.body),
              ],
            ),
          ),
        ),
        if (findings.length > 1)
          PageSection(
            title: strings.alsoFound,
            children: [
              for (final finding in findings.skip(1))
                Padding(
                  padding: const EdgeInsets.only(bottom: 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        strings.findings[finding]!.$1,
                        style: AppText.strong,
                      ),
                      const SizedBox(height: 2),
                      Text(strings.findings[finding]!.$2, style: AppText.body),
                    ],
                  ),
                ),
            ],
          ),
        if (summary != null) ...[
          PageSection(
            title: strings.log,
            children: [
              Semantics(
                label: strings.logRange(
                  '${summary.lowest}',
                  '${summary.highest}',
                ),
                child: Timeline(samples: log.samples),
              ),
              const SizedBox(height: 8),
              if (summary.cellChanges > 0)
                Text(
                  strings.logChanges,
                  style: AppText.body.copyWith(fontSize: 14),
                ),
              FactRow(strings.average, '${signed(summary.mean.round())} dBm'),
              FactRow(strings.lowest, '${signed(summary.lowest)} dBm'),
              FactRow(strings.highest, '${signed(summary.highest)} dBm'),
              FactRow(
                strings.movement,
                '\u00b1${summary.deviation.toStringAsFixed(1)} dB',
              ),
              FactRow(strings.changes, '${summary.cellChanges}'),
              FactRow(strings.readings, '${summary.count}'),
              FactRow(strings.duration, _clock(summary.span)),
            ],
          ),
          PageSection(
            title: strings.usedCells,
            children: [for (final share in cells) _ShareRow(share: share)],
          ),
          PageSection(
            title: strings.exportTitle,
            children: [
              Text(strings.exportBody, style: AppText.body),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: Inks.blue),
                    onPressed: () => onExport(log.toCsv()),
                    icon: const Icon(AppIcons.export, color: Inks.paper),
                    label: Text(strings.export),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: Theme.of(context).colorScheme.onSurface,
                    ),
                    onPressed: model.clearLog,
                    child: Text(strings.clearLog),
                  ),
                ],
              ),
            ],
          ),
        ],
        PageSection(
          title: strings.updateTitle,
          children: [UpdatePanel(model: updates)],
        ),
        const SizedBox(height: 32),
      ],
    );
  }

  static String _clock(Duration span) {
    String two(int value) => value.toString().padLeft(2, '0');
    final rest = '${two(span.inMinutes % 60)}:${two(span.inSeconds % 60)}';
    return span.inHours > 0 ? '${span.inHours}:$rest' : rest;
  }
}

/// A cell and the part of the time that it carried the phone.
class _ShareRow extends StatelessWidget {
  const _ShareRow({required this.share});

  final CellShare share;

  @override
  Widget build(BuildContext context) {
    final color = DefaultTextStyle.of(context).style.color!;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(cellName(share.cell), style: AppText.strong),
                ),
                const SizedBox(width: 12),
                Text(
                  '${signed(share.mean.round())} dBm',
                  style: AppText.strong,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Container(
                    height: 14,
                    alignment: AlignmentDirectional.centerStart,
                    color: color.withValues(alpha: 0.14),
                    child: FractionallySizedBox(
                      widthFactor: share.share,
                      child: ColoredBox(
                        color: Inks.of(share.cell.level),
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  Strings.of(context).percent((share.share * 100).round()),
                  style: AppText.body,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
