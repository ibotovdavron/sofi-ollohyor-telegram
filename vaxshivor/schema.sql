-- Vaxshivor qishloq portali — Supabase sozlamalari.
-- Supabase → SQL Editor'da bir marta ishga tushiring. Qayta ishga tushirish xavfsiz.

-- 1) Administratorlar.
create table if not exists public.admins (email text primary key);
alter table public.admins enable row level security;
-- O'z emailingizni yozib, quyidagi qatorni ishga tushiring:
-- insert into public.admins (email) values ('SIZNING_EMAIL@example.com') on conflict do nothing;

create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.admins where lower(email) = lower(auth.jwt() ->> 'email'));
$$;

-- 2) Barcha e'lonlar bitta jadvalda (do'kon, usta, taksi, e'lon, ish).
create table if not exists public.listings (
  id bigint generated always as identity primary key,
  kind text not null check (kind in ('shop', 'master', 'taxi', 'ad', 'job')),
  category text not null,
  title text not null check (char_length(title) between 2 and 100),
  description text check (char_length(description) <= 1500),
  extra jsonb not null default '{}'::jsonb,
  contact_name text not null check (char_length(contact_name) <= 80),
  phone text not null check (char_length(phone) between 9 and 20),
  telegram text check (char_length(telegram) <= 40),
  photo_url text,
  user_id uuid default auth.uid() references auth.users (id) on delete cascade,
  is_approved boolean not null default false,
  created_at timestamptz not null default now()
);
alter table public.listings add column if not exists user_id uuid default auth.uid() references auth.users (id) on delete cascade;
create index if not exists listings_kind_idx on public.listings (kind, is_approved, created_at desc);
create index if not exists listings_user_idx on public.listings (user_id);

alter table public.listings enable row level security;

drop policy if exists "read_approved" on public.listings;
create policy "read_approved" on public.listings
  for select to anon, authenticated
  using (is_approved or user_id = auth.uid() or public.is_admin());

-- Google orqali ro'yxatdan o'tgan foydalanuvchi e'lon yuboradi; u tasdiqlanmagan holda tushadi.
drop policy if exists "submit_pending" on public.listings;
create policy "submit_pending" on public.listings
  for insert to authenticated with check (is_approved = false and user_id = auth.uid());

drop policy if exists "admin_update" on public.listings;
create policy "admin_update" on public.listings
  for update to authenticated using (public.is_admin()) with check (public.is_admin());

drop policy if exists "admin_delete" on public.listings;
create policy "admin_delete" on public.listings
  for delete to authenticated using (public.is_admin() or user_id = auth.uid());

-- 3) Rasmlar uchun ombor (3 MB gacha, faqat rasm).
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('listing-photos', 'listing-photos', true, 3145728, array['image/jpeg','image/png','image/webp','image/gif'])
on conflict (id) do nothing;

drop policy if exists "listing_photos_upload" on storage.objects;
create policy "listing_photos_upload" on storage.objects
  for insert to authenticated with check (bucket_id = 'listing-photos');

-- 4) Foydalanuvchi profillari (ro'yxatdan o'tish anketasi).
create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  full_name text not null check (char_length(full_name) between 2 and 80),
  age int check (age between 12 and 100),
  phone text check (char_length(phone) between 9 and 20),
  role text not null check (role in ('taxi', 'trader', 'master', 'farmer', 'other')),
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
alter table public.profiles enable row level security;

-- Profilni faqat egasi va administrator ko'radi.
drop policy if exists "profile_read" on public.profiles;
create policy "profile_read" on public.profiles
  for select to authenticated using (id = auth.uid() or public.is_admin());
drop policy if exists "profile_insert" on public.profiles;
create policy "profile_insert" on public.profiles
  for insert to authenticated with check (id = auth.uid());
drop policy if exists "profile_update" on public.profiles;
create policy "profile_update" on public.profiles
  for update to authenticated using (id = auth.uid()) with check (id = auth.uid());

