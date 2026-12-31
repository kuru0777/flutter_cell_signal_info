import 'package:material_ui/material_ui.dart';

import '../radio_model.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/cell_facts.dart';
import '../widgets/field.dart';
import '../widgets/frequency_dial.dart';
import '../widgets/history_columns.dart';
import '../widgets/metric_scale.dart';
import '../widgets/reading_field.dart';

/// The serving cell. Its level colours most of the screen, so that a walk
/// through the house shows in the corner of the eye.
class SignalPage extends StatelessWidget {
  const SignalPage({super.key, required this.model, required this.onDemo});

  final RadioModel model;
  final VoidCallback onDemo;

  @override
  Widget build(BuildContext context) {
    final strings = Strings.of(context);
    final info = model.cellular!;
    final cell = info.servingCell!;
    return FieldScroll(
      color: Inks.of(cell.level),
      children: [
        ReadingField(
          name: info.operatorName ?? info.operatorCode ?? '',
          level: cell.level,
          dbm: cell.dbm,
          tag: '${cell.technology.generation}G',
          onLeaveDemo: model.source.isDemo ? onDemo : null,
          bottom: HistoryColumns(history: model.history),
        ),
        PageSection(
          title: strings.quality,
          children: [
            const SizedBox(height: 4),
            MetricScale(
              name: 'RSRP',
              hint: strings.powerHint,
              value: cell.rsrp,
              unit: 'dBm',
              min: -140,
              max: -44,
            ),
            MetricScale(
              name: 'RSRQ',
              hint: strings.qualityHint,
              value: cell.rsrq,
              unit: 'dB',
              min: -34,
              max: 3,
            ),
            MetricScale(
              name: 'SINR',
              hint: strings.noiseHint,
              value: cell.sinr,
              unit: 'dB',
              min: -20,
              max: 30,
            ),
          ],
        ),
        PageSection(
          title: strings.dial,
          children: [
            if (cell.frequencyMhz == null)
              Text(strings.dialUnknown)
            else
              FrequencyDial(
                serving: cell,
                others: info.cells.where((other) => other != cell),
              ),
          ],
        ),
        PageSection(
          title: strings.identity,
          children: [CellFacts(cell: cell, networkType: info.networkType)],
        ),
        const SizedBox(height: 32),
      ],
    );
  }
}
