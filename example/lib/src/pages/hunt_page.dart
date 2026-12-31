import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_cell_signal_info/flutter_cell_signal_info.dart';
import 'package:material_ui/material_ui.dart';

import '../hunt_model.dart';
import '../icons.dart';
import '../strings.dart';
import '../theme.dart';
import '../tower_model.dart';
import '../widgets/camera_view.dart';
import '../widgets/cell_facts.dart';
import '../widgets/field.dart';
import '../widgets/mode_switch.dart';
import '../widgets/rose.dart';
import '../widgets/scope.dart';
import '../widgets/tower_map.dart' show distanceLabel;
import 'tower_view.dart';

/// Three ways to look for more signal: a turn on the spot, the same turn through
/// the camera, and a comparison of places. All of them only measure.
class HuntPage extends StatefulWidget {
  const HuntPage({
    super.key,
    required this.hunt,
    required this.tower,
    required this.onDemo,
    this.camera = const CameraView(),
  });

  final HuntModel hunt;
  final TowerModel tower;
  final VoidCallback onDemo;

  /// The picture behind the camera hunt.
  final Widget camera;

  @override
  State<HuntPage> createState() => _HuntPageState();
}

class _HuntPageState extends State<HuntPage> {
  int _mode = 0;

  HuntModel get _hunt => widget.hunt;
  TowerModel get _tower => widget.tower;

  @override
  void initState() {
    super.initState();
    _hunt.watchHeading();
  }

  @override
  void dispose() {
    _hunt.unwatchHeading();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    // The tower's model passes on what the hunt's says.
    listenable: _tower,
    builder: (context, _) {
      final strings = Strings.of(context);
      final result = _hunt.survey.result;
      final best = result != null && result.isClear ? result.best : null;
      final turn = best != null && _hunt.heading != null
          ? best.turnFrom(_hunt.heading!.degrees)
          : null;
      final needsCompass = _mode < 2 && _hunt.noCompass;
      return ColorField(
        color: switch (_mode) {
          _ when needsCompass => Inks.none,
          2 => Inks.of(_hunt.live?.level ?? SignalLevel.none),
          3 => _tower.hasWay ? Inks.good : Inks.moderate,
          _ => best == null ? Inks.moderate : Inks.good,
        },
        child: Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) => ListView(
                  padding: const EdgeInsets.only(top: 12, bottom: 24),
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: pageMargin,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ModeSwitch(
                            labels: strings.huntModes,
                            icons: const [
                              AppIcons.turn,
                              AppIcons.camera,
                              AppIcons.location,
                              AppIcons.cells,
                            ],
                            selected: _mode,
                            onSelected: (mode) => setState(() => _mode = mode),
                          ),
                          _Target(hunt: _hunt),
                          if (_hunt.radio.source.isDemo)
                            DemoTag(onLeave: widget.onDemo),
                          const SizedBox(height: 12),
                        ],
                      ),
                    ),
                    if (needsCompass)
                      _Words(strings.noCompass, strings.noCompassBody)
                    else if (_mode == 2)
                      _Spots(hunt: _hunt)
                    else if (_mode == 3)
                      TowerView(
                        tower: _tower,
                        mapHeight: math.max(box.maxHeight * 0.48, 260),
                      )
                    else ...[
                      _turnWords(strings, result, turn),
                      const SizedBox(height: 16),
                      if (_mode == 0)
                        Center(
                          child: SizedBox.square(
                            dimension: math.max(
                              220,
                              math.min(
                                box.maxWidth - 2 * pageMargin,
                                box.maxHeight * 0.5,
                              ),
                            ),
                            child: Semantics(
                              label:
                                  '${(_hunt.survey.progress * 100).round()}%',
                              child: CustomPaint(
                                painter: RosePainter(
                                  survey: _hunt.survey,
                                  heading: _hunt.heading?.degrees ?? 0,
                                  progress: _hunt.survey.progress,
                                  facing: _hunt.turning
                                      ? _hunt.facing?.index
                                      : null,
                                  best: best?.index,
                                  points: strings.points,
                                ),
                              ),
                            ),
                          ),
                        )
                      else
                        SizedBox(
                          height: math.max(box.maxHeight * 0.5, 280),
                          child: Scope(
                            camera: widget.camera,
                            survey: _hunt.survey,
                            heading: _hunt.heading?.degrees ?? 0,
                            progress: _hunt.survey.progress,
                            best: best,
                            points: strings.points,
                            tower: _towerMark(strings),
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          pageMargin,
                          16,
                          pageMargin,
                          0,
                        ),
                        child: Text(
                          strings.turnCaveat,
                          style: AppText.body.copyWith(fontSize: 14),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            // Always in reach, also while the page is scrolled.
            if (!needsCompass && _mode != 2)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  pageMargin,
                  8,
                  pageMargin,
                  16,
                ),
                child: _mode == 3
                    ? TowerButton(tower: _tower)
                    : _turnButton(strings, result),
              ),
          ],
        ),
      );
    },
  );

  /// The tower for the camera, once the search knows a side to look at.
  ///
  /// The compass counts from magnetic north and the map from true north. They
  /// differ by a few degrees in most places, less than the estimate is off.
  TowerMark? _towerMark(Strings strings) {
    final estimate = _tower.estimate;
    final position = _tower.position;
    if (!_tower.hasWay || estimate == null || position == null) return null;
    final away = estimate.distanceFrom(position.latitude, position.longitude);
    return TowerMark(
      estimate.bearingFrom(position.latitude, position.longitude),
      '${strings.towerShort} ~${distanceLabel(away)}',
    );
  }

  Widget _turnButton(Strings strings, SurveyResult? result) {
    final (icon, label) = switch (result) {
      _ when _hunt.turning => (AppIcons.stop, strings.turnStop),
      null when !_hunt.survey.cellChanged => (
        AppIcons.start,
        strings.turnStart,
      ),
      _ => (AppIcons.restart, strings.turnAgain),
    };
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: _hunt.turning ? _hunt.stopTurn : _hunt.startTurn,
        icon: Icon(icon, color: Inks.paper),
        label: Text(label),
      ),
    );
  }

  Widget _turnWords(Strings strings, SurveyResult? result, double? turn) {
    if (_hunt.turning) {
      final facing = _hunt.facing;
      final hold = facing == null || facing.count < _hunt.turnPerSlice;
      return _Words(
        hold ? strings.turnHold : strings.turnNext,
        '${strings.turnCount(_hunt.turnReadings, _hunt.turnTotal)}. '
        '${strings.turnHoldBody}',
      );
    }
    if (_hunt.survey.cellChanged) {
      return _Words(strings.turnMoved, strings.turnMovedBody);
    }
    if (result == null) {
      return _mode == 1
          ? _Words(strings.cameraTitle, strings.cameraBody)
          : _Words(strings.turnTitle, strings.turnBody);
    }
    if (!result.isClear) {
      return _Words(strings.turnUnclear, strings.turnUnclearBody);
    }
    final face = strings.turnFace(strings.point(result.best.centerDegrees));
    final lead = strings.turnLead(result.advantageDb.toStringAsFixed(0));
    final way = turn == null
        ? null
        : turn.abs() <= 12
        ? strings.turnAhead
        : turn > 0
        ? strings.turnRight(turn.round())
        : strings.turnLeft(-turn.round());
    return _mode == 1 && way != null
        ? _Words(way, '$face. $lead')
        : _Words(face, [?way, lead].join('. '), live: false);
  }
}

