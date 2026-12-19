import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../content.dart';
import 'photo_cache.dart';

/// Loads photo memories and the song playlist from a Supabase
/// Storage bucket. No photos or songs are bundled in the APK.
class MediaCatalog extends ChangeNotifier {
  // Client-side project settings. The publishable key is safe in the app;
  // access to photos is controlled by the bucket policy.
  static const String projectUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://jpcwodibcjjfdfaqfrbo.supabase.co',
  );
  static const String publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable__RJTAkkkW0VfNg1Pse2_kw_o0oVfGim',
  );
  static const String bucketName = 'gggg';
  static const int signedUrlLifetimeSeconds = 86400;
  static const Duration refreshThreshold = Duration(hours: 23);
  static const Duration signedUrlRefreshThreshold = refreshThreshold;

  final SupabaseClient? client;
  DateTime? _manifestLoadedAt;

  MediaCatalog({this.client}) {
    if (remoteEnabled && client?.auth.currentSession != null) {
      _restoreSession();
    } else {
      checkingSession = false;
    }
  }

  bool get remoteEnabled =>
      projectUrl.trim().isNotEmpty &&
      publishableKey.trim().isNotEmpty &&
      client != null;

  bool checkingSession = true;
  bool connected = false;
  bool bypassed = false;
  bool loading = false;
  String? errorMessage;

  List<MemoryItem> gardenMemories = AppContent.gardenMemories;
  List<MemoryItem> treehouseMemories = AppContent.treehouseMemories;
  List<PlaylistTrack> playlist = AppContent.finalePlaylist;

  Future<void> _restoreSession() async {
    await loadPhotoManifest();
  }

  Future<bool> connect(String email, String password) async {
    final normalizedEmail = email.trim();
    if (normalizedEmail.isEmpty || password.isEmpty) {
      errorMessage = 'Enter your email and password.';
      notifyListeners();
      return false;
    }

    loading = true;
    bypassed = false;
    errorMessage = null;
    notifyListeners();

    try {
      await client!.auth.signInWithPassword(
        email: normalizedEmail,
        password: password,
      );
      return await loadPhotoManifest();
    } catch (error) {
      loading = false;
      connected = false;
      errorMessage = _friendlyError(error);
      notifyListeners();
      return false;
    }
  }

  Future<void> refreshIfStale() async {
    if (!remoteEnabled || !connected || loading || _manifestLoadedAt == null) {
      return;
    }
    if (DateTime.now().difference(_manifestLoadedAt!) >=
        signedUrlRefreshThreshold) {
      await loadPhotoManifest(silent: true);
    }
  }

  Future<void> refreshIfExpired() => refreshIfStale();

  Future<bool> loadPhotoManifest({bool silent = false}) async {
    if (!remoteEnabled || client!.auth.currentSession == null) {
      checkingSession = false;
      loading = false;
      notifyListeners();
      return false;
    }

    if (!silent) {
      loading = true;
      checkingSession = true;
      errorMessage = null;
      notifyListeners();
    }

    try {
      final bytes = await client!.storage
          .from(bucketName)
          .download('manifest.json');
      final decoded = jsonDecode(utf8.decode(bytes));
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('The photo manifest is not a JSON object.');
      }

      final version = decoded['version'];
      if (version != null && version != 1) {
        throw FormatException('Unsupported photo manifest version: $version');
      }

      final gardenRaw = decoded['garden'];
      final treehouseRaw = decoded['treehouse'];
      final playlistRaw = decoded['playlist'];

      // Sign every photo and song path in one request.
      final paths = <String>{
        ..._validPaths(gardenRaw, AppContent.gardenMemories.length, 'garden'),
        ..._validPaths(
          treehouseRaw,
          AppContent.treehouseMemories.length,
          'treehouse',
        ),
        ..._playlistPaths(playlistRaw),
      }.toList();
      final signedUrls = await _signPaths(paths);

      gardenMemories = _buildMemories(
        gardenRaw,
        AppContent.gardenMemories,
        'garden',
        signedUrls,
      );
      treehouseMemories = _buildMemories(
        treehouseRaw,
        AppContent.treehouseMemories,
        'treehouse',
        signedUrls,
      );
      playlist = _buildPlaylist(playlistRaw, signedUrls);

      connected = true;
      loading = false;
      checkingSession = false;
      _manifestLoadedAt = DateTime.now();
      notifyListeners();
      final photosToPrefetch = <String, String>{};
      for (final memory in [...gardenMemories, ...treehouseMemories]) {
        final key = memory.photoCacheKey;
        final url = memory.photoUrl;
        if (key != null && url != null) photosToPrefetch[key] = url;
      }
      PhotoCache.instance.prefetch(photosToPrefetch);
      return true;
    } catch (error) {
      loading = false;
      checkingSession = false;
      if (!silent) {
        connected = false;
        errorMessage = _friendlyError(error);
      }
      notifyListeners();
      return false;
    }
  }

  List<String> _validPaths(dynamic rawItems, int count, String collection) {
    if (rawItems is! List) return const [];

    final paths = <String>[];
    for (var index = 0; index < count && index < rawItems.length; index++) {
      final raw = rawItems[index];
      if (raw is! Map) continue;
      final rawPath = raw['path'];
      if (rawPath is! String) continue;
      final path = rawPath.trim();
      if (_isSafePhotoPath(path, collection)) paths.add(path);
    }
    return paths;
  }

  Future<Map<String, String>> _signPaths(List<String> paths) async {
    if (paths.isEmpty) return const {};

    try {
      final results = await client!.storage
          .from(bucketName)
          .createSignedUrlsResult(paths, signedUrlLifetimeSeconds);
      final urls = <String, String>{};
      for (final result in results) {
        if (result is SignedUrlSuccess) {
          urls[result.path] = result.signedUrl;
        }
      }
      return urls;
    } catch (_) {
      // A missing or corrupt photo must not block the other memories.
      return const {};
    }
  }

  List<MemoryItem> _buildMemories(
    dynamic rawItems,
    List<MemoryItem> fallback,
    String collection,
    Map<String, String> signedUrls,
  ) {
    return List.generate(fallback.length, (index) {
      final raw =
          rawItems is List && index < rawItems.length ? rawItems[index] : null;
      if (raw is! Map) return fallback[index];

      final rawMessage = raw['message'];
      final message = rawMessage is String && rawMessage.trim().isNotEmpty
          ? rawMessage.trim()
          : fallback[index].message;
      final rawPath = raw['path'];
      final path = rawPath is String ? rawPath.trim() : null;
      final signedUrl = path != null && _isSafePhotoPath(path, collection)
          ? signedUrls[path]
          : null;

      return MemoryItem(
        message: message,
        photoAsset: fallback[index].photoAsset,
        photoUrl: signedUrl,
        photoCacheKey: path,
      );
    });
  }


  bool _isSafePhotoPath(String path, String collection) {
    if (path.startsWith('/') ||
        path.contains('..') ||
        path.contains('\\') ||
        path.contains('?') ||
        path.contains('#')) {
      return false;
    }

    final segments = path.split('/');
    if (segments.length != 3 ||
        segments[0] != 'photos' ||
        segments[1] != collection ||
        segments[2].isEmpty) {
      return false;
    }

    final extension = segments[2].split('.').last.toLowerCase();
    return const {'jpg', 'jpeg', 'png', 'webp'}.contains(extension);
  }

  /// Song and cover files live directly inside the `songs/` folder.
  bool _isSafeSongPath(String path) => _isSafeSongsFile(
        path,
        const {'mp3', 'wav', 'm4a', 'aac', 'ogg'},
      );

  bool _isSafeCoverPath(String path) => _isSafeSongsFile(
        path,
        const {'jpg', 'jpeg', 'png', 'webp'},
      );

  bool _isSafeSongsFile(String path, Set<String> extensions) {
    if (path.startsWith('/') ||
        path.contains('..') ||
        path.contains('\\') ||
        path.contains('?') ||
        path.contains('#')) {
      return false;
    }

    final segments = path.split('/');
    if (segments.length != 2 || segments[0] != 'songs' || segments[1].isEmpty) {
      return false;
    }

    final extension = segments[1].split('.').last.toLowerCase();
    return extensions.contains(extension);
  }

  List<String> _playlistPaths(dynamic rawItems) {
    if (rawItems is! List) return const [];

    final paths = <String>[];
    for (final raw in rawItems) {
      if (raw is! Map) continue;
      final rawPath = raw['path'];
      if (rawPath is String) {
        final path = rawPath.trim();
        if (_isSafeSongPath(path)) paths.add(path);
      }
      final rawCover = raw['cover'];
      if (rawCover is String) {
        final cover = rawCover.trim();
        if (cover.isNotEmpty && _isSafeCoverPath(cover)) paths.add(cover);
      }
    }
    return paths;
  }

  List<PlaylistTrack> _buildPlaylist(
    dynamic rawItems,
    Map<String, String> signedUrls,
  ) {
    if (rawItems is! List) return const [];

    final tracks = <PlaylistTrack>[];
    for (final raw in rawItems) {
      if (raw is! Map) continue;
      final rawPath = raw['path'];
      if (rawPath is! String) continue;
      final path = rawPath.trim();
      final audioUrl = _isSafeSongPath(path) ? signedUrls[path] : null;
      if (audioUrl == null) continue;

      final rawTitle = raw['title'];
      final title = rawTitle is String && rawTitle.trim().isNotEmpty
          ? rawTitle.trim()
          : path.split('/').last;
      final rawArtist = raw['artist'];
      final artist = rawArtist is String && rawArtist.trim().isNotEmpty
          ? rawArtist.trim()
          : 'unknown';

      String? coverUrl;
      final rawCover = raw['cover'];
      if (rawCover is String) {
        final cover = rawCover.trim();
        if (cover.isNotEmpty && _isSafeCoverPath(cover)) {
          coverUrl = signedUrls[cover];
        }
      }

      Duration? duration;
      final rawDuration = raw['duration'];
      if (rawDuration is num && rawDuration > 0) {
        duration = Duration(seconds: rawDuration.round());
      }

      tracks.add(PlaylistTrack(
        title: title,
        artist: artist,
        audioUrl: audioUrl,
        coverUrl: coverUrl,
        duration: duration,
      ));
    }
    return tracks;
  }

  String _friendlyError(Object error) {
    if (error is AuthException) return error.message;
    if (error is StorageException) return error.message;
    return error.toString().replaceFirst('Exception: ', '');
  }

  void continueWithoutCloud() {
    connected = false;
    bypassed = true;
    gardenMemories = AppContent.gardenMemories;
    treehouseMemories = AppContent.treehouseMemories;
    playlist = AppContent.finalePlaylist;
    notifyListeners();
  }

  void reopenGate() {
    if (!remoteEnabled || connected) return;
    bypassed = false;
    errorMessage = null;
    notifyListeners();
  }
}
