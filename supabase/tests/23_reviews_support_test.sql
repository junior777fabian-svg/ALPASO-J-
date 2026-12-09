-- Calificaciones y respuestas de Ayuda (parte 9G).
begin;
select plan(41);

insert into auth.users (id, email) values
  ('11111111-0907-0000-0000-000000000001', 'duena9g@example.test'),
  ('11111111-0907-0000-0000-000000000002', 'ana9g@example.test'),
  ('11111111-0907-0000-0000-000000000003', 'beto9g@example.test'),
  ('11111111-0907-0000-0000-000000000004', 'carla9g@example.test'),
  ('11111111-0907-0000-0000-000000000005', 'admin9g@example.test');
insert into private.admins (user_id) values ('11111111-0907-0000-0000-000000000005');

insert into public.lodgings (id, name, district_id, address, latitude, longitude,
                             cleaning_minutes, status, created_by)
values ('aaaaaaaa-0907-0000-0000-000000000001', 'Hostal Estrellas 9G', 21, 'Av. Larco 29', -12.4301, -76.9301, 0,
        'published', '11111111-0907-0000-0000-000000000001');
insert into public.lodging_members (lodging_id, user_id, role) values
  ('aaaaaaaa-0907-0000-0000-000000000001', '11111111-0907-0000-0000-000000000001', 'owner');
insert into public.room_types (id, lodging_id, name)
values ('bbbbbbbb-0907-0000-0000-000000000001', 'aaaaaaaa-0907-0000-0000-000000000001', 'Doble');
insert into public.rates (room_type_id, lodging_id, block_hours, price_cents)
values ('bbbbbbbb-0907-0000-0000-000000000001', 'aaaaaaaa-0907-0000-0000-000000000001', 4, 3000);
insert into public.rooms (id, lodging_id, room_type_id, label) values
  ('cccccccc-0907-0000-0000-000000000101', 'aaaaaaaa-0907-0000-0000-000000000001',
   'bbbbbbbb-0907-0000-0000-000000000001', '101'),
  ('cccccccc-0907-0000-0000-000000000102', 'aaaaaaaa-0907-0000-0000-000000000001',
   'bbbbbbbb-0907-0000-0000-000000000001', '102');

create function pg_temp.booking(p_n integer, p_code text, p_customer integer, p_status text,
                                p_departure timestamptz, p_room text default '101')
returns void language sql as $$
  insert into public.bookings (id, code, customer_id, lodging_id, room_type_id, room_id, block_hours,
    arrival_at, departure_at, status, room_price_cents, total_cents, idempotency_key, paid_at,
    checked_in_at, checked_out_at)
  values (('eeeeeeee-0907-0000-0000-00000000000' || p_n)::uuid, p_code,
    ('11111111-0907-0000-0000-00000000000' || p_customer)::uuid,
    'aaaaaaaa-0907-0000-0000-000000000001', 'bbbbbbbb-0907-0000-0000-000000000001',
    ('cccccccc-0907-0000-0000-000000000' || p_room)::uuid, 4,
    p_departure - interval '4 hours', p_departure, p_status, 3000, 3000, gen_random_uuid(),
    p_departure - interval '5 hours',
    case when p_status in ('checked_in', 'completed') then p_departure - interval '4 hours' end,
    case when p_status = 'completed' then p_departure end);
$$;

-- Ana (2), Beto (3) y Carla (4) terminaron una estadía hace poco. Ana tiene
-- otra que terminó hace 15 días y una confirmada; Beto, una en curso.
select pg_temp.booking(1, 'RVW9G1', 2, 'completed', now() - interval '1 day');
select pg_temp.booking(2, 'RVW9G2', 3, 'completed', now() - interval '1 day');
select pg_temp.booking(3, 'RVW9G3', 4, 'completed', now() - interval '2 days');
select pg_temp.booking(4, 'RVW9G4', 2, 'completed', now() - interval '15 days');
select pg_temp.booking(5, 'RVW9G5', 2, 'confirmed', now() + interval '5 hours');
select pg_temp.booking(6, 'RVW9G6', 3, 'checked_in', now() + interval '3 hours', '102');
insert into public.room_occupancy (room_id, lodging_id, kind, period, booking_id)
values ('cccccccc-0907-0000-0000-000000000102', 'aaaaaaaa-0907-0000-0000-000000000001', 'booking',
  tstzrange(now() - interval '1 hour', now() + interval '3 hours'), 'eeeeeeee-0907-0000-0000-000000000006');

create function pg_temp.as_user(p_n integer) returns void language sql as $$
  select set_config('request.jwt.claims',
    json_build_object('sub', '11111111-0907-0000-0000-00000000000' || p_n, 'role', 'authenticated')::text, true);
$$;

create function pg_temp.as_anon() returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('role', 'anon')::text, true);
$$;

create function pg_temp.visible_comments() returns integer language sql as $$
  select count(*)::integer from public.get_lodging_reviews('aaaaaaaa-0907-0000-0000-000000000001');
$$;

-- Quién califica ------------------------------------------------------------