class _Words extends StatelessWidget {
  const _Words(this.title, this.body, {this.live = true});

  final String title;
  final String body;

  /// Whether a screen reader speaks up when the title changes.
  final bool live;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: pageMargin),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          liveRegion: live,
          child: Text(title, style: AppText.heading.copyWith(fontSize: 30)),
        ),
        const SizedBox(height: 8),
        Text(body, style: AppText.body),
      ],
    ),
  );
}

/// The cell that is hunted, its strength right now, and the way to another one.
class _Target extends StatelessWidget {
  const _Target({required this.hunt});

  final HuntModel hunt;

  @override
  Widget build(BuildContext context) {
    final strings = Strings.of(context);
    final live = hunt.live;
    final target = hunt.target;
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => unawaited(_pick(context)),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            target == null
                                ? strings.huntServing
                                : cellName(target),
                            style: AppText.strong,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(AppIcons.open, size: 16),
                      ],
                    ),
                    Text(
                      live == null
                          ? strings.huntSilent
                          : target == null
                          ? cellName(live)
                          : strings.huntTarget,
                      style: AppText.body.copyWith(fontSize: 14),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                live?.dbm == null ? '\u2013' : '${signed(live!.dbm!)} dBm',
                style: AppText.figure,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pick(BuildContext context) => openSheet<void>(context, (
    context,
  ) {
    final strings = Strings.of(context);
    final cells = hunt.radio.cellular?.cells ?? const <CellReading>[];
    void choose(CellReading? cell) {
      Navigator.pop(context);
      hunt.follow(cell);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(pageMargin, 28, pageMargin, 16),
          child: Text(strings.huntPick, style: AppText.section),
        ),
        _Choice(
          title: strings.huntServing,
          body: strings.huntServingBody,
          selected: hunt.target == null,
          onTap: () => choose(null),
        ),
        for (final cell in cells)
          _Choice(
            title: cellName(cell),
            body: cell.dbm == null ? '\u2013' : '${signed(cell.dbm!)} dBm',
            selected: hunt.target?.airId == cell.airId,
            onTap: () => choose(cell),
          ),
      ],
    );
  });
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.title,
    required this.body,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String body;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 60),
        color: selected ? Inks.blue : null,
        padding: const EdgeInsets.symmetric(
          horizontal: pageMargin,
          vertical: 10,
        ),
        child: DefaultTextStyle.merge(
          style: selected ? const TextStyle(color: Colors.white) : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppText.strong),
              Text(body, style: AppText.body.copyWith(fontSize: 14)),
            ],
          ),
        ),
      ),
    ),
  );
}

