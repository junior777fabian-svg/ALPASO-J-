-- Agregar horas a una estadía en curso (parte 9D).
begin;
select plan(38);

insert into auth.users (id, email) values
  ('11111111-9d00-0000-0000-000000000001', 'duena9d@example.test'),
  ('11111111-9d00-0000-0000-000000000002', 'cliente9d@example.test'),
  ('11111111-9d00-0000-0000-000000000003', 'otro9d@example.test');

insert into public.lodgings (id, name, district_id, address, latitude, longitude,
                             cleaning_minutes, status, created_by)
values ('aaaaaaaa-9d00-0000-0000-000000000001', 'Hostal Horas 9D', 21, 'Av. Larco 19', -12.4201, -76.9201, 15,
        'published', '11111111-9d00-0000-0000-000000000001');
insert into public.lodging_members (lodging_id, user_id, role) values
  ('aaaaaaaa-9d00-0000-0000-000000000001', '11111111-9d00-0000-0000-000000000001', 'owner');
insert into public.room_types (id, lodging_id, name)
values ('bbbbbbbb-9d00-0000-0000-000000000001', 'aaaaaaaa-9d00-0000-0000-000000000001', 'Suite');
insert into public.rates (room_type_id, lodging_id, block_hours, price_cents) values
  ('bbbbbbbb-9d00-0000-0000-000000000001', 'aaaaaaaa-9d00-0000-0000-000000000001', 4, 3000),
  ('bbbbbbbb-9d00-0000-0000-000000000001', 'aaaaaaaa-9d00-0000-0000-000000000001', 6, 4200),
  ('bbbbbbbb-9d00-0000-0000-000000000001', 'aaaaaaaa-9d00-0000-0000-000000000001', 12, 7000);
insert into public.rooms (id, lodging_id, room_type_id, label) values
  ('cccccccc-9d00-0000-0000-000000000101', 'aaaaaaaa-9d00-0000-0000-000000000001',
   'bbbbbbbb-9d00-0000-0000-000000000001', '101'),
  ('cccccccc-9d00-0000-0000-000000000102', 'aaaaaaaa-9d00-0000-0000-000000000001',
   'bbbbbbbb-9d00-0000-0000-000000000001', '102');

-- Una estadía en curso de 4 horas: llegó hace 1 hora, sale en 3.
insert into public.bookings (id, code, customer_id, lodging_id, room_type_id, room_id, block_hours,
  arrival_at, departure_at, status, room_price_cents, total_cents, idempotency_key, paid_at,
  checked_in_at)
values ('eeeeeeee-9d00-0000-0000-000000000001', 'HRS9DA', '11111111-9d00-0000-0000-000000000002',
  'aaaaaaaa-9d00-0000-0000-000000000001', 'bbbbbbbb-9d00-0000-0000-000000000001',
  'cccccccc-9d00-0000-0000-000000000101', 4, now() - interval '1 hour', now() + interval '3 hours',
  'checked_in', 3000, 3000, gen_random_uuid(), now() - interval '2 hours', now() - interval '1 hour');
insert into public.room_occupancy (room_id, lodging_id, kind, period, booking_id)
values ('cccccccc-9d00-0000-0000-000000000101', 'aaaaaaaa-9d00-0000-0000-000000000001', 'booking',
  tstzrange(now() - interval '1 hour', now() + interval '3 hours 15 minutes'),
  'eeeeeeee-9d00-0000-0000-000000000001');
insert into public.payments (booking_id, provider, status, amount_cents)
values ('eeeeeeee-9d00-0000-0000-000000000001', 'demo', 'paid', 3000);

-- El cuarto 101 tiene otro cliente más tarde: alcanza para 6 horas, no
-- para 12.
insert into public.room_occupancy (room_id, lodging_id, kind, period)
values ('cccccccc-9d00-0000-0000-000000000101', 'aaaaaaaa-9d00-0000-0000-000000000001', 'walk_in',
  tstzrange(now() + interval '8 hours', now() + interval '10 hours'));

