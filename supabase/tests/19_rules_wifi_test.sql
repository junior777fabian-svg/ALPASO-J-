-- Reglas del hostal y filtro de Wifi (parte 8E).
begin;
select plan(6);

insert into auth.users (id, email) values
  ('11111111-8e00-0000-0000-000000000001', 'ana8e@example.test'),
  ('11111111-8e00-0000-0000-000000000002', 'luis8e@example.test');

insert into public.lodgings (id, name, district_id, address, latitude, longitude,
                             cleaning_minutes, status, created_by, has_wifi)
values ('aaaaaaaa-8e00-0000-0000-000000000001', 'Con Wifi 8E', 21, 'Av. Larco 1', -12.4001, -76.9001, 0,
        'published', '11111111-8e00-0000-0000-000000000001', true),
       ('aaaaaaaa-8e00-0000-0000-000000000002', 'Sin Wifi 8E', 21, 'Av. Larco 2', -12.4002, -76.9002, 0,
        'published', '11111111-8e00-0000-0000-000000000001', false);
insert into public.lodging_members (lodging_id, user_id, role)
select id, '11111111-8e00-0000-0000-000000000001', 'owner' from public.lodgings where name like '%Wifi 8E';
insert into public.room_types (id, lodging_id, name)
select ('bbbbbbbb-8e00-0000-0000-00000000000' || right(id::text, 1))::uuid, id, 'Simple'
  from public.lodgings where name like '%Wifi 8E';
insert into public.rates (room_type_id, lodging_id, block_hours, price_cents)
select t.id, t.lodging_id, 4, 3000 from public.room_types t where t.id::text like 'bbbbbbbb-8e00-%';
insert into public.rooms (lodging_id, room_type_id, label)
select t.lodging_id, t.id, '101' from public.room_types t where t.id::text like 'bbbbbbbb-8e00-%';

create function pg_temp.names(p_wifi boolean) returns text[] language sql as $$
  select array_agg(name order by name) from public.search_lodgings(
    -12.4, -76.9, now() + interval '1 hour', 4, 2000, null, null, false, false, p_wifi);
$$;

set local role anon;
select is(pg_temp.names(false), array['Con Wifi 8E', 'Sin Wifi 8E'], 'sin filtro salen los dos');
select is(pg_temp.names(true), array['Con Wifi 8E'], 'con el filtro de Wifi, solo el que tiene');
reset role;

select set_config('request.jwt.claims', '{"sub":"11111111-8e00-0000-0000-000000000001","role":"authenticated"}', true);
set local role authenticated;
select lives_ok($$ update public.lodgings set house_rules = 'Solo mayores de 18. Lleva tu DNI.'
                    where id = 'aaaaaaaa-8e00-0000-0000-000000000001' $$,
  'la dueña escribe las reglas de su hostal');
select throws_ok($$ update public.lodgings set house_rules = repeat('x', 601)
                     where id = 'aaaaaaaa-8e00-0000-0000-000000000001' $$,
  '23514', null, 'hasta 600 caracteres');
reset role;

select set_config('request.jwt.claims', '{"sub":"11111111-8e00-0000-0000-000000000002","role":"authenticated"}', true);
set local role authenticated;
update public.lodgings set house_rules = 'intruso' where id = 'aaaaaaaa-8e00-0000-0000-000000000001';
select is((select house_rules from public.lodgings where id = 'aaaaaaaa-8e00-0000-0000-000000000001'),
  'Solo mayores de 18. Lleva tu DNI.', 'otra cuenta no las cambia, y cualquiera las lee');
reset role;
set local role anon;
select is((select house_rules from public.lodgings where id = 'aaaaaaaa-8e00-0000-0000-000000000001'),
  'Solo mayores de 18. Lleva tu DNI.', 'sin cuenta también se leen (hostal publicado)');
reset role;

select * from finish();
rollback;
