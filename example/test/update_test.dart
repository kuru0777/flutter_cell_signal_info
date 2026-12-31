import 'dart:convert';
import 'dart:io';

import 'package:flutter_cell_signal_info_example/src/radio_source.dart';
import 'package:flutter_cell_signal_info_example/src/update_model.dart';
import 'package:flutter_cell_signal_info_example/src/version.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

const _files =
    'https://github.com/kuru0777/flutter_cell_signal_info/releases/download';

Map<String, Object?> release(String tag, {String? link, bool draft = false}) =>
    {
      'tag_name': tag,
      'draft': draft,
      'assets': [
        {'browser_download_url': link ?? '$_files/$tag/app.apk'},
      ],
    };

void main() {
  setUpAll(loadAppFonts);

  test('the version in the code is the one in pubspec.yaml', () {
    final line = File('pubspec.yaml')
        .readAsLinesSync()
        .firstWhere((line) => line.startsWith('version: '));
    expect(line.substring(9).split('+').first, appVersion);
  });

  test('orders versions as semver does', () {
    const ordered = [
      'nonsense',
      '0.1.9',
      '0.2.0-alpha',
      '0.2.0-beta.2',
      '0.2.0-beta.10',
      '0.2.0',
      '0.10.0',
    ];
    for (var i = 0; i < ordered.length; i++) {
      for (var j = 0; j < ordered.length; j++) {
        expect(
          compareVersions(ordered[i], ordered[j]).sign,
          i.compareTo(j),
          reason: '${ordered[i]} and ${ordered[j]}',
        );
      }
    }
  });

  test('picks the newest release with an APK of this project', () {
    final json = jsonEncode([
      release('v0.2.0-beta.4'),
      release('v0.2.0-beta.6'),
      release('v0.2.0-beta.5'),
      release('v0.3.0', draft: true),
      release('v0.4.0', link: 'https://example.com/app.apk'),
      release('v0.5.0', link: '$_files/v0.5.0/notes.txt'),
    ]);
    final update = UpdateModel.newest(json, '0.2.0-beta.4')!;
    expect(update.version, '0.2.0-beta.6');
    expect('${update.download}', '$_files/v0.2.0-beta.6/app.apk');
    expect(UpdateModel.newest(json, '0.2.0'), isNull);
    expect(() => UpdateModel.newest('{}', '0.2.0'), throwsFormatException);
  });

  test('looks once a day, and again after a failure', () async {
    final folder = await emptyFolder();
    var looks = 0;
    var broken = true;
    final model = UpdateModel(
      folder: () async => folder,
      fetch: () async {
        looks++;
        if (broken) throw const SocketException('offline');
        return '[]';
      },
    );
    await model.checkDaily();
    expect(model.failed, isTrue);
    broken = false;
    await model.checkDaily();
    await model.checkDaily();
    expect(looks, 2);
    expect(model.upToDate, isTrue);
  });

  testWidgets('says that a newer build is out', (tester) async {
    await openApp(
      tester,
      DemoSource(),
      updates: UpdateModel(
        folder: emptyFolder,
        current: '0.2.0-beta.4',
        fetch: () async => jsonEncode([release('v0.2.0-beta.5')]),
      ),
    );
    await tester.pump();
    expect(find.text('Version 0.2.0-beta.5 is out'), findsOneWidget);
    expect(find.text('Download'), findsOneWidget);
    await tester.tap(find.text('Hide'));
    await tester.pump();
    expect(find.text('Version 0.2.0-beta.5 is out'), findsNothing);
    await closeApp(tester);
  });
}
