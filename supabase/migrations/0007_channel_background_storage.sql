-- Public image storage for premium channel backgrounds.
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('yalla-channel-backgrounds','yalla-channel-backgrounds',true,5242880,array['image/jpeg','image/png','image/webp'])
on conflict(id) do nothing;
create policy "users upload own channel backgrounds" on storage.objects
for insert to authenticated with check (
 bucket_id='yalla-channel-backgrounds' and (storage.foldername(name))[1]=auth.uid()::text
);
create policy "public read channel backgrounds" on storage.objects
for select using(bucket_id='yalla-channel-backgrounds');