select pg_temp.as_anon();
set local role anon;
select throws_ok($$ select public.submit_review('eeeeeeee-0907-0000-0000-000000000001', 5) $$,
  '42501', null, 'sin cuenta no se califica');
reset role;

select pg_temp.as_user(3);
set local role authenticated;
select throws_ok($$ select public.submit_review('eeeeeeee-0907-0000-0000-000000000001', 5) $$,
  'P0002', 'booking_not_found', 'nadie califica la estadía de otra cuenta');
reset role;

select pg_temp.as_user(2);
set local role authenticated;
select throws_ok($$ select public.submit_review('eeeeeeee-0907-0000-0000-000000000005', 5) $$,
  '55000', 'invalid_status', 'una reserva que no terminó no se califica');
select throws_ok($$ select public.submit_review('eeeeeeee-0907-0000-0000-000000000004', 5) $$,
  '55000', 'review_window_closed', 'pasados 14 días ya no se califica');
select throws_ok($$ select public.submit_review('eeeeeeee-0907-0000-0000-000000000001', 0) $$,
  '22023', 'invalid_rating', 'menos de 1 estrella no vale');
select throws_ok($$ select public.submit_review('eeeeeeee-0907-0000-0000-000000000001', 6) $$,
  '22023', 'invalid_rating', 'más de 5 estrellas no vale');
select throws_ok($$ select public.submit_review('eeeeeeee-0907-0000-0000-000000000001', 5, repeat('a', 501)) $$,
  '22001', 'comment_too_long', 'el comentario tiene hasta 500 letras');

select lives_ok($$ select public.submit_review('eeeeeeee-0907-0000-0000-000000000001', 5, '  Limpio y puntual.  ') $$,
  'Ana califica su estadía');
select results_eq($$ select rating::integer, comment from public.reviews $$,
  $$ values (5, 'Limpio y puntual.') $$,
  'Ana ve su calificación, sin espacios de más');
select lives_ok($$ select public.submit_review('eeeeeeee-0907-0000-0000-000000000001', 4, 'Limpio, pero con ruido.') $$,
  'dentro del plazo puede cambiarla');
select results_eq($$ select rating::integer, comment from public.reviews $$,
  $$ values (4, 'Limpio, pero con ruido.') $$,
  'sigue siendo una sola, con el cambio');
reset role;

select ok((select rating_count = 1 and rating_avg is null
             from public.lodgings where id = 'aaaaaaaa-0907-0000-0000-000000000001'),
  'con una calificación no hay promedio');
select pg_temp.as_anon();
set local role anon;
select is(pg_temp.visible_comments(), 0, 'con menos de 3 calificaciones no se muestran comentarios');
reset role;

update public.profiles set is_blocked = true where id = '11111111-0907-0000-0000-000000000003';
select pg_temp.as_user(3);
set local role authenticated;
select throws_ok($$ select public.submit_review('eeeeeeee-0907-0000-0000-000000000002', 3) $$,
  '42501', 'account_blocked', 'una cuenta bloqueada no califica');
reset role;
update public.profiles set is_blocked = false where id = '11111111-0907-0000-0000-000000000003';

select pg_temp.as_user(3);
set local role authenticated;
select lives_ok($$ select public.submit_review('eeeeeeee-0907-0000-0000-000000000002', 3) $$,
  'Beto califica sin comentario');
reset role;
select pg_temp.as_user(4);
set local role authenticated;
select lives_ok($$ select public.submit_review('eeeeeeee-0907-0000-0000-000000000003', 5, 'Muy buena atención.') $$,
  'Carla califica');
reset role;

-- Lo que ve cada uno --------------------------------------------------------

select results_eq(
  $$ select rating_count, rating_avg::text from public.lodgings
      where id = 'aaaaaaaa-0907-0000-0000-000000000001' $$,
  $$ values (3, '4.0') $$,
  'desde 3 calificaciones hay promedio, con un decimal');

select pg_temp.as_anon();
set local role anon;
select bag_eq(
  $$ select rating::integer, comment, month = date_trunc('month', now() at time zone 'America/Lima')::date
       from public.get_lodging_reviews('aaaaaaaa-0907-0000-0000-000000000001') $$,
  $$ values (4, 'Limpio, pero con ruido.', true), (5, 'Muy buena atención.', true) $$,
  'el público lee los comentarios con el mes y sin autor; sin comentario no sale');
select throws_ok($$ select count(*) from public.reviews $$, '42501', null,
  'sin cuenta no se lee la tabla de calificaciones');
select ok(exists (select 1 from public.search_lodgings(-12.43, -76.93, now() + interval '1 hour', 4, 2000)
                   where name = 'Hostal Estrellas 9G' and rating_avg = 4.0 and rating_count = 3),
  'la búsqueda trae el promedio y la cantidad');
reset role;

select pg_temp.as_user(1);
set local role authenticated;
select is((select count(*)::integer from public.reviews), 0, 'el hostal no ve quién calificó');
select is(pg_temp.visible_comments(), 2, 'el hostal lee los mismos comentarios que el público');
select throws_ok($$ select * from public.admin_list_reviews() $$, '42501', 'not_admin',
  'solo el administrador modera');
