import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_cell_signal_info/flutter_cell_signal_info.dart';
import 'package:flutter_cell_signal_info_example/src/cell_records.dart';
import 'package:flutter_cell_signal_info_example/src/radio_source.dart';
import 'package:flutter_cell_signal_info_example/src/records_model.dart';
import 'package:flutter_cell_signal_info_example/src/update_model.dart';
import 'package:flutter_cell_signal_info_example/src/widgets/tower_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show FilledButton;

import 'support.dart';

final _button = find.widgetWithText(FilledButton, 'Choose the file');

/// Made-up cells of the test network 001-01, in OpenCelliD's columns. Two of
/// them are sides of LTE site 77.
const _rows = '''
LTE,1,1,4021,19712,0,0.020,0.010,1000,12,1,1700000000,1790000000,0
LTE,1,1,4021,19713,0,0.022,0.014,1400,8,1,1700000000,1790000100,0
LTE,1,1,4021,19968,0,0.900,0.900,1000,3,1,1700000000,1780000000,0
GSM,1,1,5,700,0,1.0,2.0,3000,3,1,1700000000,1780000000,0
GSM,1,1,6,700,0,3.0,4.0,3000,3,1,1700000000,1780000000,0
NR,1,1,9,34359738367,0,5.0,6.0,200,3,1,1700000000,1780000000,0
''';

CellReading cell(
  CellTechnology technology,
  int id, {
  int area = 4021,
  String mnc = '01',
}) => CellReading(
  technology: technology,
  connection: CellConnection.primary,
  level: SignalLevel.good,
  dbm: -90,
  mcc: '001',
  mnc: mnc,
  areaCode: area,
  cellId: id,
  physicalCellId: 1,
  channel: 1300,
);

