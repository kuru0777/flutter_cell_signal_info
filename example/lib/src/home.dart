import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_cell_signal_info/flutter_cell_signal_info.dart';
import 'package:permission_handler/permission_handler.dart';

import 'hunt_model.dart';
import 'icons.dart';
import 'pages/analysis_page.dart';
import 'pages/cells_page.dart';
import 'pages/hunt_page.dart';
import 'pages/signal_page.dart';
import 'pages/wifi_page.dart';
import 'radio_model.dart';
import 'radio_source.dart';
import 'records_model.dart';
import 'strings.dart';
import 'theme.dart';
import 'tower_model.dart';
import 'update_model.dart';
import 'widgets/field.dart';
import 'widgets/update_notice.dart';

class Home extends StatefulWidget {
  const Home({
    super.key,
    required this.source,
    required this.camera,
    required this.onExport,
    this.records,
    this.updates,
    this.initialTab = 0,
  });

  final RadioSource source;
  final Widget camera;
  final ValueChanged<String> onExport;
  final int initialTab;
  final RecordsModel? records;
  final UpdateModel? updates;

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  late final RadioModel _model = RadioModel(widget.source)..start();
  late final RecordsModel _records = widget.records ?? RecordsModel();
  late final UpdateModel _updates = widget.updates ?? UpdateModel();
  late final HuntModel _hunt = HuntModel(_model);
  late final TowerModel _tower = TowerModel(_model, _hunt, _records);
  late final AppLifecycleListener _lifecycle;
  late int _tab = widget.initialTab;
  bool _refused = false;

  @override
  void initState() {
    super.initState();
    unawaited(_records.load());
    unawaited(_updates.checkDaily());
    _lifecycle = AppLifecycleListener(
      onHide: () {
        _model.stop();
        _hunt.sleep();
        _tower.sleep();
      },
      onShow: () {
        _model.start();
        _hunt.wake();
        _tower.wake();
        unawaited(_updates.checkDaily());
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _tower.dispose();
    _hunt.dispose();
    _model.dispose();
    _records.dispose();
    _updates.dispose();
    super.dispose();
  }

  Future<void> _ask() async {
    if (_refused) {
      await openAppSettings();
      return;
    }
    // Android shows no dialog once it was refused for good; the button then
    // leads to the settings.
    final status = await [Permission.location, Permission.phone].request();
    if (!mounted) return;
    setState(() {
      _refused = status[Permission.location]?.isPermanentlyDenied ?? false;
    });
  }

  void _toggleDemo() {
    _tower.reset();
    _model.use(_model.source.isDemo ? widget.source : DemoSource());
    _hunt.reset();
  }

  void _huntCell(CellReading cell) {
    _hunt.follow(cell);
    setState(() => _tab = 2);
  }

  @override
  Widget build(BuildContext context) {
    final strings = Strings.of(context);
    return ListenableBuilder(
      listenable: _model,
      builder: (context, _) => Scaffold(
        body: switch (_tab) {
          4 => WifiPage(model: _model, onDemo: _toggleDemo),
          _ when _model.error != null => _Problem(
            error: _model.error!,
            refused: _refused,
            onAsk: () => unawaited(_ask()),
            onDemo: _toggleDemo,
          ),
          _ when _model.cellular == null => MessageField(
            color: Inks.none,
            icon: AppIcons.signal,
            title: strings.waiting,
            body: strings.waitingBody,
          ),
          2 => HuntPage(
            hunt: _hunt,
            tower: _tower,
            onDemo: _toggleDemo,
            camera: widget.camera,
          ),
          _ when _model.cellular!.servingCell == null => MessageField(
            color: Inks.none,
            icon: AppIcons.noSignal,
            title: strings.noService,
            body: strings.noServiceBody,
            actions: [
              TextButton(onPressed: _toggleDemo, child: Text(strings.seeDemo)),
            ],
          ),
          1 => CellsPage(model: _model, onDemo: _toggleDemo, onHunt: _huntCell),
          3 => AnalysisPage(
            model: _model,
            onDemo: _toggleDemo,
            onExport: widget.onExport,
            updates: _updates,
          ),
          _ => SignalPage(model: _model, onDemo: _toggleDemo),
        },
        bottomNavigationBar: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            UpdateNotice(model: _updates),
            NavigationBar(
              selectedIndex: _tab,
              onDestinationSelected: (tab) => setState(() => _tab = tab),
              destinations: [
                for (final (index, icon) in const [
                  AppIcons.signal,
                  AppIcons.cells,
                  AppIcons.hunt,
                  AppIcons.analysis,
                  AppIcons.wifi,
                ].indexed)
                  NavigationDestination(
                    icon: Icon(icon),
                    label: strings.tabs[index],
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// What to do about a read that Android refused.
class _Problem extends StatelessWidget {
  const _Problem({
    required this.error,
    required this.refused,
    required this.onAsk,
    required this.onDemo,
  });

  final CellSignalException error;
  final bool refused;
  final VoidCallback onAsk;
  final VoidCallback onDemo;

  @override
  Widget build(BuildContext context) {
    final strings = Strings.of(context);
    final demo = TextButton(onPressed: onDemo, child: Text(strings.seeDemo));
    return switch (error.code) {
      CellSignalException.permissionDenied => MessageField(
        color: Inks.good,
        icon: AppIcons.location,
        title: strings.askTitle,
        body: strings.askBody,
        actions: [
          FilledButton(
            onPressed: onAsk,
            child: Text(refused ? strings.openSettings : strings.allow),
          ),
          demo,
        ],
      ),
      CellSignalException.locationOff => MessageField(
        color: Inks.moderate,
        icon: AppIcons.location,
        title: strings.locationOff,
        body: strings.locationOffBody,
        actions: [demo],
      ),
      CellSignalException.unsupported => MessageField(
        color: Inks.none,
        icon: AppIcons.noSignal,
        title: strings.noRadio,
        body: strings.noRadioBody,
        actions: [demo],
      ),
      _ => MessageField(
        color: Inks.poor,
        icon: AppIcons.noSignal,
        title: strings.failed,
        body: error.message,
        actions: [demo],
      ),
    };
  }
}
