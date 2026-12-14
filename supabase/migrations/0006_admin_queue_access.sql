-- Admin read access for moderation queues.
create policy "admins read all books" on public.books
for select to authenticated using(public.yalla_is_admin());
create policy "admins read publisher applications" on public.publisher_profiles
for select to authenticated using(public.yalla_is_admin());
create policy "admins read purchase requests" on public.book_purchase_requests
for select to authenticated using(public.yalla_is_admin());
