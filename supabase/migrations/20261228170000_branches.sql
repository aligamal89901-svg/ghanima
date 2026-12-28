-- Backup first: schema backup_20261228 contains a copy of every public table.
create table if not exists public.branches (id integer primary key, name text not null, logo_url text, address text, phone text, is_active boolean not null default true, created_at timestamptz not null default now());
insert into public.branches(id,name) values (1,'غنيمة'),(2,'الفرع الثاني (اسم مؤقت)') on conflict (id) do nothing;
-- branch_id: 1 = غنيمة (existing data), 2 = second branch, 0 = both branches (products/offers/drivers)
alter table public.products add column if not exists branch_id integer not null default 1;
alter table public.orders add column if not exists branch_id integer not null default 1;
alter table public.offers add column if not exists branch_id integer not null default 1;
alter table public.drivers add column if not exists branch_id integer not null default 1;
alter table public.store_settings add column if not exists branch_id integer not null default 1;
insert into public.store_settings select x.* from public.store_settings s cross join lateral jsonb_populate_record(null::public.store_settings, to_jsonb(s) || jsonb_build_object('id','store_branch_2','branch_id',2,'store_name','الفرع الثاني (اسم مؤقت)')) x where s.id='store' on conflict (id) do nothing;
create index if not exists idx_products_branch on public.products(branch_id);
create index if not exists idx_orders_branch on public.orders(branch_id);
create index if not exists idx_offers_branch on public.offers(branch_id);
create index if not exists idx_drivers_branch on public.drivers(branch_id);
create index if not exists idx_store_settings_branch on public.store_settings(branch_id);
alter table public.branches enable row level security;
drop policy if exists branches_read on public.branches;
drop policy if exists branches_write on public.branches;
create policy branches_read on public.branches for select using (true);
create policy branches_write on public.branches for all using (true) with check (true);
grant select,insert,update,delete on public.branches to anon, authenticated, service_role;
