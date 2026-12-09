-- Pausar las reservas del hostal y teléfono de recepción (parte 9C).
begin;
select plan(23);

insert into auth.users (id, email) values
  ('11111111-9c00-0000-0000-000000000001', 'duena9c@example.test'),
  ('11111111-9c00-0000-0000-000000000002', 'recepcion9c@example.test'),
  ('11111111-9c00-0000-0000-000000000003', 'cliente9c@example.test'),
  ('11111111-9c00-0000-0000-000000000004', 'otra9c@example.test');

insert into public.lodgings (id, name, district_id, address, latitude, longitude,
                             cleaning_minutes, status, created_by)
values ('aaaaaaaa-9c00-0000-0000-000000000001', 'Hostal Pausa 9C', 21, 'Av. Larco 9', -12.4101, -76.9101, 0,
        'published', '11111111-9c00-0000-0000-000000000001');
insert into public.lodging_members (lodging_id, user_id, role) values
  ('aaaaaaaa-9c00-0000-0000-000000000001', '11111111-9c00-0000-0000-000000000001', 'owner'),
  ('aaaaaaaa-9c00-0000-0000-000000000001', '11111111-9c00-0000-0000-000000000002', 'receptionist');
insert into public.room_types (id, lodging_id, name)
values ('bbbbbbbb-9c00-0000-0000-000000000001', 'aaaaaaaa-9c00-0000-0000-000000000001', 'Simple');
insert into public.rates (room_type_id, lodging_id, block_hours, price_cents)
values ('bbbbbbbb-9c00-0000-0000-000000000001', 'aaaaaaaa-9c00-0000-0000-000000000001', 4, 3000);
insert into public.rooms (id, lodging_id, room_type_id, label)
values ('cccccccc-9c00-0000-0000-000000000001', 'aaaaaaaa-9c00-0000-0000-000000000001',
        'bbbbbbbb-9c00-0000-0000-000000000001', '101');

create function pg_temp.found() returns boolean language sql as $$
  select exists (select 1 from public.search_lodgings(
    -12.41, -76.91, now() + interval '1 hour', 4, 2000)
    where name = 'Hostal Pausa 9C');
$$;
create function pg_temp.offer_free() returns boolean language sql as $$
  select is_available from public.get_lodging_offer(
    'aaaaaaaa-9c00-0000-0000-000000000001', now() + interval '1 hour', 4);
$$;

create function pg_temp.as_user(p_id text) returns void language sql as $$
  select set_config('request.jwt.claims',
    json_build_object('sub', p_id, 'role', 'authenticated')::text, true);
$$;

-- Pausa --------------------------------------------------------------------

set local role anon;
select ok(pg_temp.found(), 'abierto, el hostal sale en la búsqueda');
reset role;

select pg_temp.as_user('11111111-9c00-0000-0000-000000000004');
set local role authenticated;
select throws_ok($$ select public.host_pause_bookings('aaaaaaaa-9c00-0000-0000-000000000001', 60) $$,
  '42501', null, 'otra cuenta no puede pausarlo');
reset role;

select pg_temp.as_user('11111111-9c00-0000-0000-000000000002');
set local role authenticated;
select throws_ok($$ select public.host_pause_bookings('aaaaaaaa-9c00-0000-0000-000000000001', 5) $$,
  '22023', null, 'una pausa dura de 15 minutos a 24 horas');
select lives_ok($$ select public.host_pause_bookings('aaaaaaaa-9c00-0000-0000-000000000001', 60) $$,
  'un recepcionista pausa por una hora');
reset role;

select ok(
  (select bookings_paused_until between now() + interval '59 minutes' and now() + interval '61 minutes'
     from public.lodgings where id = 'aaaaaaaa-9c00-0000-0000-000000000001'),
  'queda pausado por una hora');

set local role anon;
select ok(not pg_temp.found(), 'pausado, no sale en la búsqueda');
select is(pg_temp.offer_free(), false, 'pausado, la ficha no muestra cuartos libres');
select throws_ok($$ select public.get_quote('bbbbbbbb-9c00-0000-0000-000000000001',
                    now() + interval '1 hour', 4, '[]'::jsonb) $$,
  'P0001', 'lodging_paused', 'pausado, no se cotiza ni se reserva');
reset role;

