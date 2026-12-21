/// A single memory: a short message with an optional photo.
class MemoryItem {
  final String message;
  final String? photoAsset;
  final String? photoUrl;
  final String? photoCacheKey;
  final Map<String, String> photoHeaders;
  const MemoryItem({
    required this.message,
    this.photoAsset,
    this.photoUrl,
    this.photoCacheKey,
    this.photoHeaders = const {},
  });
}

/// One song in the in-app playlist. Songs stream from the web
/// (Supabase Storage). No audio files are bundled in the app.
class PlaylistTrack {
  final String title;
  final String artist;
  final String audioUrl;
  final String? coverUrl;
  final Duration? duration;
  const PlaylistTrack({
    required this.title,
    required this.artist,
    required this.audioUrl,
    this.coverUrl,
    this.duration,
  });
}

/// ============================================================
///   EDIT ME — this is the ONLY file you need to touch to make
///   the app yours. Change the text here. Photos are not bundled
///   in the app: Garden and Treehouse photos come from Supabase
///   Storage (see supabase/README.md).
/// ============================================================
class AppContent {
  // Shown on the very first screen and on the finale card.
  static const String herName = 'MISHTU';

  // Small line under her name on the gift screen.
  static const String heroTagline = 'a tiny world I built, just for you';

  // ---------------- THE GARDEN ----------------
  // 5-6 short, punchy memories. Tapping a flower blooms it and
  // shows one of these. Photos are optional here — text hits fine.
  static const List<MemoryItem> gardenMemories = [
    MemoryItem(
        message:
            'CHOKH BONDHO HEHEHEHEHEHEHEHE 🫠🫠🫠🫠🫠🫠',
        photoAsset: null),
    MemoryItem(
        message:
            'DEKHCHE DEKHO 👀',
        photoAsset: null),
    MemoryItem(
        message: 'MODEL RA SOB FAIL 👀👀',
        photoAsset: null),
    MemoryItem(
        message: 'DANT E POKA 😶‍🌫️😶‍🌫️😶‍🌫️😶‍🌫️',
        photoAsset: null),
    MemoryItem(
        message: 'ICE CREAM TA SESH HOWAR POR "TOR JONNO AMAR GOLA BYATHA HYECHE"',
        photoAsset: null),
    MemoryItem(
        message: 'FOOD EATING FOOD👀👀👀👀👀👀👀', photoAsset: null),
  ];

  // ---------------- THE TREEHOUSE ----------------
  // 4-5 windows, each meant to hold a real photo + caption.
  // Replace photoAsset: null with the path once you've added images.
  static const List<MemoryItem> treehouseMemories = [
    MemoryItem(
      message: 'WE DO LOKE CUTE "TOGETHER" 👀👀👀👀',
      photoAsset: null,
    ),
    MemoryItem(
      message: 'MONE HOCHCHE "GHUSI MERE NAAK FATIYE DEBO" BOLCHIS 😅😅😅',
      photoAsset: null,
    ),
    MemoryItem(
      message: 'UFF KI LAGCHE 🔥🔥🔥🔥🔥🔥🔥🔥🔥',
      photoAsset: null,
    ),
    MemoryItem(
      message: 'HMMMM I AM LOOKING CUTE BUT WITHOUT YOU IN THE PIC IT WOULD NOT HAVE BEEN POSSIBLE',
      photoAsset: null,
    ),
    MemoryItem(
      message: 'UFF KI LAGCHE PART 2 🔥🔥🔥🔥🔥🔥🔥🔥🔥',
      photoAsset: null,
    ),
  ];

  // ---------------- STARRY HILL ----------------
  // One longer message, revealed after she connects every star
  // into a heart and a shooting star crosses the sky.
  static const String constellationMessage =
      'Every star up there is a reason I\'m glad you exist. '
      'I could map out a hundred more skies and still not run out.';

  // ---------------- THE SECRET LINK ----------------
  // A live site hidden inside the QR code on the final screen.
  // Point it at whatever surprise lives online for her.
  static const String secretLinkUrl =
      'https://secret-site-for-birt.onrender.com';

  // ---------------- THE PLAYLIST ----------------
  // Songs for the Spotify-style player on the finale screen.
  // Songs are not bundled in the app. Upload your MP3/WAV files to
  // the `songs/` folder of the `gggg` bucket in Supabase Storage and
  // list them in `manifest.json` (see supabase/README.md).
  // This list is only a fallback used when the cloud list is empty.
  static const List<PlaylistTrack> finalePlaylist = [
    PlaylistTrack(title: 'FALLING IN LOVE', artist: 'ELVIS PRISLEY', audioUrl: 'https://jpcwodibcjjfdfaqfrbo.supabase.co/storage/v1/object/sign/gggg/songs/CAN' 'T%20HELP%20FALLING%20IN%20LOVE.mp3?token=eyJraWQiOiI2ZDBlMzk5NC0xNzVjLTQzNDUtYmJhNy0wOGI4MjMxYWY2ZTAiLCJhbGciOiJFUzI1NiJ9.eyJ1cmwiOiJnZ2dnL3NvbmdzL0NBTidUIEhFTFAgRkFMTElORyBJTiBMT1ZFLm1wMyIsInNjb3BlIjoiZG93bmxvYWQiLCJpYXQiOjE3OTc2NjA4MTEsImV4cCI6MzM3NDQ2MDgxMX0.GJnBfJRghE0KgmXLVGDugvNjGVK2WaAFoh659WJf8HhcEzaUjk8cbGPcfCuv64lK8_VmZLHUJWtZ5NWgesZlvA')
  ];

  // ---------------- THE SURPRISE VIDEO ----------------
  // After she blows out the candle, a message screen shows, then this
  // video plays, then the finale (QR code, playlist, replay) opens.
  static const String surpriseMessage =
      'someone special has come to say happy birthday to you';

  static const String surpriseVideoAsset =
      'assets/video/birthday_surprise.mp4';

  // ---------------- THE FINALE ----------------
  static const String finaleTitle = 'Happy Birthday';

  static const String finaleMessage =
      'Happy birthday to the person who makes ordinary days feel like '
      'plot twists in the best way. I hope this year hands you everything '
      'you deserve, and then a little more, just because.\n\n'
      'I love you. Now go eat some real cake.';
}
