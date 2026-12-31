import 'dart:async';
import 'dart:convert';

import 'package:share_plus/share_plus.dart';

/// Opens Android's share sheet with the log as a file. It goes nowhere until the
/// person picks where.
void shareCsv(String csv) => unawaited(
  SharePlus.instance.share(
    ShareParams(
      files: [XFile.fromData(utf8.encode(csv), mimeType: 'text/csv')],
      fileNameOverrides: const ['cell-signal.csv'],
    ),
  ),
);
