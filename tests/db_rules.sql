-- Baza qoidalari testi. Hammasi bitta tranzaksiyada va oxirida ROLLBACK: haqiqiy ma'lumot o'zgarmaydi.
-- Natija: har bir tekshiruv uchun ok = true bo'lishi kerak.
begin;
create temp table t_result (n int generated always as identity, name text, ok boolean, note text) on commit drop;
grant all on t_result to anon, authenticated;

insert into auth.users (id, email) values
  ('00000000-0000-4000-8000-00000000000a', 'rider@test.invalid'),
  ('00000000-0000-4000-8000-00000000000b', 'driver@test.invalid'),
  ('00000000-0000-4000-8000-00000000000c', 'other@test.invalid');
insert into public.profiles (id, full_name, role) values
  ('00000000-0000-4000-8000-00000000000a', 'Test Rider', 'other'),
  ('00000000-0000-4000-8000-00000000000b', 'Test Driver', 'taxi'),
  ('00000000-0000-4000-8000-00000000000c', 'Test Other', 'other');

create function pg_temp.act(who text) returns void language plpgsql as $$
begin
  if who = 'anon' then
    perform set_config('request.jwt.claims', '', true); perform set_config('role', 'anon', true);
  else
    perform set_config('request.jwt.claims', json_build_object('sub', '00000000-0000-4000-8000-00000000000' || who, 'role', 'authenticated', 'email', who || '@test.invalid')::text, true);
    perform set_config('role', 'authenticated', true);
  end if;
end $$;
-- want: 'ok' = kamida bitta qator, 'none' = nol qator, 'deny' = xato
create function pg_temp.chk(label text, want text, q text) returns void language plpgsql as $$
declare c int; got text; msg text;
begin
  begin execute q; get diagnostics c = row_count; got := case when c > 0 then 'ok' else 'none' end;
  exception when others then got := 'deny'; msg := sqlerrm; end;
  insert into t_result (name, ok, note) values (label, got = want or (want = 'deny' and got = 'none'), got || coalesce(': ' || msg, ''));
end $$;

-- Haydovchi joylashuvi
select pg_temp.act('b');
select pg_temp.chk('haydovchi liniyaga chiqadi', 'ok', $q$insert into taxi_live (user_id, driver_name, from_place, to_place, lat, lng) values ('00000000-0000-4000-8000-00000000000b','D','A','B',38,67)$q$);
select pg_temp.act('anon');
select pg_temp.chk('liniyadagi haydovchi ko''rinadi', 'ok', $q$select 1 from taxi_live where user_id = '00000000-0000-4000-8000-00000000000b'$q$);
select pg_temp.act('b');
select pg_temp.chk('haydovchi liniyadan chiqadi', 'ok', $q$update taxi_live set is_online = false where user_id = '00000000-0000-4000-8000-00000000000b'$q$);
select pg_temp.act('anon');
select pg_temp.chk('oflayn haydovchi ko''rinmaydi', 'none', $q$select 1 from taxi_live where user_id = '00000000-0000-4000-8000-00000000000b'$q$);
select pg_temp.act('b');
select pg_temp.chk('eski joylashuv (15 daqiqa)', 'ok', $q$update taxi_live set is_online = true, updated_at = now() - interval '15 minutes' where user_id = '00000000-0000-4000-8000-00000000000b'$q$);
select pg_temp.act('anon');
select pg_temp.chk('eskirgan joylashuv ko''rinmaydi', 'none', $q$select 1 from taxi_live where user_id = '00000000-0000-4000-8000-00000000000b'$q$);
select pg_temp.act('c');
select pg_temp.chk('haydovchi bo''lmagan liniyaga chiqa olmaydi', 'deny', $q$insert into taxi_live (user_id, driver_name, from_place, to_place, lat, lng) values ('00000000-0000-4000-8000-00000000000c','D','A','B',38,67)$q$);

