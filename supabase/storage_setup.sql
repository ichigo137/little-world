-- Optional hardening for the existing `gggg` bucket.
-- Review before running: this makes `gggg` PRIVATE and grants authenticated SELECT only.
-- Do not run if you intend to keep the bucket public.
-- Uploads are performed by the project owner in the Supabase Dashboard.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'gggg',
  'gggg',
  false,
  10485760,
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do update
set public = false,
    file_size_limit = 10485760,
    allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "Authenticated users can read Her Little World photos"
on storage.objects;

create policy "Authenticated users can read Her Little World photos"
on storage.objects
for select
to authenticated
using (bucket_id = 'gggg');
