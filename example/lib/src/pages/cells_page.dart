import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_cell_signal_info/flutter_cell_signal_info.dart';

import '../radio_model.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/field.dart';

/// Every cell in range as a band of colour: the taller, the stronger.
class CellsPage extends StatelessWidget {
  const CellsPage({super.key, required this.model, required this.onDemo});

  final RadioModel model;
  final VoidCallback onDemo;

  @override
  Widget build(BuildContext context) {
    final strings = Strings.of(context);
    final cells = model.cellular!.cells;
    // The only page that opens on the plain ground instead of a bright field.
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
          .copyWith(statusBarColor: Colors.transparent),
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(top: 24, bottom: 32),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: pageMargin),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      strings.cellCount(cells.length),
                      style: AppText.heading.copyWith(fontSize: 48),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(strings.cellsBody),
                  if (model.source.isDemo) DemoTag(onLeave: onDemo),
                ],
              ),
            ),
            const SizedBox(height: 20),
            for (final cell in cells) CellBand(cell: cell),
          ],
        ),
      ),
    );
  }
}

class CellBand extends StatelessWidget {
  const CellBand({super.key, required this.cell});

  final CellReading cell;

  @override
  Widget build(BuildContext context) {
    final strings = Strings.of(context);
    final still = MediaQuery.disableAnimationsOf(context);
    final share = (((cell.dbm ?? -140) + 125) / 55).clamp(0.0, 1.0);
    final role = switch (cell.connection) {
      CellConnection.primary => strings.inUse,
      CellConnection.secondary => strings.alsoInUse,
      CellConnection.neighbor => null,
    };
    final mhz = cell.frequencyMhz;
    final small = AppText.body.copyWith(fontSize: 14, height: 1.35);
    return MergeSemantics(
      child: AnimatedContainer(
        duration: still ? Duration.zero : const Duration(milliseconds: 500),
        curve: Curves.easeOut,
        margin: const EdgeInsets.only(bottom: 3),
        color: Inks.of(cell.level),
        constraints: BoxConstraints(minHeight: 64 + 84 * share),
        padding: const EdgeInsets.symmetric(
          horizontal: pageMargin,
          vertical: 10,
        ),
        child: DefaultTextStyle.merge(
          style: const TextStyle(color: Inks.ink),
          child: Row(
            children: [
              Expanded(
                flex: 5,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    cell.dbm == null ? '\u2013' : signed(cell.dbm!),
                    semanticsLabel: '${cell.dbm} dBm',
                    style: AppText.section.copyWith(
                      fontSize: cell.isServing ? 48 : 30,
                      letterSpacing: -1,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 4,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      [cell.technology.label, ?cell.bandLabel].join(' '),
                      style: AppText.strong,
                    ),
                    if (role != null) Text(role, style: small),
                    if (mhz != null || cell.physicalCellId != null)
                      Text(
                        [
                          if (mhz != null) '${mhz.round()} MHz',
                          if (cell.physicalCellId != null)
                            'PCI ${cell.physicalCellId}',
                        ].join('  '),
                        style: small,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
