import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../strings.dart';
import '../theme.dart';
import '../update_model.dart';
import 'field.dart';

void _download(AppUpdate update) =>
    unawaited(launchUrl(update.download, mode: LaunchMode.externalApplication));

/// A strip above the tabs while a newer build is out.
class UpdateNotice extends StatelessWidget {
  const UpdateNotice({super.key, required this.model});

  final UpdateModel model;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: model,
    builder: (context, _) {
      final update = model.update;
      if (update == null || model.hidden) return const SizedBox.shrink();
      final strings = Strings.of(context);
      final button = TextButton.styleFrom(
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        minimumSize: const Size(48, 48),
      );
      return Semantics(
        liveRegion: true,
        container: true,
        child: Container(
          width: double.infinity,
          color: Inks.blue,
          padding: const EdgeInsetsDirectional.only(start: pageMargin, end: 8),
          child: OverflowBar(
            alignment: MainAxisAlignment.spaceBetween,
            overflowAlignment: OverflowBarAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  strings.updateReady(update.version),
                  style: AppText.strong.copyWith(
                    fontSize: 15,
                    color: Colors.white,
                  ),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton(
                    style: button,
                    onPressed: () => _download(update),
                    child: Text(strings.updateGet),
                  ),
                  TextButton(
                    style: button,
                    onPressed: model.hide,
                    child: Text(strings.updateHide),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// The version in use, and a look for a newer one on demand.
class UpdatePanel extends StatelessWidget {
  const UpdatePanel({super.key, required this.model});

  final UpdateModel model;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: model,
    builder: (context, _) {
      final strings = Strings.of(context);
      final update = model.update;
      final result = model.checking
          ? strings.updateChecking
          : model.failed
          ? strings.updateFailed
          : update != null
          ? strings.updateReady(update.version)
          : model.upToDate
          ? strings.updateNone
          : null;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(strings.updateVersion(model.current), style: AppText.strong),
          const SizedBox(height: 4),
          Text(strings.updateBody, style: AppText.body),
          if (result != null) ...[
            const SizedBox(height: 8),
            Semantics(
              liveRegion: true,
              child: Text(result, style: AppText.strong),
            ),
          ],
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.onSurface,
              padding: EdgeInsets.zero,
            ),
            onPressed: model.checking
                ? null
                : update != null
                ? () => _download(update)
                : () => unawaited(model.check()),
            child: Text(
              update != null ? strings.updateGet : strings.updateCheck,
            ),
          ),
        ],
      );
    },
  );
}