/// The comparison of places: measure, walk, measure again.
class _Spots extends StatelessWidget {
  const _Spots({required this.hunt});

  final HuntModel hunt;

  @override
  Widget build(BuildContext context) {
    final strings = Strings.of(context);
    final dbm = hunt.live?.dbm;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Words(strings.spotTitle, strings.spotBody),
        Padding(
          padding: const EdgeInsets.fromLTRB(pageMargin - 4, 12, pageMargin, 0),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: ExcludeSemantics(
              child: Text(
                dbm == null ? '\u2013' : signed(dbm),
                textScaler: TextScaler.noScaling,
                style: AppText.reading.copyWith(
                  fontSize: 112,
                  letterSpacing: -5,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: pageMargin),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (hunt.measuringSpot) ...[
                Semantics(
                  liveRegion: true,
                  child: Text(
                    strings.spotMeasuring(
                      hunt.spotProgress,
                      HuntModel.spotReadings,
                    ),
                    style: AppText.section,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    for (var i = 0; i < HuntModel.spotReadings; i++)
                      Expanded(
                        child: Container(
                          height: 14,
                          margin: const EdgeInsetsDirectional.only(end: 3),
                          color: Inks.ink.withValues(
                            alpha: i < hunt.spotProgress ? 1 : 0.16,
                          ),
                        ),
                      ),
                  ],
                ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                    style: TextButton.styleFrom(padding: EdgeInsets.zero),
                    onPressed: hunt.cancelSpot,
                    child: Text(strings.spotCancel),
                  ),
                ),
              ] else
                FilledButton.icon(
                  onPressed: dbm == null ? null : hunt.measureSpot,
                  icon: const Icon(AppIcons.add, color: Inks.paper),
                  label: Text(strings.spotMeasure),
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        for (final spot in hunt.spots) _SpotRow(hunt: hunt, spot: spot),
      ],
    );
  }
}

class _SpotRow extends StatelessWidget {
  const _SpotRow({required this.hunt, required this.spot});

  final HuntModel hunt;
  final Spot spot;

  @override
  Widget build(BuildContext context) {
    final strings = Strings.of(context);
    final first = hunt.spots.first;
    final name = spot.name ?? strings.spotName(spot.number);
    final comparable = first.cell.technology == spot.cell.technology;
    return Container(
      margin: const EdgeInsets.only(bottom: 3),
      color: spot == first ? Inks.ink : Inks.ink.withValues(alpha: 0.1),
      padding: const EdgeInsetsDirectional.only(start: pageMargin, end: 8),
      child: DefaultTextStyle.merge(
        style: TextStyle(color: spot == first ? Inks.paper : Inks.ink),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                button: true,
                hint: strings.spotRename,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => unawaited(_rename(context, name)),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 68),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(name, style: AppText.strong),
                          Text(
                            spot == first
                                ? strings.spotBest
                                : comparable
                                ? strings.spotBehind(
                                    (first.meanDbm - spot.meanDbm)
                                        .toStringAsFixed(0),
                                  )
                                : cellName(spot.cell),
                            style: AppText.body.copyWith(fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(signed(spot.meanDbm.round()), style: AppText.figure),
            IconButton(
              tooltip: strings.spotDelete(name),
              onPressed: () => hunt.remove(spot),
              color: spot == first ? Inks.paper : Inks.ink,
              icon: const Icon(AppIcons.delete, size: 20),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _rename(BuildContext context, String current) async {
    final name = await showDialog<String>(
      context: context,
      builder: (context) => _NameDialog(current: current),
    );
    if (name != null) hunt.rename(spot, name);
  }
}

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.current});

  final String current;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _text = TextEditingController(text: widget.current)
    ..selection = TextSelection(
      baseOffset: 0,
      extentOffset: widget.current.length,
    );

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = Strings.of(context);
    final color = Theme.of(context).colorScheme.onSurface;
    void save() => Navigator.pop(context, _text.text);
    return AlertDialog(
      shape: const RoundedRectangleBorder(),
      title: Text(
        strings.spotRename,
        style: AppText.section.copyWith(color: color),
      ),
      content: TextField(
        controller: _text,
        autofocus: true,
        maxLength: 30,
        textCapitalization: TextCapitalization.sentences,
        style: AppText.body.copyWith(color: color),
        onSubmitted: (_) => save(),
      ),
      actions: [
        TextButton(
          style: TextButton.styleFrom(foregroundColor: color),
          onPressed: () => Navigator.pop(context),
          child: Text(strings.cancel),
        ),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: color),
          onPressed: save,
          child: Text(strings.save),
        ),
      ],
    );
  }
}