create function pg_temp.as_user(p_id text) returns void language sql as $$
  select set_config('request.jwt.claims',
    json_build_object('sub', p_id, 'role', 'authenticated')::text, true);
$$;

-- Opciones -----------------------------------------------------------------

select pg_temp.as_user('11111111-9d00-0000-0000-000000000003');
set local role authenticated;
select throws_ok($$ select * from public.get_extension_options('eeeeeeee-9d00-0000-0000-000000000001') $$,
  'P0002', 'booking_not_found', 'otra cuenta no ve las opciones');
reset role;

set local role anon;
select throws_ok($$ select public.request_extension('eeeeeeee-9d00-0000-0000-000000000001', 6, gen_random_uuid()) $$,
  '42501', null, 'sin cuenta no se piden horas');
reset role;

select pg_temp.as_user('11111111-9d00-0000-0000-000000000002');
set local role authenticated;
select results_eq(
  $$ select block_hours::integer, extra_hours, price_cents, is_available
       from public.get_extension_options('eeeeeeee-9d00-0000-0000-000000000001') $$,
  $$ values (6, 2, 1200, true), (12, 8, 4000, false) $$,
  'ofrece 6 h por la diferencia y 12 h ocupado');
select throws_ok($$ select public.request_extension('eeeeeeee-9d00-0000-0000-000000000001', 12, gen_random_uuid()) $$,
  '55000', 'no_room_available', 'no se retiene un tiempo ocupado');
select throws_ok($$ select public.request_extension('eeeeeeee-9d00-0000-0000-000000000001', 8, gen_random_uuid()) $$,
  'P0002', 'extension_not_available', 'un bloque que el cuarto no vende no se ofrece');
select throws_ok($$ select public.request_extension('eeeeeeee-9d00-0000-0000-000000000001', 4, gen_random_uuid()) $$,
  'P0002', 'extension_not_available', 'no se pide el mismo bloque');

-- Pedir 6 horas ------------------------------------------------------------

select set_config('t.ext', public.request_extension('eeeeeeee-9d00-0000-0000-000000000001', 6,
          'dddddddd-9d00-0000-0000-000000000001') ->> 'extension_id', true);
reset role;

select is((select amount_cents from public.booking_extensions where id = current_setting('t.ext')::uuid), 1200,
  'el servidor cobra la diferencia: 42 − 30 soles');
select is((select status from public.booking_extensions where id = current_setting('t.ext')::uuid), 'pending_payment',
  'queda esperando el pago');
select ok(
  (select period = tstzrange(now() + interval '3 hours 15 minutes', now() + interval '5 hours 15 minutes')
     from public.room_occupancy where extension_id = current_setting('t.ext')::uuid and kind = 'hold'),
  'retiene el cuarto desde el fin de la limpieza hasta la nueva salida con su limpieza');
select ok(not private.room_is_free('cccccccc-9d00-0000-0000-000000000101',
  tstzrange(now() + interval '4 hours', now() + interval '5 hours')),
  'mientras paga, nadie más puede tomar ese tiempo');

select pg_temp.as_user('11111111-9d00-0000-0000-000000000002');
set local role authenticated;
select is((public.request_extension('eeeeeeee-9d00-0000-0000-000000000001', 6,
          'dddddddd-9d00-0000-0000-000000000001') ->> 'extension_id')::uuid,
  current_setting('t.ext')::uuid, 'reintentar con la misma clave devuelve el mismo pedido');
select is((select is_available from public.get_extension_options('eeeeeeee-9d00-0000-0000-000000000001')
            where block_hours = 6), true, 'su propia retención no le quita la opción');

select set_config('t.pay', public.start_extension_payment(current_setting('t.ext')::uuid) ->> 'payment_id', true);
select is((select (public.start_extension_payment(current_setting('t.ext')::uuid) ->> 'payment_id')::uuid),
  current_setting('t.pay')::uuid, 'reanudar el cobro devuelve el mismo');
