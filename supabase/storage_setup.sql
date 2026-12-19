-- Optional hardening for the existing `gggg` bucket.
-- Review before running: this makes `gggg` PRIVATE and grants authenticated SELECT only.
-- Do not run if you intend to keep the bucket public.
-- Uploads are performed by the project owner in the Supabase Dashboard.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'gggg',
  'gggg',
  false,
  26214400,
  array[
    'application/json',
    'image/jpeg', 'image/png', 'image/webp',
    'audio/mpeg', 'audio/wav', 'audio/x-wav', 'audio/mp4', 'audio/aac', 'audio/ogg'
  ]
)
on conflict (id) do update
set public = false,
    file_size_limit = 26214400,
    allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "Authenticated users can read Her Little World photos"
on storage.objects;

create policy "Authenticated users can read Her Little World photos"
on storage.objects
for select
to authenticated
using (bucket_id = 'gggg');
