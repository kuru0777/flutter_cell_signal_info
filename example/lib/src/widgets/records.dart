import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../cell_records.dart';
import '../icons.dart';
import '../records_model.dart';
import '../strings.dart';
import '../theme.dart';
import 'cell_facts.dart' show openSheet;
import 'field.dart';

void _open(Uri page) =>
    unawaited(launchUrl(page, mode: LaunchMode.externalApplication));

String _day(BuildContext context, DateTime day) =>
    MaterialLocalizations.of(context).formatMediumDate(day);

/// The credit that OpenCelliD asks for where its data is shown.
class RecordsCredit extends StatefulWidget {
  const RecordsCredit({super.key});

  @override
  State<RecordsCredit> createState() => _RecordsCreditState();
}

class _RecordsCreditState extends State<RecordsCredit> {
  late final _home = TapGestureRecognizer()
    ..onTap = () => _open(RecordsModel.home);
  late final _license = TapGestureRecognizer()
    ..onTap = () => _open(RecordsModel.license);

  @override
  void dispose() {
    _home.dispose();
    _license.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const link = TextStyle(decoration: TextDecoration.underline);
    return Text.rich(
      TextSpan(
        style: AppText.body.copyWith(fontSize: 13),
        children: [
          const TextSpan(text: 'Cell tower data from '),
          TextSpan(text: 'OpenCellID', style: link, recognizer: _home),
          const TextSpan(text: ' \u00b7 '),
          TextSpan(text: 'CC BY-SA 4.0', style: link, recognizer: _license),
          TextSpan(text: '. ${Strings.of(context).recordsChanged}'),
        ],
      ),
    );
  }
}

/// What the app has on record, and the way to more.
class RecordsRow extends StatelessWidget {
  const RecordsRow({super.key, required this.model});

  final RecordsModel model;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: model,
    builder: (context, _) {
      final strings = Strings.of(context);
      final records = model.records;
      return Container(
        color: Inks.ink.withValues(alpha: 0.1),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(strings.recordsTitle, style: AppText.strong),
            const SizedBox(height: 2),
            Text(
              records == null
                  ? strings.recordsNone
                  : model.isOld
                  ? strings.recordsOld
                  : strings.recordsHave(
                      _grouped(context, records.length),
                      _day(context, records.newest),
                    ),
              style: AppText.body.copyWith(fontSize: 14),
            ),
            TextButton(
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                alignment: AlignmentDirectional.centerStart,
              ),
              onPressed: () => unawaited(
                openSheet<void>(context, (_) => RecordsSheet(model: model)),
              ),
              child: Text(
                records == null ? strings.recordsAdd : strings.recordsRenew,
              ),
            ),
          ],
        ),
      );
    },
  );

  static String _grouped(BuildContext context, int value) =>
      MaterialLocalizations.of(context).formatDecimal(value);
}

/// How to get the file, and the button that reads it.
class RecordsSheet extends StatelessWidget {
  const RecordsSheet({super.key, required this.model});

  final RecordsModel model;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: model,
    builder: (context, _) {
      final strings = Strings.of(context);
      final records = model.records;
      final color = Theme.of(context).colorScheme.onSurface;
      final plain = TextButton.styleFrom(
        foregroundColor: color,
        padding: EdgeInsets.zero,
      );
      return Padding(
        padding: const EdgeInsets.fromLTRB(pageMargin, 28, pageMargin, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(strings.recordsTitle, style: AppText.section),
            const SizedBox(height: 6),
            Text(strings.recordsPrivate, style: AppText.body),
            const SizedBox(height: 20),
            for (final (index, step) in strings.recordsSteps.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 32,
                      child: Text('${index + 1}', style: AppText.section),
                    ),
                    Expanded(child: Text(step, style: AppText.body)),
                  ],
                ),
              ),
            const SizedBox(height: 6),
            if (model.importing)
              Semantics(
                liveRegion: true,
                child: Text(strings.recordsReading, style: AppText.strong),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: Inks.blue),
                    onPressed: () => _open(RecordsModel.downloadPage),
                    child: Text(strings.recordsPage),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: Inks.blue),
                    onPressed: () => unawaited(model.choose()),
                    child: Text(strings.recordsPick),
                  ),
                ],
              ),
            if (model.problem != null) ...[
              const SizedBox(height: 12),
              Semantics(
                liveRegion: true,
                child: Text(switch (model.problem!) {
                  RecordsProblem.notRecords => strings.recordsWrong,
                  RecordsProblem.incomplete => strings.recordsCut,
                  RecordsProblem.tooLarge => strings.recordsLarge,
                }, style: AppText.strong),
              ),
            ],
            if (records != null && !model.importing) ...[
              const SizedBox(height: 20),
              Text(
                strings.recordsHave(
                  RecordsRow._grouped(context, records.length),
                  _day(context, records.newest),
                ),
                style: AppText.strong,
              ),
              TextButton.icon(
                style: plain,
                onPressed: () => unawaited(model.remove()),
                icon: Icon(AppIcons.delete, color: color),
                label: Text(strings.recordsRemove),
              ),
            ],
            const SizedBox(height: 12),
            const RecordsCredit(),
          ],
        ),
      );
    },
  );
}