select is(public.demo_gateway_complete(current_setting('t.pay')::uuid, true), 'paid', 'la pasarela demo aprueba');
reset role;

select is((select amount_cents from public.payments where id = current_setting('t.pay')::uuid), 1200,
  'el cobro es por la diferencia');
select results_eq(
  $$ select block_hours::integer, departure_at = arrival_at + interval '6 hours', room_price_cents, total_cents
       from public.bookings where id = 'eeeeeeee-9d00-0000-0000-000000000001' $$,
  $$ values (6, true, 4200, 4200) $$,
  'la reserva pasa a 6 horas, con la nueva salida y el total pagado');
select ok(
  (select upper(period) = now() + interval '5 hours 15 minutes' from public.room_occupancy
    where booking_id = 'eeeeeeee-9d00-0000-0000-000000000001'),
  'la ocupación del cuarto se alarga');
select is((select count(*)::integer from public.room_occupancy where extension_id = current_setting('t.ext')::uuid), 0,
  'la retención se quita');
select is((select status from public.booking_extensions where id = current_setting('t.ext')::uuid), 'paid',
  'el pedido queda pagado');
select is(private.booking_net_sales('eeeeeeee-9d00-0000-0000-000000000001'), 4200,
  'la venta suma los dos cobros, para la comisión y la liquidación');
select ok(exists (select 1 from public.notifications
                   where user_id = '11111111-9d00-0000-0000-000000000002' and kind = 'booking_extended'),
  'el cliente recibe el aviso');
select ok(exists (select 1 from public.notifications
                   where user_id = '11111111-9d00-0000-0000-000000000001' and kind = 'host_booking_extended'),
  'el hostal recibe el aviso');

-- Pago tardío ---------------------------------------------------------------

delete from public.room_occupancy where kind = 'walk_in'
   and room_id = 'cccccccc-9d00-0000-0000-000000000101';
select pg_temp.as_user('11111111-9d00-0000-0000-000000000002');
set local role authenticated;
select set_config('t.ext12', public.request_extension('eeeeeeee-9d00-0000-0000-000000000001', 12,
          gen_random_uuid()) ->> 'extension_id', true);
select is((select amount_cents from public.booking_extensions where id = current_setting('t.ext12')::uuid), 2800,
  'la segunda vez cobra la diferencia con lo ya pagado: 70 − 42 soles');
select set_config('t.pay12', public.start_extension_payment(current_setting('t.ext12')::uuid) ->> 'payment_id', true);
reset role;

update public.booking_extensions set hold_expires_at = now() - interval '1 minute'
 where id = current_setting('t.ext12')::uuid;
select ok(private.expire_pending_bookings() >= 1, 'la tarea automática vence el pedido sin pagar');
select is((select status from public.booking_extensions where id = current_setting('t.ext12')::uuid), 'expired',
  'el pedido queda vencido');
select is((select count(*)::integer from public.room_occupancy where extension_id = current_setting('t.ext12')::uuid), 0,
  'y libera el tiempo retenido');

select pg_temp.as_user('11111111-9d00-0000-0000-000000000002');
set local role authenticated;
select throws_ok($$ select public.start_extension_payment(current_setting('t.ext12')::uuid) $$,
  '55000', 'extension_expired', 'un pedido vencido ya no se paga');
select is(public.demo_gateway_complete(current_setting('t.pay12')::uuid, true), 'refunded',
  'si el pago llega tarde, se devuelve completo');
reset role;
select is((select sum(amount_cents)::integer from public.refunds where payment_id = current_setting('t.pay12')::uuid), 2800,
  'el reembolso es por todo lo cobrado');
select is((select block_hours::integer from public.bookings where id = 'eeeeeeee-9d00-0000-0000-000000000001'), 6,
  'la reserva no cambia');