-- Buyurtma
select pg_temp.act('a');
select pg_temp.chk('yo''lovchi buyurtma beradi', 'ok', $q$insert into taxi_orders (passenger_id, passenger_name, passenger_phone, from_text, from_lat, from_lng, to_text, price_offer) values ('00000000-0000-4000-8000-00000000000a','R','+998900000001','X',38,67,'Y',10000)$q$);
select pg_temp.chk('yo''lovchi narxni o''zgartira olmaydi', 'deny', $q$update taxi_orders set price_offer = 1 where passenger_id = '00000000-0000-4000-8000-00000000000a'$q$);
select pg_temp.chk('yo''lovchi o''zini haydovchi qila olmaydi', 'deny', $q$update taxi_orders set status = 'accepted', driver_id = '00000000-0000-4000-8000-00000000000a' where passenger_id = '00000000-0000-4000-8000-00000000000a'$q$);
select pg_temp.act('c');
select pg_temp.chk('begona buyurtmani ko''rmaydi', 'none', $q$select 1 from taxi_orders where passenger_id = '00000000-0000-4000-8000-00000000000a'$q$);
select pg_temp.act('b');
select pg_temp.chk('haydovchi qabul paytida narxni o''zgartira olmaydi', 'deny', $q$update taxi_orders set status = 'accepted', driver_id = '00000000-0000-4000-8000-00000000000b', price_offer = 99999 where passenger_id = '00000000-0000-4000-8000-00000000000a'$q$);
select pg_temp.chk('haydovchi qabul qiladi', 'ok', $q$update taxi_orders set status = 'accepted', driver_id = '00000000-0000-4000-8000-00000000000b', driver_name = 'D', accepted_at = now(), updated_at = now() where passenger_id = '00000000-0000-4000-8000-00000000000a' and status = 'new'$q$);
select pg_temp.chk('haydovchi bosqichni sakrab o''tolmaydi', 'deny', $q$update taxi_orders set status = 'done' where driver_id = '00000000-0000-4000-8000-00000000000b'$q$);
select pg_temp.chk('haydovchi yetib keldi', 'ok', $q$update taxi_orders set status = 'arrived', updated_at = now() where driver_id = '00000000-0000-4000-8000-00000000000b'$q$);
select pg_temp.chk('haydovchi safarni yakunlaydi', 'ok', $q$update taxi_orders set status = 'done', updated_at = now() where driver_id = '00000000-0000-4000-8000-00000000000b'$q$);
select pg_temp.act('a');
select pg_temp.chk('tugagan safarni bekor qilib bo''lmaydi', 'deny', $q$update taxi_orders set status = 'cancelled', cancelled_by = 'passenger' where passenger_id = '00000000-0000-4000-8000-00000000000a'$q$);
select pg_temp.chk('ikkinchi buyurtma', 'ok', $q$insert into taxi_orders (passenger_id, passenger_name, passenger_phone, from_text, from_lat, from_lng, to_text) values ('00000000-0000-4000-8000-00000000000a','R','+998900000001','X',38,67,'Z')$q$);
select pg_temp.chk('yo''lovchi bekor qiladi', 'ok', $q$update taxi_orders set status = 'cancelled', cancelled_by = 'passenger', updated_at = now() where to_text = 'Z' and passenger_id = '00000000-0000-4000-8000-00000000000a'$q$);

