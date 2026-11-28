-- Al Paso — prueba de rendimiento (parte 7E). Uso: npm run db:perf
--
-- Llena la base local con una ciudad grande, mide las consultas que más se
-- usan y lo deshace todo al final (rollback): no deja datos.
--   3 000 hostales publicados · 9 000 tipos de cuarto · 36 000 cuartos
--   36 000 tarifas · ~720 000 ocupaciones · 200 000 reservas · 2 000 clientes
\set ON_ERROR_STOP on
\timing off
begin;
set local client_min_messages = warning;

\echo 'Llenando la base (tarda un par de minutos)…'
insert into auth.users (id, email)
select ('00000000-7e00-0000-0000-' || lpad(g::text, 12, '0'))::uuid, 'perf' || g || '@example.test'
  from generate_series(1, 2000) g;
update public.profiles set adult_confirmed_at = now()
 where id::text like '00000000-7e00-%';

insert into public.lodgings (id, name, district_id, address, latitude, longitude,
                             cleaning_minutes, status, created_by, has_parking)
select ('00000000-7e01-0000-0000-' || lpad(g::text, 12, '0'))::uuid,
       'Hostal ' || g, 1 + g % 50, 'Calle ' || g,
       -12.25 + random() * 0.35, -77.15 + random() * 0.25, 30, 'published',
       '00000000-7e00-0000-0000-000000000001', g % 3 = 0
  from generate_series(1, 3000) g;

insert into public.room_types (id, lodging_id, name, has_jacuzzi)
select ('00000000-7e02-0000-' || lpad(l::text, 4, '0') || '-' || lpad(t::text, 12, '0'))::uuid,
       ('00000000-7e01-0000-0000-' || lpad(l::text, 12, '0'))::uuid,
       'Tipo ' || t, t = 3
  from generate_series(1, 3000) l, generate_series(1, 3) t;

insert into public.rates (room_type_id, lodging_id, block_hours, price_cents)
select rt.id, rt.lodging_id, b, 3000 + b * 400 + (random() * 3000)::int
  from public.room_types rt, unnest(array[4, 6, 12, 24]) b
 where rt.id::text like '00000000-7e02-%';

insert into public.rooms (id, lodging_id, room_type_id, label)
select gen_random_uuid(), rt.lodging_id, rt.id, right(rt.id::text, 1) || '0' || r
  from public.room_types rt, generate_series(1, 4) r
 where rt.id::text like '00000000-7e02-%';

-- Ocupaciones sin cruces: cada cuarto, un bloque de 4 h cada 30 h, desde
-- hace 20 días hasta dentro de 5.
insert into public.room_occupancy (room_id, lodging_id, kind, period)
select u.id, u.lodging_id, 'walk_in',
       tstzrange(date_trunc('hour', now()) - interval '20 days' + k * interval '30 hours'
                   + (abs(hashtext(u.id::text)) % 24) * interval '1 hour',
                 date_trunc('hour', now()) - interval '20 days' + k * interval '30 hours'
                   + (abs(hashtext(u.id::text)) % 24) * interval '1 hour' + interval '4 hours 30 minutes')
  from public.rooms u, generate_series(0, 19) k
 where u.lodging_id::text like '00000000-7e01-%';

insert into public.bookings (code, customer_id, lodging_id, room_type_id, room_id, block_hours,
                             arrival_at, departure_at, status, room_price_cents, total_cents,
                             idempotency_key, paid_at)
select chr(80 + g / 100000) || lpad((g % 100000)::text, 5, '0'),
       ('00000000-7e00-0000-0000-' || lpad((1 + g % 2000)::text, 12, '0'))::uuid,
       u.lodging_id, u.room_type_id, u.id, 4,
       now() - (g % 400) * interval '1 hour', now() - (g % 400) * interval '1 hour' + interval '4 hours',
       (array['completed', 'cancelled', 'confirmed', 'expired'])[1 + g % 4],
       4500, 4500, gen_random_uuid(), now()
  from generate_series(1, 200000) g
  join lateral (select * from public.rooms r
                 where r.lodging_id = ('00000000-7e01-0000-0000-' || lpad((1 + g % 3000)::text, 12, '0'))::uuid
                 limit 1) u on true;

analyze;

