import 'dart:async';

import 'package:geolocator/geolocator.dart' show Geolocator;
import 'package:flutter_cell_signal_info/flutter_cell_signal_info.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../icons.dart';
import '../radio_source.dart';
import '../strings.dart';
import '../theme.dart';
import '../tower_model.dart';
import '../widgets/field.dart';
import '../widgets/records.dart';
import '../widgets/tower_map.dart';

/// The hunt for the tower itself: walk or drive, and the circle closes in.
class TowerView extends StatelessWidget {
  const TowerView({super.key, required this.tower, required this.mapHeight});

  final TowerModel tower;
  final double mapHeight;

  @override
  Widget build(BuildContext context) {
    final strings = Strings.of(context);
    final (title, body) = _words(strings);
    final search = tower.search;
    final estimate = tower.estimate;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: pageMargin),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                liveRegion: true,
                child: Text(
                  title,
                  style: AppText.heading.copyWith(fontSize: 30),
                ),
              ),
              const SizedBox(height: 8),
              Text(body, style: AppText.body),
            ],
          ),
        ),
        if (search != null || tower.position != null || estimate != null) ...[
          const SizedBox(height: 16),
          SizedBox(
            height: mapHeight,
            child: Semantics(
              label: strings.towerMap,
              child: TowerMap(
                places: search?.places ?? const [],
                count: tower.radio.log.samples.length,
                estimate: estimate,
                others: tower.others,
                position: tower.position,
                heading: tower.hunt.heading?.degrees,
              ),
            ),
          ),
        ],
        Padding(
          padding: const EdgeInsets.fromLTRB(pageMargin, 12, pageMargin, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (estimate != null && !tower.radio.source.isDemo)
                TextButton.icon(
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  onPressed: () => unawaited(_openMap(estimate)),
                  icon: const Icon(AppIcons.location, color: Inks.ink),
                  label: Text(strings.towerOpen),
                ),
              if (estimate != null && estimate.isRecorded) ...[
                const RecordsCredit(),
                const SizedBox(height: 8),
              ],
              Text(
                strings.towerCaveat,
                style: AppText.body.copyWith(fontSize: 14),
              ),
              const SizedBox(height: 12),
              RecordsRow(model: tower.records),
            ],
          ),
        ),
      ],
    );
  }

  (String, String) _words(Strings strings) {
    final problem = tower.problem;
    if (problem != null) {
      return (
        strings.towerNoPosition,
        problem is PositionRefused ? strings.askBody : strings.locationOffBody,
      );
    }
    final search = tower.search;
    final estimate = tower.estimate;
    final position = tower.position;
    if (estimate != null && estimate.isRecorded) {
      final body = strings.towerRecordedBody(
        distanceLabel(estimate.radiusMeters),
      );
      if (position == null) {
        return tower.searching
            ? (strings.towerWaiting, strings.towerWaitingBody)
            : (strings.towerRecorded, '$body ${strings.towerRecordedStart}');
      }
      if (!tower.hasWay) return (strings.towerNear, body);
      return (_where(strings, estimate, position), body);
    }
    if (estimate != null && position != null) {
      final within = strings.towerWithin(
        distanceLabel(estimate.halfRadiusMeters),
        distanceLabel(estimate.radiusMeters),
      );
      final more = estimate.halfRadiusMeters > 200 && tower.searching
          ? ' ${strings.towerMore}'
          : '';
      if (!tower.hasWay) return (strings.towerNear, '$within$more');
      return (_where(strings, estimate, position), '$within$more');
    }
    if (tower.searching) {
      if (position == null) {
        return (strings.towerWaiting, strings.towerWaitingBody);
      }
      return (
        strings.towerGo,
        strings.towerGoBody(search?.places.length ?? 0, TowerSearch.minPlaces),
      );
    }
    return (strings.towerTitle, strings.towerBody);
  }

  static String _where(
    Strings strings,
    TowerEstimate estimate,
    PhonePosition position,
  ) => strings.towerAt(
    distanceLabel(estimate.distanceFrom(position.latitude, position.longitude)),
    strings.point(estimate.bearingFrom(position.latitude, position.longitude)),
  );

  Future<void> _openMap(TowerEstimate estimate) async {
    final at =
        '${estimate.latitude.toStringAsFixed(5)},'
        '${estimate.longitude.toStringAsFixed(5)}';
    await launchUrl(Uri.parse('geo:$at?q=$at'));
  }
}

/// Starts and stops the search, or leads to what stands in its way.
class TowerButton extends StatelessWidget {
  const TowerButton({super.key, required this.tower});

  final TowerModel tower;

  @override
  Widget build(BuildContext context) {
    final strings = Strings.of(context);
    final off = tower.problem != null && tower.problem is! PositionRefused;
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: tower.searching
            ? tower.stop
            : () {
                if (off) unawaited(Geolocator.openLocationSettings());
                tower.start();
              },
        icon: Icon(
          tower.searching ? AppIcons.stop : AppIcons.start,
          color: Inks.paper,
        ),
        label: Text(
          tower.searching
              ? strings.turnStop
              : tower.estimate != null || tower.search != null
              ? strings.towerGoOn
              : strings.towerStart,
        ),
      ),
    );
  }
}
