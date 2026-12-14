-- Publisher-side review for manual purchase requests.
drop policy if exists "buyers view own purchase requests" on public.book_purchase_requests;
create policy "buyers and publishers view purchase requests" on public.book_purchase_requests
for select to authenticated using (
 auth.uid()=buyer_id or exists(
  select 1 from public.books b where b.id=book_id and b.publisher_id=auth.uid()
 )
);
create policy "publishers review purchase requests" on public.book_purchase_requests
for update to authenticated using (
 exists(select 1 from public.books b where b.id=book_id and b.publisher_id=auth.uid())
) with check (
 exists(select 1 from public.books b where b.id=book_id and b.publisher_id=auth.uid())
);