-- 5) Baho va sharhlar. Har bir foydalanuvchi bitta e'longa bitta baho beradi.
create table if not exists public.reviews (
  id bigint generated always as identity primary key,
  listing_id bigint not null references public.listings (id) on delete cascade,
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  author_name text not null check (char_length(author_name) between 1 and 80),
  rating int not null check (rating between 1 and 5),
  comment text check (char_length(comment) <= 600),
  created_at timestamptz not null default now(),
  unique (listing_id, user_id)
);
create index if not exists reviews_listing_idx on public.reviews (listing_id);
alter table public.reviews enable row level security;

drop policy if exists "reviews_read" on public.reviews;
create policy "reviews_read" on public.reviews
  for select to anon, authenticated using (true);

-- O'z e'loniga baho berib bo'lmaydi.
drop policy if exists "reviews_insert" on public.reviews;
create policy "reviews_insert" on public.reviews
  for insert to authenticated with check (
    user_id = auth.uid()
    and not exists (select 1 from public.listings l where l.id = listing_id and l.user_id = auth.uid())
  );

drop policy if exists "reviews_update" on public.reviews;
create policy "reviews_update" on public.reviews
  for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists "reviews_delete" on public.reviews;
create policy "reviews_delete" on public.reviews
  for delete to authenticated using (user_id = auth.uid() or public.is_admin());

-- 6) Onlayn taksilar: haydovchining joriy yo'nalishi va joylashuvi.
create table if not exists public.taxi_live (
  user_id uuid primary key default auth.uid() references auth.users (id) on delete cascade,
  driver_name text not null check (char_length(driver_name) between 1 and 80),
  phone text check (char_length(phone) <= 20),
  car text check (char_length(car) <= 80),
  plate text check (char_length(plate) <= 15),
  from_place text not null check (char_length(from_place) between 1 and 60),
  to_place text not null check (char_length(to_place) between 1 and 60),
  seats int check (seats between 0 and 20),
  lat double precision not null check (lat between -90 and 90),
  lng double precision not null check (lng between -180 and 180),
  is_online boolean not null default true,
  updated_at timestamptz not null default now()
);
alter table public.taxi_live enable row level security;

drop policy if exists "taxi_live_read" on public.taxi_live;
create policy "taxi_live_read" on public.taxi_live
  for select to anon, authenticated using (true);

-- Faqat "taksi haydovchisi" sifatida ro'yxatdan o'tgan foydalanuvchi o'z joylashuvini yozadi.
drop policy if exists "taxi_live_insert" on public.taxi_live;
create policy "taxi_live_insert" on public.taxi_live
  for insert to authenticated with check (
    user_id = auth.uid()
    and exists (select 1 from public.profiles p where p.id = auth.uid() and p.role = 'taxi')
  );

drop policy if exists "taxi_live_update" on public.taxi_live;
create policy "taxi_live_update" on public.taxi_live
  for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists "taxi_live_delete" on public.taxi_live;
create policy "taxi_live_delete" on public.taxi_live
  for delete to authenticated using (user_id = auth.uid() or public.is_admin());

-- 7) Taksi bo'limi faqat "Taksi haydovchisi" sifatida ro'yxatdan o'tganlar uchun.
-- Haydovchilarning identifikatorlari (shaxsiy ma'lumotsiz) — sayt taksi e'lonlarini shu bo'yicha saralaydi.
create or replace function public.taxi_driver_ids()
returns setof uuid language sql stable security definer set search_path = public as $$
  select id from public.profiles where role = 'taxi';
$$;

-- Taksi e'lonini faqat taksi haydovchisi bera oladi.
drop policy if exists "submit_pending" on public.listings;
create policy "submit_pending" on public.listings
  for insert to authenticated with check (
    is_approved = false
    and user_id = auth.uid()
    and (kind <> 'taxi' or exists (select 1 from public.profiles p where p.id = auth.uid() and p.role = 'taxi'))
  );

-- 8) Taksi buyurtmalari: yo'lovchi chaqiradi, liniyadagi haydovchi qabul qiladi.
create or replace function public.is_taxi_driver()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.profiles where id = auth.uid() and role = 'taxi');
$$;

