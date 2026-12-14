-- Reader profile avatars.
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('yalla-avatars','yalla-avatars',true,3145728,array['image/jpeg','image/png','image/webp'])
on conflict(id) do nothing;
create policy "users upload own avatar" on storage.objects
for insert to authenticated with check(bucket_id='yalla-avatars' and (storage.foldername(name))[1]=auth.uid()::text);
create policy "users update own avatar" on storage.objects
for update to authenticated using(bucket_id='yalla-avatars' and (storage.foldername(name))[1]=auth.uid()::text)
with check(bucket_id='yalla-avatars' and (storage.foldername(name))[1]=auth.uid()::text);
create policy "public read avatars" on storage.objects
for select using(bucket_id='yalla-avatars');
