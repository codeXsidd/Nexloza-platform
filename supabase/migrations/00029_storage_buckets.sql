-- Storage buckets for avatars, project images, and firmware binaries

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('avatars', 'avatars', true, 2097152, array['image/jpeg', 'image/png', 'image/webp']),
  ('project-images', 'project-images', true, 5242880, array['image/jpeg', 'image/png', 'image/webp', 'image/svg+xml']),
  ('firmware', 'firmware', false, 52428800, array['application/octet-stream', 'application/zip'])
on conflict (id) do nothing;

-- RLS policies for storage objects

-- Avatars: users can read all, upload/update/delete own
create policy "Avatar images are publicly accessible"
  on storage.objects for select
  using (bucket_id = 'avatars');

create policy "Users can upload their own avatar"
  on storage.objects for insert
  with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);

create policy "Users can update their own avatar"
  on storage.objects for update
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);

create policy "Users can delete their own avatar"
  on storage.objects for delete
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);

-- Project images: project members can read, admins can manage
create policy "Project images are publicly accessible"
  on storage.objects for select
  using (bucket_id = 'project-images');

create policy "Project members can upload project images"
  on storage.objects for insert
  with check (
    bucket_id = 'project-images'
    and exists (
      select 1 from public.project_members
      where project_id = ((storage.foldername(name))[1])::uuid
        and user_id = auth.uid()
    )
  );

create policy "Project members can delete project images"
  on storage.objects for delete
  using (
    bucket_id = 'project-images'
    and exists (
      select 1 from public.project_members
      where project_id = ((storage.foldername(name))[1])::uuid
        and user_id = auth.uid()
        and role in ('owner', 'admin')
    )
  );

-- Firmware: project members can read, admins can upload
create policy "Project members can download firmware"
  on storage.objects for select
  using (
    bucket_id = 'firmware'
    and exists (
      select 1 from public.project_members
      where project_id = ((storage.foldername(name))[1])::uuid
        and user_id = auth.uid()
    )
  );

create policy "Project admins can upload firmware"
  on storage.objects for insert
  with check (
    bucket_id = 'firmware'
    and exists (
      select 1 from public.project_members
      where project_id = ((storage.foldername(name))[1])::uuid
        and user_id = auth.uid()
        and role in ('owner', 'admin')
    )
  );

create policy "Project admins can delete firmware"
  on storage.objects for delete
  using (
    bucket_id = 'firmware'
    and exists (
      select 1 from public.project_members
      where project_id = ((storage.foldername(name))[1])::uuid
        and user_id = auth.uid()
        and role in ('owner', 'admin')
    )
  );
