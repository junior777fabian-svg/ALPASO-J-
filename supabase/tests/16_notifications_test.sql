-- Avisos dentro de la app (parte 8A): los escribe el servidor a partir de
-- los cambios de las reservas; cada cuenta lee solo los suyos.
begin;
select plan(17);

-- ana: dueña. rosa: recepcionista. cli: cliente. luis: otra cuenta.
insert into auth.users (id, email) values
  ('11111111-8a00-0000-0000-000000000001', 'ana8a@example.test'),
  ('11111111-8a00-0000-0000-000000000002', 'rosa8a@example.test'),
  ('11111111-8a00-0000-0000-000000000003', 'cli8a@example.test'),
  ('11111111-8a00-0000-0000-000000000004', 'luis8a@example.test');
update public.profiles set adult_confirmed_at = now(), phone_verified_at = now()
 where id::text like '11111111-8a00-%';

insert into public.lodgings (id, name, district_id, address, latitude, longitude,
                             cleaning_minutes, status, created_by)
values ('aaaaaaaa-8a00-0000-0000-000000000001', 'Hostal Avisos', 21, 'Av. Larco 81',
        -12.1211, -77.0297, 0, 'published', '11111111-8a00-0000-0000-000000000001');
insert into public.lodging_members (lodging_id, user_id, role) values
  ('aaaaaaaa-8a00-0000-0000-000000000001', '11111111-8a00-0000-0000-000000000001', 'owner'),
  ('aaaaaaaa-8a00-0000-0000-000000000001', '11111111-8a00-0000-0000-000000000002', 'receptionist');
insert into public.room_types (id, lodging_id, name) values
  ('bbbbbbbb-8a00-0000-0000-000000000001', 'aaaaaaaa-8a00-0000-0000-000000000001', 'Suite');
insert into public.rates (room_type_id, lodging_id, block_hours, price_cents) values
  ('bbbbbbbb-8a00-0000-0000-000000000001', 'aaaaaaaa-8a00-0000-0000-000000000001', 4, 4000);
insert into public.rooms (lodging_id, room_type_id, label)
select 'aaaaaaaa-8a00-0000-0000-000000000001', 'bbbbbbbb-8a00-0000-0000-000000000001', l
  from unnest(array['101', '102', '103']) l;

create temp table ids (name text primary key, id uuid, code text) on commit drop;
grant all on ids to authenticated;
create function pg_temp.act_as(p_id text) returns void language sql as $$
  select set_config('request.jwt.claims',
    json_build_object('sub', p_id, 'role', 'authenticated')::text, true);
$$;
create function pg_temp.count_for(p_user text, p_kind text) returns integer language sql as $$
  select count(*)::integer from public.notifications where user_id = p_user::uuid and kind = p_kind;
$$;

-- La cliente reserva dos veces (en 3 y en 5 horas) y paga las dos.
select pg_temp.act_as('11111111-8a00-0000-0000-000000000003');
set local role authenticated;
insert into ids (name, id, code)
select 'b1', (r ->> 'booking_id')::uuid, r ->> 'code'
  from public.create_booking('bbbbbbbb-8a00-0000-0000-000000000001',
         now() + interval '3 hours', 4, '[]', gen_random_uuid()) r;
select public.demo_gateway_complete((public.start_payment((select id from ids where name = 'b1')) ->> 'payment_id')::uuid, true);
insert into ids (name, id, code)
select 'b2', (r ->> 'booking_id')::uuid, r ->> 'code'
  from public.create_booking('bbbbbbbb-8a00-0000-0000-000000000001',
         now() + interval '5 hours', 4, '[]', gen_random_uuid()) r;
select public.demo_gateway_complete((public.start_payment((select id from ids where name = 'b2')) ->> 'payment_id')::uuid, true);
reset role;

-- ── reserva confirmada ─────────────────────────────────────────────────────
select is(pg_temp.count_for('11111111-8a00-0000-0000-000000000003', 'booking_confirmed'), 2,
  'la cliente recibe "Reserva confirmada" por cada reserva');
select ok((select body like '%' || (select code from ids where name = 'b1') || '%'
             from public.notifications n join ids on ids.id = n.booking_id
            where ids.name = 'b1' and n.kind = 'booking_confirmed'),
  'el aviso trae el código de ingreso');
select is(pg_temp.count_for('11111111-8a00-0000-0000-000000000001', 'host_new_booking'), 2,
  'la dueña recibe "Nueva reserva"');
select is(pg_temp.count_for('11111111-8a00-0000-0000-000000000002', 'host_new_booking'), 2,
  'y la recepcionista también');