-- E'lon va sharh
select pg_temp.chk('e''lon yuboriladi', 'ok', $q$insert into listings (kind, category, title, contact_name, phone, extra) values ('ad','Xabar','Test elon','T','+998900000001','{"price":1}')$q$);
select pg_temp.chk('o''zi tasdiqlab yubora olmaydi', 'deny', $q$insert into listings (kind, category, title, contact_name, phone, is_approved) values ('ad','Xabar','Test elon','T','+998900000001', true)$q$);
select pg_temp.chk('haydovchi bo''lmagan taksi e''loni bera olmaydi', 'deny', $q$insert into listings (kind, category, title, contact_name, phone) values ('taxi','X','Test elon','T','+998900000001')$q$);
select pg_temp.chk('javascript: rasm manzili rad etiladi', 'deny', $q$insert into listings (kind, category, title, contact_name, phone, photo_url) values ('ad','X','Test elon','T','+998900000001','javascript:alert(1)')$q$);
select pg_temp.chk('juda katta qo''shimcha rad etiladi', 'deny', $q$insert into listings (kind, category, title, contact_name, phone, extra) values ('ad','X','Test elon','T','+998900000001', jsonb_build_object('a', repeat('x', 9000)))$q$);
select pg_temp.act('c');
select pg_temp.chk('tasdiqlanmagan e''longa sharh yozilmaydi', 'deny', $q$insert into reviews (listing_id, author_name, rating) select max(id) + 0, 'C', 5 from listings where title = 'Test elon'$q$);
reset role;
update public.listings set is_approved = true where title = 'Test elon' and user_id = '00000000-0000-4000-8000-00000000000a';
select pg_temp.act('c');
select pg_temp.chk('tasdiqlangan e''longa sharh yoziladi', 'ok', $q$insert into reviews (listing_id, author_name, rating) select id, 'C', 5 from listings where title = 'Test elon'$q$);
select pg_temp.chk('sharh yangilanadi (upsert)', 'ok', $q$insert into reviews (listing_id, user_id, author_name, rating) select id, '00000000-0000-4000-8000-00000000000c', 'C', 4 from listings where title = 'Test elon' on conflict (listing_id, user_id) do update set listing_id = excluded.listing_id, user_id = excluded.user_id, rating = excluded.rating, author_name = excluded.author_name$q$);
select pg_temp.act('a');
select pg_temp.chk('o''z e''loniga sharh yoza olmaydi', 'deny', $q$insert into reviews (listing_id, author_name, rating) select id, 'A', 5 from listings where title = 'Test elon'$q$);
select pg_temp.chk('20 tagacha e''lon', 'ok', $q$insert into listings (kind, category, title, contact_name, phone) select 'ad','X','Kop elon','T','+998900000001' from generate_series(1, 1)$q$);
reset role;
insert into public.listings (kind, category, title, contact_name, phone, user_id) select 'ad','X','Kop elon','T','+998900000001','00000000-0000-4000-8000-00000000000a' from generate_series(1, 19)
  where set_config('request.jwt.claims', '', true) is not null;
select pg_temp.act('a');
select pg_temp.chk('21-kutilayotgan e''lon rad etiladi', 'deny', $q$insert into listings (kind, category, title, contact_name, phone) values ('ad','X','Kop elon','T','+998900000001')$q$);

-- Rasm ombori
select pg_temp.chk('o''z papkasiga rasm', 'ok', $q$insert into storage.objects (bucket_id, name, owner_id) values ('listing-photos','00000000-0000-4000-8000-00000000000a/t.jpg','00000000-0000-4000-8000-00000000000a')$q$);
select pg_temp.chk('begona papkaga rasm yo''q', 'deny', $q$insert into storage.objects (bucket_id, name, owner_id) values ('listing-photos','00000000-0000-4000-8000-00000000000c/t.jpg','00000000-0000-4000-8000-00000000000a')$q$);

-- Hisobni o'chirish: haydovchi o'chsa, yo'lovchining buyurtmasi qoladi.
select pg_temp.act('b');
select pg_temp.chk('haydovchi hisobini o''chiradi', 'ok', $q$select public.delete_my_account()$q$);
reset role;
select pg_temp.chk('buyurtma qoladi, haydovchi bo''shaydi', 'ok', $q$select 1 from public.taxi_orders where passenger_id = '00000000-0000-4000-8000-00000000000a' and status = 'done' and driver_id is null$q$);

select n, name, ok, note from t_result order by n;
rollback;
