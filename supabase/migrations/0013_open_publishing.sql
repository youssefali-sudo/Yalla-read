-- Public self-service publishing: no publisher approval queue or admin publishing dashboard.
-- Run after 0012_user_presence.sql.
drop policy if exists "publisher edits own pending books" on public.books;
drop policy if exists "publisher updates own books" on public.books;
create policy "publisher updates own books"
on public.books for update to authenticated
using (auth.uid() = publisher_id)
with check (auth.uid() = publisher_id);

-- All authenticated members can publish their own books directly.
drop policy if exists "publisher creates books" on public.books;
create policy "members publish own books"
on public.books for insert to authenticated
with check (auth.uid() = publisher_id and status = 'published');

-- Ensure the default status matches the open publishing flow.
alter table public.books alter column status set default 'published';
