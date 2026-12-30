import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../icons.dart';
import '../radio_model.dart';
import '../strings.dart';
import '../theme.dart';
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
    final range = cell.distance;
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
          children: [
            FactRow(
              strings.technology,
              info.networkType == null ||
                      info.networkType == cell.technology.label
                  ? cell.technology.label
                  : '${cell.technology.label}, ${info.networkType}',
            ),
            FactRow(strings.band, cell.bandLabel),
            FactRow(
              strings.width,
              cell.bandwidthKhz == null
                  ? null
                  : '${_mhz(cell.bandwidthKhz!)} MHz',
            ),
            FactRow(strings.channel, cell.channel?.toString()),
            FactRow(strings.physicalId, cell.physicalCellId?.toString()),
            FactRow(strings.area, cell.areaCode?.toString()),
            FactRow(strings.cellId, cell.cellId?.toString()),
            FactRow(
              strings.path,
              range == null
                  ? null
                  : '${range.minMeters.round()}\u2013'
                        '${range.maxMeters.round()} m',
            ),
            if (cell.globalId != null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: DefaultTextStyle.of(context).style.color,
                    padding: const EdgeInsetsDirectional.only(end: 16),
                  ),
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    await Clipboard.setData(
                      ClipboardData(text: cell.globalId!),
                    );
                    messenger.showSnackBar(
                      SnackBar(content: Text(strings.copied)),
                    );
                  },
                  icon: const Icon(AppIcons.copy),
                  label: Text(strings.copyId),
                ),
              ),
          ],
        ),
        const SizedBox(height: 32),
      ],
    );
  }

  static String _mhz(int khz) =>
      khz % 1000 == 0 ? '${khz ~/ 1000}' : (khz / 1000).toStringAsFixed(1);
}