select pg_temp.as_user('11111111-9c00-0000-0000-000000000001');
set local role authenticated;
select throws_ok($$ update public.lodgings set bookings_paused_at = null
                     where id = 'aaaaaaaa-9c00-0000-0000-000000000001' $$,
  '42501', null, 'ni la dueña cambia la pausa directo en la tabla');
select lives_ok($$ select public.host_resume_bookings('aaaaaaaa-9c00-0000-0000-000000000001') $$,
  'la dueña vuelve a abrir');
reset role;

set local role anon;
select ok(pg_temp.found(), 'abierto otra vez, sale en la búsqueda');
reset role;

select pg_temp.as_user('11111111-9c00-0000-0000-000000000001');
set local role authenticated;
select is((public.host_pause_bookings('aaaaaaaa-9c00-0000-0000-000000000001') ->> 'paused_until'), null,
  'sin minutos, la pausa sigue hasta volver a abrir');
reset role;
set local role anon;
select ok(not pg_temp.found(), 'pausado sin fecha, no sale');
reset role;

-- Una pausa con hora que ya pasó no cuenta.
update public.lodgings
   set bookings_paused_at = now() - interval '2 hours',
       bookings_paused_until = now() - interval '1 hour'
 where id = 'aaaaaaaa-9c00-0000-0000-000000000001';
set local role anon;
select ok(pg_temp.found(), 'cuando vence la pausa, vuelve a salir solo');
reset role;

select is(
  (select count(*)::int from private.audit_log
    where target_id = 'aaaaaaaa-9c00-0000-0000-000000000001'
      and action in ('pause_bookings', 'resume_bookings')),
  3, 'cada pausa y reapertura queda registrada');

-- Teléfono de recepción ----------------------------------------------------

select pg_temp.as_user('11111111-9c00-0000-0000-000000000002');
set local role authenticated;
select throws_ok($$ select public.set_reception_phone('aaaaaaaa-9c00-0000-0000-000000000001', '987654321') $$,
  '42501', null, 'solo la dueña pone el teléfono');
reset role;

select pg_temp.as_user('11111111-9c00-0000-0000-000000000001');
set local role authenticated;
select throws_ok($$ select public.set_reception_phone('aaaaaaaa-9c00-0000-0000-000000000001', '12345') $$,
  '22023', null, 'un número que no es celular ni fijo de Lima no se guarda');
select is(public.set_reception_phone('aaaaaaaa-9c00-0000-0000-000000000001', '987 654 321'),
  '+51987654321', 'la dueña lo pone y queda en formato internacional');
reset role;

select pg_temp.as_user('11111111-9c00-0000-0000-000000000002');
set local role authenticated;
select is((select reception_phone from public.lodging_contacts),
  '+51987654321', 'el personal lo ve');
reset role;

select pg_temp.as_user('11111111-9c00-0000-0000-000000000003');
set local role authenticated;
select is((select count(*)::int from public.lodging_contacts), 0,
  'un cliente sin reserva pagada no lo ve');
reset role;

insert into public.bookings (id, code, customer_id, lodging_id, room_type_id, room_id, block_hours,
                             arrival_at, departure_at, status, room_price_cents, total_cents,
                             paid_at, idempotency_key)
values ('dddddddd-9c00-0000-0000-000000000001', 'TEL9CA', '11111111-9c00-0000-0000-000000000003',
        'aaaaaaaa-9c00-0000-0000-000000000001', 'bbbbbbbb-9c00-0000-0000-000000000001',
        'cccccccc-9c00-0000-0000-000000000001', 4, now() + interval '1 hour', now() + interval '5 hours',
        'confirmed', 3000, 3000, now(), gen_random_uuid());

select pg_temp.as_user('11111111-9c00-0000-0000-000000000003');
set local role authenticated;
select is((select reception_phone from public.lodging_contacts),
  '+51987654321', 'con una reserva pagada y activa, el cliente lo ve');
reset role;

update public.bookings set status = 'completed' where id = 'dddddddd-9c00-0000-0000-000000000001';
select pg_temp.as_user('11111111-9c00-0000-0000-000000000003');
set local role authenticated;
select is((select count(*)::int from public.lodging_contacts), 0,
  'cuando la estadía termina, deja de verlo');
reset role;

set local role anon;
select throws_ok($$ select * from public.lodging_contacts $$,
  '42501', null, 'sin cuenta no se lee');
reset role;

select * from finish();
rollback;
