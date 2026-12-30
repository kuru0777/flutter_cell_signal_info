import 'package:material_ui/material_ui.dart';
import 'package:flutter_cell_signal_info/flutter_cell_signal_info.dart';

import '../strings.dart';
import '../theme.dart';
import 'field.dart';

/// The big reading: who, how strong in one word and in dBm, on the level's ink.
class ReadingField extends StatelessWidget {
  const ReadingField({
    super.key,
    required this.name,
    required this.level,
    required this.dbm,
    this.tag,
    this.onLeaveDemo,
    this.bottom,
  });

  final String name;
  final SignalLevel level;
  final int? dbm;

  /// Shown reversed in the corner, such as the mobile generation.
  final String? tag;

  /// Set when the reading is made up.
  final VoidCallback? onLeaveDemo;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final color = Inks.of(level);
    return ColorField(
      color: color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(pageMargin, 16, pageMargin, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.section,
                      ),
                      if (onLeaveDemo != null) DemoTag(onLeave: onLeaveDemo!),
                    ],
                  ),
                ),
                if (tag != null)
                  ColoredBox(
                    color: Inks.ink,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      child: Text(
                        tag!,
                        style: AppText.figure.copyWith(color: color),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Semantics(
            container: true,
            label: dbm == null ? null : '$dbm dBm',
            excludeSemantics: dbm != null,
            child: Padding(
              // The first glyph's own side bearing would push it off the margin.
              padding: const EdgeInsets.only(
                left: pageMargin - 6,
                right: pageMargin,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      dbm == null ? '\u2013' : signed(dbm!),
                      textScaler: TextScaler.noScaling,
                      style: AppText.reading,
                    ),
                    const SizedBox(width: 14),
                    const Text('dBm', style: AppText.section),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(pageMargin, 4, pageMargin, 24),
            child: Text(
              Strings.of(context).level(level),
              style: AppText.heading,
            ),
          ),
          ?bottom,
        ],
      ),
    );
  }
}
