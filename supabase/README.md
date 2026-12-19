# Her Little World — private Supabase storage

The app bundles no photos and no songs. Supabase Storage (`gggg` bucket) holds the 11 photo memories, the song files, the playlist and `manifest.json`. This keeps the APK small.

## 1. Choose the correct Supabase project and bucket

Use the existing `little-world` Supabase project and its existing bucket named `gggg`. Do not create another bucket. The Flutter app is configured to read from `gggg`.

The current `gggg` bucket is **Public**. The app signs in as the recipient and requests short-lived signed URLs, but a public bucket's objects can also be fetched by anyone who obtains their public URLs. If these files should be private, change the bucket to Private and apply the authenticated SELECT policy in `storage_setup.sql` (review it first; it targets `gggg`).

## 2. Required bucket layout

Upload these objects to the existing `gggg` bucket:

```text
manifest.json
photos/
  garden/
    garden_01.jpg
    garden_02.jpg
    garden_03.jpg
    garden_04.jpg
    garden_05.jpg
    garden_06.jpg
  treehouse/
    treehouse_01.jpg
    treehouse_02.jpg
    treehouse_03.jpg
    treehouse_04.jpg
    treehouse_05.jpg
songs/
  your_song.mp3
  your_song.jpg        (optional cover art)
```

Photos: use JPEG, PNG or WebP. Keep each image below 10 MB; around 150–400 KB is a good target for quick loading.

Songs: use MP3, WAV, M4A, AAC or OGG. Keep each song below 25 MB. Cover art (JPEG, PNG or WebP) is optional and goes in the same `songs/` folder. Use simple lowercase names with no spaces.

The bucket must allow JSON and audio files, or Supabase rejects `manifest.json` and songs. In the Supabase Dashboard, open Storage > `gggg` > bucket settings and either clear the **Allowed MIME types** restriction or add `application/json` and the audio types (`audio/mpeg`, `audio/wav`, `audio/x-wav`, `audio/mp4`, `audio/aac`, `audio/ogg`).

## 3. Manifest

Copy `manifest.example.json` to `manifest.json`, then upload `manifest.json` to the bucket root.

Each photo array entry maps by index to the corresponding memory in the app. The `path` must stay inside its own collection folder. A blank `message` uses the app's fallback caption from `lib/content.dart`; a non-empty message overrides it.

The `playlist` array lists the songs for the in-app player. The app streams each song from its signed URL. Each entry has:

- `title` — song name.
- `artist` — artist name.
- `path` — song file, for example `songs/your_song.mp3`.
- `cover` — optional cover image, for example `songs/your_song.jpg`.
- `duration` — optional length in seconds.

The order in `playlist` is the order in the app. A song with a missing file is skipped. You can add songs later by uploading the files and editing `manifest.json`; no app rebuild is needed.

Do not rename the expected photo paths unless you also update the manifest.

## 4. Storage access policy

If the bucket is private, authenticated users need a SELECT policy on `storage.objects` scoped to `gggg`. The app does not upload, update or delete objects. The bucket is currently public; the login screen gates the app UI but does not make public Storage objects private.

The SQL in `storage_setup.sql` is optional hardening for the existing `gggg` bucket: it makes the bucket private, allows image and audio file types up to 25 MB, and adds the authenticated read policy. Review it before running. Do not run it if you intend to keep the bucket public.

Disable public sign-ups in Supabase Auth and create the recipient's email/password user manually in Authentication > Users. Do not put a service-role key or secret key in the Flutter app.

## 5. Flutter configuration

The project URL and **publishable** key are the default values in `lib/services/media_catalog.dart`. A normal run or build uses Supabase without extra flags:

```powershell
flutter pub get
flutter run
```

Build:

```powershell
flutter build apk --release
```

To point at a different project, change the defaults in `media_catalog.dart` or pass `--dart-define-from-file=supabase/local.config.json` with your own values (copy `local.config.example.json` to `local.config.json`). That file is ignored by Git. Never put a secret or service-role key in the app.

To show photos or songs, the authenticated user, bucket policy, `manifest.json` and all referenced objects must exist in the bucket. If cloud photos are unavailable, the app falls back to local captions and placeholders. If the playlist is unavailable, the player shows a short empty note.

## 6. Refresh and offline behavior

The app creates 24-hour signed URLs and refreshes the manifest after approximately 23 hours when it resumes. If an individual photo is missing or cannot be signed, that memory still loads with its caption and local placeholder instead of blocking the entire collection. If a song is missing or cannot be signed, that song is left out of the playlist.

Songs need internet to play. The app has no bundled songs.
