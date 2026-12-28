-- Offer cards: text OR full image, each offer belongs to exactly one branch.
-- Branch: 1 = Ghanima, 2 = Bahran. Image size: 1200x500 px (2.4:1).
alter table public.offers add column if not exists card_type text not null default 'text';
alter table public.offers add column if not exists image_url text;
alter table public.offers add column if not exists branch_id integer not null default 1;
update public.offers set branch_id = 1 where branch_id is null or branch_id not in (1, 2);
update public.offers set card_type = 'text' where card_type is null or card_type not in ('text', 'image');
alter table public.offers alter column branch_id set default 1;
alter table public.offers alter column branch_id set not null;
alter table public.offers alter column card_type set default 'text';
alter table public.offers alter column card_type set not null;
alter table public.offers drop constraint if exists offers_branch_id_check;
alter table public.offers add constraint offers_branch_id_check check (branch_id in (1, 2));
alter table public.offers drop constraint if exists offers_card_type_check;
alter table public.offers add constraint offers_card_type_check check (card_type in ('text', 'image'));
alter table public.offers drop constraint if exists offers_image_card_requires_image;
alter table public.offers add constraint offers_image_card_requires_image check (card_type <> 'image' or (image_url is not null and btrim(image_url) <> ''));
comment on column public.offers.card_type is 'text = gradient text card, image = full image card';
comment on column public.offers.image_url is 'Offer card image. Required size: 1200x500 px (2.4:1), JPG/PNG/WebP.';
comment on column public.offers.branch_id is '1 = Ghanima, 2 = Bahran. Each offer belongs to exactly one branch.';
create index if not exists offers_branch_idx on public.offers (branch_id);