-- ── cada cuenta ve solo lo suyo ────────────────────────────────────────────
select pg_temp.act_as('11111111-8a00-0000-0000-000000000004');
set local role authenticated;
select is((select count(*)::integer from public.notifications), 0, 'otra cuenta no ve avisos ajenos');
select throws_ok($$ insert into public.notifications (user_id, kind, title)
                    values ('11111111-8a00-0000-0000-000000000004', 'refund', 'falso') $$,
  '42501', null, 'la app no puede escribir avisos');
reset role;

-- ── la cliente cancela a tiempo ────────────────────────────────────────────
select pg_temp.act_as('11111111-8a00-0000-0000-000000000003');
set local role authenticated;
select public.cancel_booking((select id from ids where name = 'b1'));
reset role;
select is(pg_temp.count_for('11111111-8a00-0000-0000-000000000003', 'booking_cancelled'), 0,
  'quien cancela no recibe aviso de su propia cancelación');
select is(pg_temp.count_for('11111111-8a00-0000-0000-000000000001', 'host_booking_cancelled'), 1,
  'el hostal sí: "Reserva cancelada"');
select is((select title from public.notifications
            where user_id = '11111111-8a00-0000-0000-000000000003' and kind = 'refund'),
  'Te devolvimos S/ 40.00', 'y la cliente recibe el aviso del reembolso, con el monto');

-- ── el hostal cancela ──────────────────────────────────────────────────────
select pg_temp.act_as('11111111-8a00-0000-0000-000000000001');
set local role authenticated;
select public.host_cancel_booking((select id from ids where name = 'b2'), 'Cuarto inundado');
reset role;
select ok((select body like '%Motivo: Cuarto inundado%' from public.notifications n
             join ids on ids.id = n.booking_id
            where ids.name = 'b2' and n.kind = 'booking_cancelled'),
  'si cancela el hostal, la cliente recibe el aviso con el motivo');
select is(pg_temp.count_for('11111111-8a00-0000-0000-000000000001', 'host_booking_cancelled'), 1,
  'la dueña que canceló no recibe aviso de lo que ella hizo');
select is(pg_temp.count_for('11111111-8a00-0000-0000-000000000002', 'host_booking_cancelled'), 2,
  'la recepcionista sí recibe las dos cancelaciones');

-- ── reserva vencida sin pagar ──────────────────────────────────────────────
select pg_temp.act_as('11111111-8a00-0000-0000-000000000003');
set local role authenticated;
insert into ids (name, id, code)
select 'b3', (r ->> 'booking_id')::uuid, r ->> 'code'
  from public.create_booking('bbbbbbbb-8a00-0000-0000-000000000001',
         now() + interval '2 hours', 4, '[]', gen_random_uuid()) r;
reset role;
update public.bookings set hold_expires_at = now() - interval '1 minute'
 where id = (select id from ids where name = 'b3');
select private.expire_pending_bookings();
select is(pg_temp.count_for('11111111-8a00-0000-0000-000000000003', 'booking_expired'), 1,
  'una reserva que vence sin pagar avisa a la cliente');

-- ── recordatorio 30 minutos antes, una sola vez ───────────────────────────
select pg_temp.act_as('11111111-8a00-0000-0000-000000000003');
set local role authenticated;
insert into ids (name, id, code)
select 'b4', (r ->> 'booking_id')::uuid, r ->> 'code'
  from public.create_booking('bbbbbbbb-8a00-0000-0000-000000000001',
         now() + interval '20 minutes', 4, '[]', gen_random_uuid()) r;
select public.demo_gateway_complete((public.start_payment((select id from ids where name = 'b4')) ->> 'payment_id')::uuid, true);
reset role;
-- Se pagó con anticipación.
update public.bookings set paid_at = now() - interval '3 hours'
 where id = (select id from ids where name = 'b4');
select private.send_booking_reminders();
select private.send_booking_reminders();
select is(pg_temp.count_for('11111111-8a00-0000-0000-000000000003', 'booking_reminder'), 1,
  'el recordatorio llega una sola vez');

-- ── marcar como leídos ─────────────────────────────────────────────────────
select pg_temp.act_as('11111111-8a00-0000-0000-000000000003');
set local role authenticated;
select ok(public.mark_notifications_read() >= 5, 'la cliente marca sus avisos como leídos');
select is((select count(*)::integer from public.notifications where read_at is null), 0,
  'ya no le quedan avisos sin leer');
reset role;
select ok((select count(*) from public.notifications
            where user_id = '11111111-8a00-0000-0000-000000000001' and read_at is null) > 0,
  'los avisos de otras cuentas siguen sin leer');

select * from finish();
rollback;