create table if not exists public.taxi_orders (
  id bigint generated always as identity primary key,
  passenger_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  passenger_name text not null check (char_length(passenger_name) between 1 and 80),
  passenger_phone text not null check (char_length(passenger_phone) between 9 and 20),
  from_text text not null check (char_length(from_text) between 1 and 160),
  from_lat double precision not null check (from_lat between -90 and 90),
  from_lng double precision not null check (from_lng between -180 and 180),
  to_text text not null check (char_length(to_text) between 1 and 160),
  to_lat double precision,
  to_lng double precision,
  seats int not null default 1 check (seats between 1 and 8),
  price_offer int check (price_offer between 0 and 100000000),
  status text not null default 'new' check (status in ('new', 'accepted', 'arrived', 'done', 'cancelled')),
  cancelled_by text check (cancelled_by in ('passenger', 'driver')),
  driver_id uuid references auth.users (id) on delete set null,
  driver_name text,
  driver_phone text,
  driver_car text,
  driver_plate text,
  created_at timestamptz not null default now(),
  accepted_at timestamptz,
  updated_at timestamptz not null default now()
);
create index if not exists taxi_orders_status_idx on public.taxi_orders (status, created_at desc);
alter table public.taxi_orders enable row level security;

-- Buyurtmani yo'lovchining o'zi, uni olgan haydovchi va (yangi bo'lsa) barcha taksi haydovchilari ko'radi.
drop policy if exists "orders_read" on public.taxi_orders;
create policy "orders_read" on public.taxi_orders
  for select to authenticated using (
    passenger_id = auth.uid() or driver_id = auth.uid()
    or (status = 'new' and public.is_taxi_driver()) or public.is_admin()
  );

drop policy if exists "orders_insert" on public.taxi_orders;
create policy "orders_insert" on public.taxi_orders
  for insert to authenticated with check (passenger_id = auth.uid() and status = 'new' and driver_id is null);

-- Yangi buyurtmani haydovchi o'ziga oladi; keyin faqat yo'lovchi va o'sha haydovchi o'zgartiradi.
drop policy if exists "orders_update" on public.taxi_orders;
create policy "orders_update" on public.taxi_orders
  for update to authenticated
  using (passenger_id = auth.uid() or driver_id = auth.uid() or (status = 'new' and public.is_taxi_driver()))
  with check (passenger_id = auth.uid() or driver_id = auth.uid());

-- 9) Shikoyatlar (Google Play talabi: foydalanuvchi kontenti ustidan shikoyat qilish).
create table if not exists public.reports (
  id bigint generated always as identity primary key,
  reporter_id uuid default auth.uid() references auth.users (id) on delete set null,
  target_type text not null check (target_type in ('listing', 'review')),
  target_id text not null check (char_length(target_id) <= 40),
  reason text not null check (char_length(reason) between 2 and 80),
  details text check (char_length(details) <= 500),
  status text not null default 'new' check (status in ('new', 'done')),
  created_at timestamptz not null default now()
);
create index if not exists reports_status_idx on public.reports (status, created_at);
alter table public.reports enable row level security;

drop policy if exists "reports_insert" on public.reports;
create policy "reports_insert" on public.reports
  for insert to authenticated with check (reporter_id = auth.uid() and status = 'new');
drop policy if exists "reports_admin_read" on public.reports;
create policy "reports_admin_read" on public.reports
  for select to authenticated using (public.is_admin());
drop policy if exists "reports_admin_update" on public.reports;
create policy "reports_admin_update" on public.reports
  for update to authenticated using (public.is_admin()) with check (public.is_admin());

