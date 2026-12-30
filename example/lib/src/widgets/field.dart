import 'package:material_ui/material_ui.dart';

import '../icons.dart';
import '../strings.dart';
import '../theme.dart';

/// Keeps text clear of the screen edges.
const double pageMargin = 24;

/// A full-width area of one ink that runs up under the status bar. Text on it
/// is always dark.
class ColorField extends StatelessWidget {
  const ColorField({super.key, required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => _Ink(
    color: color,
    child: DefaultTextStyle.merge(
      style: const TextStyle(color: Inks.ink),
      child: IconTheme.merge(
        data: const IconThemeData(color: Inks.ink),
        child: SafeArea(bottom: false, child: child),
      ),
    ),
  );
}

/// An area whose colour glides to the next one.
class _Ink extends StatelessWidget {
  const _Ink({required this.color, this.child});

  final Color color;
  final Widget? child;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 500),
    curve: Curves.easeOut,
    color: color,
    width: double.infinity,
    child: child,
  );
}

/// A scrolling page that opens with a [ColorField]. The strip under the status
/// bar keeps the field's [color], so its dark icons stay readable and the level
/// stays in view.
class FieldScroll extends StatelessWidget {
  const FieldScroll({super.key, required this.color, required this.children});

  final Color color;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      ListView(padding: EdgeInsets.zero, children: children),
      Positioned(
        top: 0,
        left: 0,
        right: 0,
        height: MediaQuery.paddingOf(context).top,
        child: _Ink(color: color),
      ),
    ],
  );
}

/// Marks made-up readings, and leads back out of the demo.
class DemoTag extends StatelessWidget {
  const DemoTag({super.key, required this.onLeave});

  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    final strings = Strings.of(context);
    return Semantics(
      button: true,
      hint: strings.leaveDemo,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onLeave,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(AppIcons.demo, size: 18),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  strings.demo,
                  style: AppText.strong.copyWith(fontSize: 15),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A whole screen that says one thing.
class MessageField extends StatelessWidget {
  const MessageField({
    super.key,
    required this.color,
    required this.icon,
    required this.title,
    required this.body,
    this.actions = const [],
  });

  final Color color;
  final IconData icon;
  final String title;
  final String body;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => ColorField(
    color: color,
    child: LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        padding: const EdgeInsets.all(pageMargin),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: (box.maxHeight - 2 * pageMargin).clamp(
              0,
              double.infinity,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, size: 96),
              const SizedBox(height: 40),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.heading),
                  const SizedBox(height: 16),
                  Text(body, style: AppText.body),
                  if (actions.isNotEmpty) const SizedBox(height: 28),
                  Wrap(spacing: 8, runSpacing: 8, children: actions),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// A label and its value in two even columns. A missing value is said, not
/// hidden.
class FactRow extends StatelessWidget {
  const FactRow(this.label, this.value, {super.key});

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final color = DefaultTextStyle.of(context).style.color!;
    return MergeSemantics(
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: color.withValues(alpha: 0.16)),
          ),
        ),
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Expanded(child: Text(label, style: AppText.body)),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                value ?? Strings.of(context).notReported,
                style: value == null
                    ? AppText.body.copyWith(
                        color: color.withValues(alpha: 0.62),
                      )
                    : AppText.strong,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The part of a page under its colour field.
class PageSection extends StatelessWidget {
  const PageSection({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(pageMargin, 32, pageMargin, 0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(header: true, child: Text(title, style: AppText.section)),
        const SizedBox(height: 12),
        ...children,
      ],
    ),
  );
}

/// The minus sign that has the width of a digit, for readings in dBm.
String signed(num value) =>
    value < 0 ? '\u2212${value.abs()}' : value.toString();