-- Un reembolso de soporte se reparte entre los cobros de la reserva.
select is(private.add_refund('eeeeeeee-9d00-0000-0000-000000000001', 4200, 'prueba'), 4200,
  'devuelve lo de la reserva y lo de las horas');
select is((select count(*)::integer from public.payments
            where booking_id = 'eeeeeeee-9d00-0000-0000-000000000001' and status = 'refunded'), 3,
  'cada cobro queda devuelto sin pasar de lo cobrado');

-- Salidas -------------------------------------------------------------------

-- Otra estadía, ya terminando, con un pedido de horas sin pagar.
insert into public.bookings (id, code, customer_id, lodging_id, room_type_id, room_id, block_hours,
  arrival_at, departure_at, status, room_price_cents, total_cents, idempotency_key, paid_at,
  checked_in_at)
values ('eeeeeeee-9d00-0000-0000-000000000002', 'HRS9DB', '11111111-9d00-0000-0000-000000000003',
  'aaaaaaaa-9d00-0000-0000-000000000001', 'bbbbbbbb-9d00-0000-0000-000000000001',
  'cccccccc-9d00-0000-0000-000000000102', 4, now() - interval '3 hours 50 minutes',
  now() + interval '10 minutes', 'checked_in', 3000, 3000, gen_random_uuid(), now() - interval '5 hours',
  now() - interval '3 hours 50 minutes');
insert into public.room_occupancy (room_id, lodging_id, kind, period, booking_id)
values ('cccccccc-9d00-0000-0000-000000000102', 'aaaaaaaa-9d00-0000-0000-000000000001', 'booking',
  tstzrange(now() - interval '3 hours 50 minutes', now() + interval '25 minutes'),
  'eeeeeeee-9d00-0000-0000-000000000002');

select pg_temp.as_user('11111111-9d00-0000-0000-000000000003');
set local role authenticated;
select set_config('t.extb', public.request_extension('eeeeeeee-9d00-0000-0000-000000000002', 6,
          gen_random_uuid()) ->> 'extension_id', true);
reset role;

-- Pasa su hora de salida mientras paga.
update public.bookings set departure_at = now() - interval '1 minute'
 where id = 'eeeeeeee-9d00-0000-0000-000000000002';
select private.run_stay_transitions();
select is((select status from public.bookings where id = 'eeeeeeee-9d00-0000-0000-000000000002'), 'checked_in',
  'la salida automática espera el pago de las horas');

update public.booking_extensions set hold_expires_at = now() - interval '1 minute'
 where id = current_setting('t.extb')::uuid;
select private.run_stay_transitions();
select is((select status from public.bookings where id = 'eeeeeeee-9d00-0000-0000-000000000002'), 'completed',
  'vencido el pedido, la estadía se cierra');
select is((select count(*)::integer from public.room_occupancy where extension_id = current_setting('t.extb')::uuid), 0,
  'y no queda retención');

-- Si recepción registra la salida, un pedido sin pagar se cierra.
select pg_temp.as_user('11111111-9d00-0000-0000-000000000002');
set local role authenticated;
select set_config('t.extc', public.request_extension('eeeeeeee-9d00-0000-0000-000000000001', 12,
          gen_random_uuid()) ->> 'extension_id', true);
reset role;
select pg_temp.as_user('11111111-9d00-0000-0000-000000000001');
set local role authenticated;
select lives_ok($$ select public.host_check_out('eeeeeeee-9d00-0000-0000-000000000001') $$,
  'recepción registra la salida aunque haya horas sin pagar');
reset role;
select is((select status from public.booking_extensions where id = current_setting('t.extc')::uuid),
  'cancelled', 'el pedido se cierra');
select is((select count(*)::integer from public.room_occupancy where extension_id = current_setting('t.extc')::uuid),
  0, 'y su tiempo queda libre');

select * from finish();
rollback;