-- 10) Hisobni o'chirish (Google Play talabi). Foydalanuvchi faqat o'z hisobini o'chiradi;
-- profil, e'lonlar, sharhlar, taksi joylashuvi va buyurtmalari "on delete cascade" orqali o'chadi.
create or replace function public.delete_my_account()
returns void language plpgsql security definer set search_path = public, auth as $$
begin
  if auth.uid() is null then
    raise exception 'not authenticated';
  end if;
  delete from auth.users where id = auth.uid();
end;
$$;
revoke all on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;

-- =====================================================================
-- 11) Xavfsizlik kuchaytirilishi (supabase/migrations/20261224130000_security_hardening.sql bilan bir xil)
-- =====================================================================
-- Vaxshivor: xavfsizlik va tezlik. Faqat qoida, trigger va indeks qo'shadi — ma'lumot o'chirilmaydi.
-- Qayta ishga tushirish xavfsiz.

-- 1) Haydovchining joylashuvi va telefoni faqat u liniyada turgan paytda ko'rinadi.
-- Ilova birdan yopilib qolsa ham 10 daqiqadan keyin yashirinadi.
drop policy if exists "taxi_live_read" on public.taxi_live;
create policy "taxi_live_read" on public.taxi_live
  for select to anon, authenticated using (
    (is_online and updated_at > now() - interval '10 minutes')
    or user_id = (select auth.uid())
    or (select public.is_admin())
  );
drop policy if exists "taxi_live_insert" on public.taxi_live;
create policy "taxi_live_insert" on public.taxi_live
  for insert to authenticated with check (user_id = (select auth.uid()) and (select public.is_taxi_driver()));
drop policy if exists "taxi_live_update" on public.taxi_live;
create policy "taxi_live_update" on public.taxi_live
  for update to authenticated using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()) and (not is_online or (select public.is_taxi_driver())));
drop policy if exists "taxi_live_delete" on public.taxi_live;
create policy "taxi_live_delete" on public.taxi_live
  for delete to authenticated using (user_id = (select auth.uid()) or (select public.is_admin()));

-- 2) Buyurtma: kim, qachon, nimani o'zgartira olishi serverda tekshiriladi.
create or replace function public.guard_taxi_order()
returns trigger language plpgsql set search_path = public as $$
declare
  uid uuid := auth.uid();
begin
  -- Server xizmati yoki hisob o'chirilganda ishlaydigan "on delete set null".
  if uid is null or pg_trigger_depth() > 1 then
    return new;
  end if;

  if (new.id, new.passenger_id, new.passenger_name, new.passenger_phone, new.from_text, new.from_lat, new.from_lng,
      new.to_text, new.to_lat, new.to_lng, new.seats, new.price_offer, new.created_at)
     is distinct from
     (old.id, old.passenger_id, old.passenger_name, old.passenger_phone, old.from_text, old.from_lat, old.from_lng,
      old.to_text, old.to_lat, old.to_lng, old.seats, old.price_offer, old.created_at) then
    raise exception 'Buyurtma ma''lumotini o''zgartirib bo''lmaydi' using errcode = '42501';
  end if;

  -- Haydovchi yangi buyurtmani o'ziga oladi.
  if old.status = 'new' and new.status = 'accepted' then
    if new.driver_id is distinct from uid or old.passenger_id = uid or not public.is_taxi_driver() then
      raise exception 'Buyurtmani faqat boshqa taksi haydovchisi oladi' using errcode = '42501';
    end if;
    return new;
  end if;

  if (new.driver_id, new.driver_name, new.driver_phone, new.driver_car, new.driver_plate, new.accepted_at)
     is distinct from
     (old.driver_id, old.driver_name, old.driver_phone, old.driver_car, old.driver_plate, old.accepted_at) then
    raise exception 'Haydovchi ma''lumotini o''zgartirib bo''lmaydi' using errcode = '42501';
  end if;

  if old.passenger_id = uid and old.status in ('new', 'accepted', 'arrived')
     and new.status = 'cancelled' and new.cancelled_by = 'passenger' then
    return new;
  end if;
  if old.driver_id = uid and (
       (old.status = 'accepted' and new.status = 'arrived' and new.cancelled_by is null)
    or (old.status = 'arrived' and new.status = 'done' and new.cancelled_by is null)
    or (old.status in ('accepted', 'arrived') and new.status = 'cancelled' and new.cancelled_by = 'driver')) then
    return new;
  end if;
  raise exception 'Buyurtma holatini bunday o''zgartirib bo''lmaydi' using errcode = '42501';
