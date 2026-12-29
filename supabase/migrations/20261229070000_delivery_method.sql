alter table public.voice_orders add column if not exists delivery_method text;
alter table public.fresh_requests add column if not exists delivery_method text;
