# Her Little World — private Supabase photo storage

The app keeps music bundled locally. Supabase Storage is used only for the 11 photo memories and `manifest.json`.

## 1. Choose the correct Supabase project and bucket

Use the existing `little-world` Supabase project and its existing bucket named `gggg`. Do not create another bucket. The Flutter app is configured to read from `gggg`.

The current `gggg` bucket is **Public**. The app signs in as the recipient and requests short-lived signed image URLs, but a public bucket's objects can also be fetched by anyone who obtains their public URLs. If these photos should be private, change the bucket to Private and apply the authenticated SELECT policy in `storage_setup.sql` (review it first; it targets `gggg`).

## 2. Required bucket layout

Upload these objects to the existing `gggg` bucket:

```text
manifest.json
photos/
  garden/
    garden_01.webp
    garden_02.webp
    garden_03.webp
    garden_04.webp
    garden_05.webp
    garden_06.webp
  treehouse/
    treehouse_01.webp
    treehouse_02.webp
    treehouse_03.webp
    treehouse_04.webp
    treehouse_05.webp
```

Use JPEG, PNG or WebP. Keep each image below 10 MB; around 150–400 KB is a good target for quick loading.

## 3. Manifest

Copy `manifest.example.json` to `manifest.json`, then upload `manifest.json` to the bucket root.

Each array entry maps by index to the corresponding memory in the app. The `path` must stay inside its own collection folder. A blank `message` uses the app's fallback caption from `lib/content.dart`; a non-empty message overrides it.

Do not rename the expected object paths unless you also update the manifest.

## 4. Storage access policy

If the bucket is private, authenticated users need a SELECT policy on `storage.objects` scoped to `gggg`. The app does not upload, update or delete objects. The bucket is currently public; the login screen gates the app UI but does not make public Storage objects private.

The SQL in `storage_setup.sql` is optional hardening for the existing `gggg` bucket: it makes the bucket private and adds the authenticated read policy. Review it before running. Do not run it if you intend to keep the bucket public.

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

To show photos, the authenticated user, bucket policy, `manifest.json` and all referenced image objects must exist in the bucket. If cloud photos are unavailable, the app falls back to local captions and placeholders.

## 6. Refresh and offline behavior

The app creates 24-hour signed URLs and refreshes the manifest after approximately 23 hours when it resumes. If an individual photo is missing or cannot be signed, that memory still loads with its caption and local placeholder instead of blocking the entire collection.

Music is always bundled in the APK and does not depend on Supabase.