end;
$$;
revoke all on function public.guard_taxi_order() from public, anon, authenticated;
drop trigger if exists guard_taxi_order on public.taxi_orders;
create trigger guard_taxi_order before update on public.taxi_orders
  for each row execute function public.guard_taxi_order();

drop policy if exists "orders_read" on public.taxi_orders;
create policy "orders_read" on public.taxi_orders
  for select to authenticated using (
    passenger_id = (select auth.uid()) or driver_id = (select auth.uid())
    or (status = 'new' and (select public.is_taxi_driver())) or (select public.is_admin())
  );
drop policy if exists "orders_insert" on public.taxi_orders;
create policy "orders_insert" on public.taxi_orders
  for insert to authenticated with check (passenger_id = (select auth.uid()) and status = 'new' and driver_id is null);
drop policy if exists "orders_update" on public.taxi_orders;
create policy "orders_update" on public.taxi_orders
  for update to authenticated
  using (passenger_id = (select auth.uid()) or driver_id = (select auth.uid()) or (status = 'new' and (select public.is_taxi_driver())))
  with check (passenger_id = (select auth.uid()) or driver_id = (select auth.uid()));

-- 3) Bir foydalanuvchi bazani e'lon, buyurtma yoki shikoyat bilan to'ldirib tashlay olmaydi.
create or replace function public.limit_submissions()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  uid uuid := auth.uid();
  n int;
begin
  if uid is null or public.is_admin() then
    return new;
  end if;
  if tg_table_name = 'listings' then
    select count(*) into n from public.listings where user_id = uid and not is_approved;
    if n >= 20 then raise exception 'juda ko‘p e’lon tekshiruvda' using errcode = 'P0001'; end if;
  elsif tg_table_name = 'taxi_orders' then
    select count(*) into n from public.taxi_orders where passenger_id = uid and created_at > now() - interval '10 minutes';
    if n >= 10 then raise exception 'juda ko‘p buyurtma' using errcode = 'P0001'; end if;
  elsif tg_table_name = 'reports' then
    select count(*) into n from public.reports where reporter_id = uid and created_at > now() - interval '1 day';
    if n >= 30 then raise exception 'juda ko‘p shikoyat' using errcode = 'P0001'; end if;
  end if;
  return new;
end;
$$;
revoke all on function public.limit_submissions() from public, anon, authenticated;
drop trigger if exists limit_listings on public.listings;
create trigger limit_listings before insert on public.listings for each row execute function public.limit_submissions();
drop trigger if exists limit_orders on public.taxi_orders;
create trigger limit_orders before insert on public.taxi_orders for each row execute function public.limit_submissions();
drop trigger if exists limit_reports on public.reports;
create trigger limit_reports before insert on public.reports for each row execute function public.limit_submissions();

alter table public.listings drop constraint if exists listings_extra_size;
alter table public.listings add constraint listings_extra_size
  check (jsonb_typeof(extra) = 'object' and char_length(extra::text) <= 4000);
alter table public.listings drop constraint if exists listings_photo_url;
alter table public.listings add constraint listings_photo_url
  check (photo_url is null or (photo_url ~ '^https://' and char_length(photo_url) <= 500));

-- 4) Sharh: faqat tasdiqlangan va birovning e'loniga (tahrirlashda ham).
drop policy if exists "reviews_insert" on public.reviews;
create policy "reviews_insert" on public.reviews
  for insert to authenticated with check (
    user_id = (select auth.uid())
    and exists (select 1 from public.listings l where l.id = listing_id and l.is_approved and l.user_id is distinct from (select auth.uid()))
  );