reset role;

update public.lodgings set status = 'suspended' where id = 'aaaaaaaa-0907-0000-0000-000000000001';
select pg_temp.as_anon();
set local role anon;
select is(pg_temp.visible_comments(), 0, 'un hostal que no está publicado no muestra comentarios');
reset role;
update public.lodgings set status = 'published' where id = 'aaaaaaaa-0907-0000-0000-000000000001';

-- Moderar -------------------------------------------------------------------

select set_config('t.review',
  (select id::text from public.reviews where booking_id = 'eeeeeeee-0907-0000-0000-000000000003'), true);

select pg_temp.as_user(5);
set local role authenticated;
select results_eq(
  $$ select lodging_name, rating::integer, comment from public.admin_list_reviews()
      where lodging_name = 'Hostal Estrellas 9G' order by rating $$,
  $$ values ('Hostal Estrellas 9G', 4, 'Limpio, pero con ruido.'),
            ('Hostal Estrellas 9G', 5, 'Muy buena atención.') $$,
  'el administrador ve los comentarios para moderarlos');
select throws_ok(format('select public.admin_hide_review(%L, %L)', current_setting('t.review'), '  '),
  '23514', 'reason_required', 'ocultar pide un motivo');
select lives_ok(format('select public.admin_hide_review(%L, %L)', current_setting('t.review'), 'Trae un nombre propio.'),
  'el administrador oculta un comentario');
select throws_ok(format('select public.admin_hide_review(%L, %L)', current_setting('t.review'), 'Otra vez.'),
  'P0002', 'review_not_found', 'no se oculta dos veces');
reset role;

select ok((select rating_count = 2 and rating_avg is null
             from public.lodgings where id = 'aaaaaaaa-0907-0000-0000-000000000001'),
  'una calificación oculta deja de contar: quedan 2 y no hay promedio');
select ok(exists (select 1 from private.audit_log
                   where action = 'admin_hide_review' and target_id = current_setting('t.review')),
  'queda en la auditoría');
select pg_temp.as_anon();
set local role anon;
select is(pg_temp.visible_comments(), 0, 'con menos de 3 visibles, los comentarios se esconden');
reset role;

select pg_temp.as_user(4);
set local role authenticated;
select lives_ok($$ select public.submit_review('eeeeeeee-0907-0000-0000-000000000003', 4, 'Otra vez lo mismo.') $$,
  'Carla cambia su calificación');
reset role;
select ok((select hidden_at is not null from public.reviews where id = current_setting('t.review')::uuid),
  'cambiarla no la vuelve a mostrar');

-- Aviso al terminar la estadía ----------------------------------------------

select pg_temp.as_user(1);
set local role authenticated;
select lives_ok($$ select public.host_check_out('eeeeeeee-0907-0000-0000-000000000006') $$,
  'recepción registra la salida de Beto');
reset role;
select results_eq(
  $$ select title, booking_id from public.notifications
      where user_id = '11111111-0907-0000-0000-000000000003' and kind = 'review_request' $$,
  $$ values ('¿Qué tal tu estadía?', 'eeeeeeee-0907-0000-0000-000000000006'::uuid) $$,
  'al terminar, el cliente recibe la invitación a calificar');
select pg_temp.as_user(3);
set local role authenticated;
select lives_ok($$ select public.submit_review('eeeeeeee-0907-0000-0000-000000000006', 5, 'Rápido.') $$,
  'y puede calificar de inmediato');
reset role;

-- Respuestas de Ayuda -------------------------------------------------------

select pg_temp.as_user(2);
set local role authenticated;
select set_config('t.case', public.create_support_case(
  'No encuentro la entrada', 'El hostal no tiene letrero en la puerta.')::text, true);
reset role;

select pg_temp.as_user(5);
set local role authenticated;
select lives_ok(format('select public.admin_resolve_support_case(%L, %L)',
                       current_setting('t.case'), 'La entrada es por la puerta verde.'),
  'el administrador responde la consulta');
reset role;
select results_eq(
  $$ select title, body from public.notifications
      where user_id = '11111111-0907-0000-0000-000000000002' and kind = 'support_resolved' $$,
  $$ values ('Respondimos tu consulta',
             'No encuentro la entrada. Lee la respuesta en Ayuda, en "Mis consultas".') $$,
  'el autor recibe el aviso de la respuesta');

select pg_temp.as_user(2);
set local role authenticated;
select results_eq($$ select status, resolution from public.support_cases $$,
  $$ values ('resolved', 'La entrada es por la puerta verde.') $$,
  'el autor lee la respuesta en sus consultas');
reset role;

-- Eliminar la cuenta --------------------------------------------------------

select pg_temp.as_user(4);
set local role authenticated;
select lives_ok($$ select public.delete_my_account() $$, 'Carla elimina su cuenta');
reset role;
select results_eq(
  $$ select rating::integer, comment from public.reviews
      where customer_id = '11111111-0907-0000-0000-000000000004' $$,
  $$ values (4, '') $$,
  'su comentario se borra y sus estrellas quedan');

select * from finish();
rollback;
