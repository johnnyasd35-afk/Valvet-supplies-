create table public.owners(id uuid primary key references auth.users(id));
create table public.orders(id uuid primary key default gen_random_uuid(), customer_id uuid not null references auth.users(id), created_at timestamptz not null default now(), customer jsonb not null, items jsonb not null check(jsonb_typeof(items)='array' and jsonb_array_length(items)>0), status text not null default 'Pending' check(status in ('Pending','Confirmed','Processing','Shipped','Delivered','Cancelled')));
alter table public.owners enable row level security;
alter table public.orders enable row level security;
revoke all on public.owners,public.orders from anon,authenticated;
grant select on public.owners to authenticated;
grant select on public.orders to authenticated;
grant insert(customer_id,customer,items) on public.orders to authenticated;
grant update(status) on public.orders to authenticated;
create policy owner_self on public.owners for select to authenticated using(id=auth.uid());
create policy read_orders on public.orders for select to authenticated using(customer_id=auth.uid() or exists(select 1 from public.owners where id=auth.uid()));
create policy create_orders on public.orders for insert to authenticated with check(customer_id=auth.uid() and status='Pending');
create policy owner_update on public.orders for update to authenticated using(exists(select 1 from public.owners where id=auth.uid())) with check(exists(select 1 from public.owners where id=auth.uid()));
-- After owner signs up, run as project administrator with actual UUID:
-- insert into public.owners(id) values ('OWNER_UUID');
