import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Picks one of a few views. The chosen one is solid ink.
class ModeSwitch extends StatelessWidget {
  const ModeSwitch({
    super.key,
    required this.labels,
    required this.icons,
    required this.selected,
    required this.onSelected,
  });

  final List<String> labels;
  final List<IconData> icons;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, label) in labels.indexed)
          Expanded(
            child: Semantics(
              button: true,
              selected: index == selected,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelected(index),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 60),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 8,
                  ),
                  color: index == selected
                      ? Inks.ink
                      : Inks.ink.withValues(alpha: 0.1),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      children: [
                        Icon(
                          icons[index],
                          size: 20,
                          color: index == selected ? Inks.paper : Inks.ink,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          label,
                          style: AppText.strong.copyWith(
                            fontSize: 14,
                            color: index == selected ? Inks.paper : Inks.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