-- Mide una consulta: la corre varias veces y guarda el promedio y el máximo.
create temp table perf_results (name text, avg_ms numeric, max_ms numeric, limit_ms numeric);
grant all on perf_results to anon, authenticated;
create function pg_temp.measure(p_name text, p_sql text, p_limit_ms numeric, p_runs int default 15)
returns void language plpgsql as $$
declare
  t0 timestamptz; ms numeric; total numeric := 0; worst numeric := 0;
begin
  execute p_sql;  -- en frío, no cuenta
  for i in 1..p_runs loop
    t0 := clock_timestamp();
    execute p_sql;
    ms := extract(epoch from clock_timestamp() - t0) * 1000;
    total := total + ms; worst := greatest(worst, ms);
  end loop;
  insert into perf_results values (p_name, round(total / p_runs, 1), round(worst, 1), p_limit_ms);
end $$;

\echo 'Midiendo…'
-- Sin cuenta, como la app en Explorar.
set local role anon;
select pg_temp.measure('Explorar: centro de Lima, 4 h, ahora',
  $q$ select count(*) from public.search_lodgings(-12.0464, -77.0428, now(), 4, null, null, null, false, false) $q$, 300);
select pg_temp.measure('Explorar: cerca de mí (5 km), 12 h, en 2 días',
  $q$ select count(*) from public.search_lodgings(-12.1211, -77.0297, now() + interval '2 days', 12, 5000, null, null, false, false) $q$, 300);
select pg_temp.measure('Explorar: distrito y filtros',
  $q$ select count(*) from public.search_lodgings(-12.0464, -77.0428, now(), 4, null, 21::smallint, 6000, true, true) $q$, 300);
select pg_temp.measure('Ficha del hostal: oferta por tipo de cuarto',
  $q$ select public.get_lodging_offer('00000000-7e01-0000-0000-000000001500', now() + interval '3 hours', 4) $q$, 50);
select pg_temp.measure('Cotizar una reserva',
  $q$ select public.get_quote('00000000-7e02-0000-1500-000000000001', now() + interval '3 hours', 4, '[]') $q$, 50);
reset role;

-- Cliente con sesión: Mis reservas (la consulta de la app).
select set_config('request.jwt.claims', '{"sub":"00000000-7e00-0000-0000-000000000007","role":"authenticated"}', true);
set local role authenticated;
select pg_temp.measure('Mis reservas (100 reservas de la cuenta)',
  $q$ select count(*) from (select * from public.bookings where customer_id = '00000000-7e00-0000-0000-000000000007' order by arrival_at desc limit 50) b $q$, 50);
reset role;

-- Dueño: tablero de recepción e ingresos.
select set_config('request.jwt.claims', '{"sub":"00000000-7e00-0000-0000-000000000001","role":"authenticated"}', true);
insert into public.lodging_members (lodging_id, user_id, role)
values ('00000000-7e01-0000-0000-000000001500', '00000000-7e00-0000-0000-000000000001', 'owner')
on conflict do nothing;
set local role authenticated;
select pg_temp.measure('Recepción: tablero de hoy',
  $q$ select public.host_today('00000000-7e01-0000-0000-000000001500') $q$, 100);
select pg_temp.measure('Ingresos del hostal',
  $q$ select public.lodging_earnings('00000000-7e01-0000-0000-000000001500') $q$, 100);
reset role;

-- Administrador: resumen y liquidaciones.
insert into private.admins (user_id) values ('00000000-7e00-0000-0000-000000000002');
select set_config('request.jwt.claims', '{"sub":"00000000-7e00-0000-0000-000000000002","role":"authenticated"}', true);
set local role authenticated;
select pg_temp.measure('Panel: resumen', $q$ select public.admin_overview() $q$, 500, 5);
select pg_temp.measure('Panel: liquidaciones pendientes', $q$ select count(*) from public.admin_pending_payouts() $q$, 1000, 5);
reset role;

\echo ''
select name as "Consulta", avg_ms as "Promedio (ms)", max_ms as "Peor (ms)", limit_ms as "Límite (ms)",
       case when max_ms <= limit_ms then 'bien' else 'LENTA' end as "Resultado"
  from perf_results;
select case when bool_and(max_ms <= limit_ms) then 'PERF: todas dentro del límite'
            else 'PERF: hay consultas lentas' end as "Resumen"
  from perf_results;

-- Si alguna se pasó del límite, el comando termina con error (lo usa la
-- automatización de GitHub).
do $$ begin
  if exists (select 1 from perf_results where max_ms > limit_ms) then
    raise exception 'PERF: hay consultas lentas';
  end if;
end $$;

rollback;
