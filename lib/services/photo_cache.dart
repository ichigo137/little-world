import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

/// Downloads photos once and keeps the bytes on the device.
/// Later opens read the file and skip the network.
class PhotoCache {
  PhotoCache._();
  static final PhotoCache instance = PhotoCache._();

  final Map<String, Future<Uint8List>> _inFlight = {};
  final HttpClient _client = HttpClient()
    ..maxConnectionsPerHost = 6
    ..idleTimeout = const Duration(seconds: 30);
  Directory? _dir;

  Future<Directory> _cacheDir() async {
    final existing = _dir;
    if (existing != null) return existing;
    final base = await getTemporaryDirectory();
    final dir = Directory('${base.path}/hlw_photos');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    _dir = dir;
    return dir;
  }

  String _fileName(String key) =>
      key.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');

  Future<Uint8List> load(
    String key,
    String url, {
    Map<String, String> headers = const {},
  }) {
    final pending = _inFlight[key];
    if (pending != null) return pending;

    final future = _load(key, url, headers);
    _inFlight[key] = future;
    future.then(
      (_) {
        if (identical(_inFlight[key], future)) {
          _inFlight.remove(key);
        }
      },
      onError: (_) {
        if (identical(_inFlight[key], future)) {
          _inFlight.remove(key);
        }
      },
    );
    return future;
  }

  Future<Uint8List> _load(
    String key,
    String url,
    Map<String, String> headers,
  ) async {
    final dir = await _cacheDir();
    final file = File('${dir.path}/${_fileName(key)}');
    if (await file.exists()) {
      final cached = await file.readAsBytes();
      if (cached.isNotEmpty) return cached;
    }

    final bytes = await _download(url, headers);
    if (bytes.isEmpty) {
      throw const HttpException('Empty photo response.');
    }

    // Write to a temp file first so a partial download is never cached.
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsBytes(bytes, flush: true);
    if (await file.exists()) await file.delete();
    await tmp.rename(file.path);
    return bytes;
  }

  Future<Uint8List> _download(
    String url,
    Map<String, String> headers,
  ) async {
    final request = await _client.getUrl(Uri.parse(url));
    headers.forEach(request.headers.set);
    final response = await request.close();
    if (response.statusCode != HttpStatus.ok) {
      await response.drain<void>();
      throw HttpException('Photo download failed (${response.statusCode}).');
    }
    final builder = BytesBuilder(copy: false);
    await for (final chunk in response) {
      builder.add(chunk);
    }
    return builder.takeBytes();
  }

  /// Downloads photos in the background, two at a time, so a single
  /// tap is never stuck behind ten other downloads.
  Future<void> prefetch(Map<String, String> photos) async {
    if (photos.isEmpty) return;
    final entries = photos.entries.toList();
    var index = 0;

    Future<void> worker() async {
      while (index < entries.length) {
        final entry = entries[index++];
        try {
          await load(entry.key, entry.value);
        } catch (_) {
          // A failed prefetch is fine. The card tries again on open.
        }
      }
    }

    await Future.wait(List.generate(2, (_) => worker()));
  }
}