void main() {
  setUpAll(loadAppFonts);
  late Directory folder;
  setUp(() => folder = Directory.systemTemp.createTempSync('records'));
  tearDown(() => folder.deleteSync(recursive: true));

  Future<CellRecords?> read(List<int> bytes) async {
    final source = File('${folder.path}/export')..writeAsBytesSync(bytes);
    final target = File('${folder.path}/table');
    await CellRecords.import(source.path, target.path);
    return CellRecords.open(target);
  }

  test('reads an export, gzipped or not', () async {
    for (final bytes in [_rows.codeUnits, gzip.encode(_rows.codeUnits)]) {
      final records = await read(bytes);
      expect(records!.length, 6);
      expect(
        records.newest,
        DateTime.fromMillisecondsSinceEpoch(1790000100 * 1000, isUtc: true),
      );
    }
  });

  test('skips the header of the full export and broken rows', () async {
    const text =
        'radio,mcc,net,area,cell,unit,lon,lat,range,samples,changeable,'
        'created,updated,averageSignal\n'
        'LTE,1,1,x\nLTE,1,1,1,1,0,500,1,1,1,1,1,1,0\n$_rows';
    expect((await read(text.codeUnits))!.length, 6);
  });

  test('averages the sides of an LTE tower', () async {
    final records = (await read(_rows.codeUnits))!;
    // A third side that nobody has recorded still finds its tower.
    final place = records.lookUp(cell(CellTechnology.lte, 19714))!;
    expect(place.latitude, closeTo(0.012, 1e-6));
    expect(place.longitude, closeTo(0.021, 1e-6));
    expect(place.isRecorded, isTrue);
    expect(place.radiusMeters, closeTo(1200 / 1.41421, 1));
  });

  test('keeps other cells apart', () async {
    final records = (await read(_rows.codeUnits))!;
    expect(records.lookUp(cell(CellTechnology.gsm, 700, area: 5))!.latitude, 2);
    expect(records.lookUp(cell(CellTechnology.gsm, 700, area: 6))!.latitude, 4);
    expect(records.lookUp(cell(CellTechnology.gsm, 700, area: 7)), isNull);
    expect(records.lookUp(cell(CellTechnology.wcdma, 19712)), isNull);
    expect(records.lookUp(cell(CellTechnology.lte, 19712, mnc: '02')), isNull);
    expect(records.lookUp(cell(CellTechnology.nr, 34359738367))!.latitude, 6);
  });

  test('refuses a file without cells and keeps the old table', () async {
    await read(_rows.codeUnits);
    await expectLater(
      read('hello\nworld'.codeUnits),
      throwsA(
        isA<RecordsException>().having(
          (e) => e.problem,
          'problem',
          RecordsProblem.notRecords,
        ),
      ),
    );
    final table = File('${folder.path}/table');
    expect((await CellRecords.open(table))!.length, 6);
    table.writeAsBytesSync([1, 2, 3]);
    expect(await CellRecords.open(table), isNull);
  });

  test('notices a download that broke off', () async {
    final incomplete = throwsA(
      isA<RecordsException>().having(
        (e) => e.problem,
        'problem',
        RecordsProblem.incomplete,
      ),
    );
    final many = [
      for (var i = 0; i < 20000; i++)
        'LTE,1,1,4021,${i * 7919 % 99999999},0,0.0$i,0.0$i,1000,12,1,'
            '1700000000,1790000000,0\n',
    ].join();
    final zipped = gzip.encode(many.codeUnits);
    expect((await read(zipped))!.length, 20000);
    for (final share in [0.1, 0.5, 0.9, 0.9999]) {
      await expectLater(
        read(zipped.sublist(0, (zipped.length * share).round())),
        incomplete,
      );
    }
    await expectLater(
      read(many.substring(0, many.length - 40).codeUnits),
      incomplete,
    );
    // Two gzip files in one are unusual, but whole.
    final double = [...zipped, ...gzip.encode(_rows.codeUnits)];
    expect((await read(double))!.length, 20006);
  });

  test('finds the towers around, of the same network only', () async {
    const more =
        'LTE,1,1,4021,51200,0,0.030,0.010,1000,12,1,1700000000,1790000000,0\n'
        'LTE,1,1,4021,51201,0,0.032,0.010,1000,12,1,1700000000,1790000000,0\n'
        'LTE,1,2,4021,76800,0,0.021,0.010,1000,12,1,1700000000,1790000000,0\n';
    final records = (await read('$_rows$more'.codeUnits))!;
    final here = cell(CellTechnology.lte, 25600);
    List<TowerEstimate> near(CellReading cell) =>
        records.near(cell, latitude: 0.012, longitude: 0.0205);
    final found = near(here);
    expect(found, hasLength(2));
    expect(found.first.longitude, closeTo(0.021, 1e-6));
    expect(found.last.longitude, closeTo(0.031, 1e-6));
    expect(near(cell(CellTechnology.lte, 19712)), hasLength(1));
    expect(near(cell(CellTechnology.lte, 1, mnc: '02')), hasLength(1));
    expect(near(cell(CellTechnology.lte, 1, mnc: '03')), isEmpty);
    expect(records.countOfNetwork(here), 8);
    expect(records.countOfNetwork(cell(CellTechnology.lte, 1, mnc: '03')), 0);
  });

  testWidgets('says when the tower is not in the file, and shows the others', (
    tester,
  ) async {
    final source = File('${folder.path}/286.csv')..writeAsStringSync(_rows);
    Future<void> open(CellReading reading) async {
      final model = RecordsModel(
        folder: () async => folder,
        pick: () async => source.path,
      );
      await tester.runAsync(model.choose);
      await openApp(
        tester,
        FixedSource(
          info: CellularInfo(cells: [reading]),
          position: const PhonePosition(0.012, 0.018, accuracyMeters: 8),
        ),
        tab: 2,
        records: model,
      );
      await tester.runAsync(model.load);
      await tester.tap(find.text('Tower'));
      await tester.pump();
    }

    await open(cell(CellTechnology.lte, 1, mnc: '03'));
    expect(find.text('Not on record'), findsOneWidget);
    expect(find.textContaining('no cells of this network'), findsOneWidget);
    await closeApp(tester);

    await open(cell(CellTechnology.lte, 25600));
    expect(find.textContaining('has 6 cells of this network'), findsOneWidget);
    await tester.tap(find.text('Start searching'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Start moving'), findsOneWidget);
    expect(find.textContaining('not in your file'), findsOneWidget);
    final map = tester.widget<TowerMap>(find.byType(TowerMap));
    expect(map.nearby, hasLength(1));
    expect(map.estimate, isNull);
    await closeApp(tester);
  });

  testWidgets('shows a tower from the records at once', (tester) async {
    final source = File('${folder.path}/286.csv.gz')
      ..writeAsBytesSync(gzip.encode(_rows.codeUnits));
    var picks = 0;
    final model = RecordsModel(
      folder: () async => folder,
      pick: () async {
        picks++;
        return source.path;
      },
    );
    await openApp(
      tester,
      FixedSource(info: CellularInfo(cells: [cell(CellTechnology.lte, 19712)])),
      tab: 2,
      records: model,
    );
    await tester.tap(find.text('Tower'));
    await tester.pump();
    expect(find.text('Where is the tower?'), findsOneWidget);
    await tester.ensureVisible(find.text('Add the records'));
    await tester.pump();
    await tester.tap(find.text('Add the records'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.ensureVisible(find.text('Choose the file'));
    await tester.pump();
    // What the button does, outside of the test's clock because it reads files.
    expect(tester.widget<FilledButton>(_button).onPressed, isNotNull);
    await tester.runAsync(model.choose);
    await tester.pump();
    expect(picks, 1);
    expect(
      find.textContaining('6 cells, up to', skipOffstage: false),
      findsWidgets,
    );
    Navigator.pop(tester.element(find.text('Choose the file')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('This tower is on record'), findsOneWidget);
    expect(
      find.textContaining('OpenCellID', skipOffstage: false),
      findsOneWidget,
    );
    await closeApp(tester);
  });

  testWidgets('the sheet and the notice fit big text and read well', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    for (final (size, scale) in const [
      (Size(320, 568), 1.6),
      (Size(400, 860), 1.0),
    ]) {
      await openApp(
        tester,
        FixedSource(
          info: CellularInfo(cells: [cell(CellTechnology.lte, 19712)]),
        ),
        tab: 2,
        locale: const Locale('tr'),
        size: size,
        textScale: scale,
        updates: UpdateModel(
          folder: emptyFolder,
          current: '0.2.0-beta.4',
          fetch: () async =>
              '[{"tag_name":"v0.2.0-beta.5","assets":[{"browser_download_url":'
              '"https://github.com/kuru0777/flutter_cell_signal_info/releases/'
              'download/v0.2.0-beta.5/app.apk"}]}]',
        ),
      );
      await tester.pump();
      expect(find.text('0.2.0-beta.5 sürümü çıktı'), findsOneWidget);
      await tester.tap(find.text('Kule'));
      await tester.pump();
      await tester.scrollUntilVisible(
        find.text('Kayıtları ekle'),
        120,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Kayıtları ekle'));
      await tester.pump();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await tester.tap(find.text('Kayıtları ekle'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Dosyayı seç', skipOffstage: false), findsOneWidget);
      expect(tester.takeException(), isNull);
      await closeApp(tester);
    }
    semantics.dispose();
  });
}
