import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'version.dart';

/// A newer build of the app.
class AppUpdate {
  const AppUpdate(this.version, this.download);

  final String version;

  /// The APK on the project's own release page.
  final Uri download;
}

/// Looks once a day whether GitHub has a newer build.
///
/// This is the only network request of the app. It asks for the public list of
/// releases and sends nothing about the phone, the cells or the person.
class UpdateModel extends ChangeNotifier {
  UpdateModel({
    this.fetch = _fetch,
    Future<Directory> Function()? folder,
    this.current = appVersion,
  }) : _folder = folder ?? getApplicationSupportDirectory;

  static const _repository = 'kuru0777/flutter_cell_signal_info';

  /// Gets the list of releases as JSON.
  final Future<String> Function() fetch;
  final Future<Directory> Function() _folder;
  final String current;

  AppUpdate? update;
  bool checking = false;

  /// Whether the last look failed, such as without a connection.
  bool failed = false;

  /// Whether the last look found nothing newer.
  bool upToDate = false;

  /// Set when the person closed the notice.
  bool hidden = false;

  /// Looks, unless it did so within a day.
  Future<void> checkDaily() async {
    try {
      final mark = File('${(await _folder()).path}/update-check');
      if (mark.existsSync() &&
          DateTime.now().difference(mark.lastModifiedSync()).abs() <
              const Duration(days: 1)) {
        return;
      }
      await check();
      if (!failed) await mark.writeAsString('');
    } on FileSystemException {
      // The next start tries again.
    }
  }

  Future<void> check() async {
    if (checking) return;
    checking = true;
    failed = false;
    upToDate = false;
    notifyListeners();
    try {
      final found = newest(await fetch(), current);
      if (found != null && found.version != update?.version) hidden = false;
      update = found;
      upToDate = found == null;
    } on Exception {
      failed = true;
    }
    checking = false;
    notifyListeners();
  }

  void hide() {
    hidden = true;
    notifyListeners();
  }

  /// The newest release in GitHub's [json] that is newer than [current] and has
  /// an APK, or `null`.
  static AppUpdate? newest(String json, String current) {
    final releases = jsonDecode(json);
    if (releases is! List) throw const FormatException('Not a list');
    AppUpdate? best;
    for (final release in releases.whereType<Map<String, Object?>>()) {
      final tag = release['tag_name'];
      final assets = release['assets'];
      if (release['draft'] == true || tag is! String || assets is! List) {
        continue;
      }
      final version = tag.startsWith('v') ? tag.substring(1) : tag;
      if (compareVersions(version, best?.version ?? current) <= 0) continue;
      for (final asset in assets.whereType<Map<String, Object?>>()) {
        final link = Uri.tryParse('${asset['browser_download_url']}');
        // Never leads anywhere but to a file of this project.
        if (link != null &&
            link.scheme == 'https' &&
            link.host == 'github.com' &&
            link.path.startsWith('/$_repository/releases/download/') &&
            link.path.endsWith('.apk')) {
          best = AppUpdate(version, link);
          break;
        }
      }
    }
    return best;
  }

  static Future<String> _fetch() async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10)
      ..userAgent = 'cell-signal-info-example';
    try {
      final request = await client.getUrl(
        Uri.https('api.github.com', '/repos/$_repository/releases', {
          'per_page': '20',
        }),
      );
      request.headers.set(
        HttpHeaders.acceptHeader,
        'application/vnd.github+json',
      );
      final response = await request.close().timeout(
        const Duration(seconds: 15),
      );
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('GitHub answered ${response.statusCode}');
      }
      return await response
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 15));
    } finally {
      client.close(force: true);
    }
  }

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

/// Orders two versions as semver does: `1.0.0-beta.2`, `1.0.0-beta.10`, `1.0.0`.
/// What is not a version sorts below everything.
int compareVersions(String a, String b) {
  final first = _parse(a);
  final second = _parse(b);
  if (first == null || second == null) {
    return (first == null ? 0 : 1) - (second == null ? 0 : 1);
  }
  for (var i = 0; i < 3; i++) {
    final order = first.$1[i].compareTo(second.$1[i]);
    if (order != 0) return order;
  }
  final before = first.$2;
  final after = second.$2;
  if (before.isEmpty || after.isEmpty) {
    return (before.isEmpty ? 1 : 0) - (after.isEmpty ? 1 : 0);
  }
  for (var i = 0; i < before.length && i < after.length; i++) {
    final x = int.tryParse(before[i]);
    final y = int.tryParse(after[i]);
    final order = x != null && y != null
        ? x.compareTo(y)
        : x != null
        ? -1
        : y != null
        ? 1
        : before[i].compareTo(after[i]);
    if (order != 0) return order;
  }
  return before.length.compareTo(after.length);
}

(List<int>, List<String>)? _parse(String version) {
  final match = RegExp(r'^(\d+)\.(\d+)\.(\d+)(?:-([0-9A-Za-z.-]+))?(?:\+.*)?$')
      .firstMatch(version);
  if (match == null) return null;
  return (
    [for (var i = 1; i <= 3; i++) int.parse(match[i]!)],
    match[4]?.split('.') ?? const [],
  );
}