drop policy if exists "reviews_update" on public.reviews;
create policy "reviews_update" on public.reviews
  for update to authenticated using (user_id = (select auth.uid()))
  with check (
    user_id = (select auth.uid())
    and exists (select 1 from public.listings l where l.id = listing_id and l.is_approved and l.user_id is distinct from (select auth.uid()))
  );
drop policy if exists "reviews_delete" on public.reviews;
create policy "reviews_delete" on public.reviews
  for delete to authenticated using (user_id = (select auth.uid()) or (select public.is_admin()));

-- 5) Rasm faqat o'z papkasiga yuklanadi; egasi va administrator o'chira oladi.
drop policy if exists "listing_photos_upload" on storage.objects;
create policy "listing_photos_upload" on storage.objects
  for insert to authenticated with check (
    bucket_id = 'listing-photos' and (storage.foldername(name))[1] = (select auth.uid())::text
  );
drop policy if exists "listing_photos_own_read" on storage.objects;
create policy "listing_photos_own_read" on storage.objects
  for select to authenticated using (
    bucket_id = 'listing-photos' and (owner_id = (select auth.uid())::text or (select public.is_admin()))
  );
drop policy if exists "listing_photos_delete" on storage.objects;
create policy "listing_photos_delete" on storage.objects
  for delete to authenticated using (
    bucket_id = 'listing-photos' and (owner_id = (select auth.uid())::text or (select public.is_admin()))
  );

-- 6) Qolgan qoidalar: ma'nosi o'zgarmaydi, auth.uid() har qatorda emas, bir marta hisoblanadi.
drop policy if exists "read_approved" on public.listings;
create policy "read_approved" on public.listings
  for select to anon, authenticated
  using (is_approved or user_id = (select auth.uid()) or (select public.is_admin()));
drop policy if exists "submit_pending" on public.listings;
create policy "submit_pending" on public.listings
  for insert to authenticated with check (
    is_approved = false and user_id = (select auth.uid()) and (kind <> 'taxi' or (select public.is_taxi_driver()))
  );
drop policy if exists "admin_update" on public.listings;
create policy "admin_update" on public.listings
  for update to authenticated using ((select public.is_admin())) with check ((select public.is_admin()));
drop policy if exists "admin_delete" on public.listings;
create policy "admin_delete" on public.listings
  for delete to authenticated using ((select public.is_admin()) or user_id = (select auth.uid()));
drop policy if exists "profile_read" on public.profiles;
create policy "profile_read" on public.profiles
  for select to authenticated using (id = (select auth.uid()) or (select public.is_admin()));
drop policy if exists "profile_insert" on public.profiles;
create policy "profile_insert" on public.profiles
  for insert to authenticated with check (id = (select auth.uid()));
drop policy if exists "profile_update" on public.profiles;
create policy "profile_update" on public.profiles
  for update to authenticated using (id = (select auth.uid())) with check (id = (select auth.uid()));
drop policy if exists "reports_insert" on public.reports;
create policy "reports_insert" on public.reports
  for insert to authenticated with check (reporter_id = (select auth.uid()) and status = 'new');

-- 7) Bog'lovchi ustunlar uchun indekslar (hisob o'chirish va "mening buyurtmam" tezlashadi).
create index if not exists reports_reporter_idx on public.reports (reporter_id);
create index if not exists reviews_user_idx on public.reviews (user_id);
create index if not exists taxi_orders_driver_idx on public.taxi_orders (driver_id);
create index if not exists taxi_orders_passenger_idx on public.taxi_orders (passenger_id, created_at desc);

-- 8) Ichki funksiya tashqaridan chaqirilmasin (jadval yaratilganda o'zi ishlaydi).
do $$ begin
  if to_regprocedure('public.rls_auto_enable()') is not null then
    revoke execute on function public.rls_auto_enable() from public, anon, authenticated;
  end if;
end $$;
