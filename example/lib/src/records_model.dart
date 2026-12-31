import 'dart:async';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_cell_signal_info/flutter_cell_signal_info.dart';
import 'package:path_provider/path_provider.dart';

import 'cell_records.dart';

/// Keeps the cell records that the person brought, and says when they are old.
class RecordsModel extends ChangeNotifier {
  RecordsModel({Future<Directory> Function()? folder, this.pick = _pickFile})
    : _folder = folder ?? getApplicationSupportDirectory;

  /// OpenCelliD makes new files every day; new towers matter after a while.
  static const freshFor = Duration(days: 60);

  /// The page that gives out the files, after a free sign-up.
  static final downloadPage = Uri.https('opencellid.org', '/downloads.php');
  static final home = Uri.https('opencellid.org');
  static final license = Uri.https(
    'creativecommons.org',
    '/licenses/by-sa/4.0/',
  );

  final Future<Directory> Function() _folder;

  /// Lets the person choose a file and returns its path.
  final Future<String?> Function() pick;

  CellRecords? records;
  bool importing = false;
  RecordsProblem? problem;

  /// Whether a newer file would likely know more.
  bool get isOld {
    final records = this.records;
    return records != null &&
        DateTime.now().difference(records.newest) > freshFor;
  }

  TowerEstimate? lookUp(CellReading cell) => records?.lookUp(cell);

  Future<File> get _file async => File('${(await _folder()).path}/cells.bin');

  Future<void> load() async {
    try {
      records = await CellRecords.open(await _file);
    } on Exception {
      // Without the table the app only knows less.
      records = null;
    }
    notifyListeners();
  }

  Future<void> choose() async {
    if (importing) return;
    final path = await pick();
    if (path == null) return;
    importing = true;
    problem = null;
    notifyListeners();
    try {
      final target = await _file;
      await CellRecords.import(path, target.path);
      records = await CellRecords.open(target);
    } on RecordsException catch (error) {
      problem = error.problem;
    } on Exception {
      problem = RecordsProblem.notRecords;
    }
    importing = false;
    notifyListeners();
  }

  Future<void> remove() async {
    final file = await _file;
    if (file.existsSync()) await file.delete();
    records = null;
    notifyListeners();
  }

  static Future<String?> _pickFile() async => (await openFile())?.path;

  bool _disposed = false;

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
