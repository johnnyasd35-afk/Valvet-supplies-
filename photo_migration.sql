create table if not exists public.product_photos(sku text primary key, url text not null check(url like 'https://%'));
alter table public.product_photos enable row level security;
grant select on public.product_photos to anon,authenticated;
grant insert,update,delete on public.product_photos to authenticated;
create policy photo_read on public.product_photos for select using(true);
create policy photo_owner on public.product_photos for all to authenticated using(exists(select 1 from public.owners where id=auth.uid())) with check(exists(select 1 from public.owners where id=auth.uid()));
