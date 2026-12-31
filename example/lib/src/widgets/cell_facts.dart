import 'package:flutter/services.dart';
import 'package:flutter_cell_signal_info/flutter_cell_signal_info.dart';
import 'package:material_ui/material_ui.dart';

import '../icons.dart';
import '../strings.dart';
import '../theme.dart';
import 'field.dart';

/// Everything that identifies a cell, and how far its radio path is.
class CellFacts extends StatelessWidget {
  const CellFacts({super.key, required this.cell, this.networkType});

  final CellReading cell;

  /// The data network, shown where it says more than the cell's technology.
  final String? networkType;

  @override
  Widget build(BuildContext context) {
    final strings = Strings.of(context);
    final range = cell.distance;
    final mhz = cell.frequencyMhz;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FactRow(
          strings.technology,
          networkType == null || networkType == cell.technology.label
              ? cell.technology.label
              : '${cell.technology.label}, $networkType',
        ),
        FactRow(strings.band, cell.bandLabel),
        FactRow(strings.frequency, mhz == null ? null : '${_short(mhz)} MHz'),
        FactRow(
          strings.width,
          cell.bandwidthKhz == null
              ? null
              : '${_short(cell.bandwidthKhz! / 1000)} MHz',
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
          TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: DefaultTextStyle.of(context).style.color,
              padding: const EdgeInsetsDirectional.only(end: 16),
            ),
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              await Clipboard.setData(ClipboardData(text: cell.globalId!));
              messenger.showSnackBar(SnackBar(content: Text(strings.copied)));
            },
            icon: const Icon(AppIcons.copy),
            label: Text(strings.copyId),
          ),
      ],
    );
  }

  static String _short(double value) => value == value.roundToDouble()
      ? '${value.round()}'
      : value.toStringAsFixed(1);
}

/// `LTE B3`, and the physical ID, which tells two cells on one band apart.
String cellName(CellReading cell) => [
  cell.technology.label,
  ?cell.bandLabel,
  if (cell.physicalCellId != null) 'PCI ${cell.physicalCellId}',
].join(' ');

/// The sheet that all choices and details open in.
Future<T?> openSheet<T>(BuildContext context, WidgetBuilder builder) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(),
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        maxChildSize: 0.95,
        builder: (context, scroll) => DefaultTextStyle.merge(
          style: AppText.body.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
          ),
          child: ListView(
            controller: scroll,
            padding: const EdgeInsets.only(bottom: 32),
            children: [Builder(builder: builder)],
          ),
        ),
      ),
    );
