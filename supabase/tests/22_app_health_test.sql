-- Versión mínima de la app y registro de errores (parte 9E).
begin;
select plan(17);

insert into auth.users (id, email) values
  ('11111111-9e00-0000-0000-000000000001', 'admin9e@example.test'),
  ('11111111-9e00-0000-0000-000000000002', 'cliente9e@example.test');
insert into private.admins (user_id) values ('11111111-9e00-0000-0000-000000000001');

create function pg_temp.as_user(p_id text) returns void language sql as $$
  select set_config('request.jwt.claims',
    json_build_object('sub', p_id, 'role', 'authenticated')::text, true);
$$;

-- Versión mínima -----------------------------------------------------------

set local role anon;
select is((public.get_public_settings() ->> 'min_app_build')::integer, 1,
  'sin cuenta se lee la versión mínima');
select is(public.get_public_settings() ->> 'update_url', '',
  'y dónde descargar la nueva (vacío por ahora)');

-- Informar errores -----------------------------------------------------------

select lives_ok($$ select public.report_client_error('Bad state: prueba 9E',
  'package:alpaso/a.dart 1:1', 'android', 3) $$, 'sin cuenta se puede informar un error');
select lives_ok($$ select public.report_client_error('   ', '', 'android', 3) $$,
  'un mensaje vacío se ignora sin fallar');
reset role;

select is((select occurrences from private.client_errors where message = 'Bad state: prueba 9E'), 1,
  'el error queda guardado una vez');
select is((select count(*)::integer from private.client_errors where message = ''), 0,
  'el vacío no se guarda');

select pg_temp.as_user('11111111-9e00-0000-0000-000000000002');
set local role authenticated;
select lives_ok($$ select public.report_client_error('Bad state: prueba 9E',
  'package:alpaso/a.dart 1:1', 'ios', 3) $$, 'con cuenta también se puede');
select throws_ok($$ select * from private.client_errors $$, '42501', null,
  'nadie fuera del servidor lee la tabla');
select throws_ok($$ select * from public.admin_list_client_errors() $$, '42501', null,
  'un cliente no ve la lista de errores');
reset role;

select is((select occurrences from private.client_errors where message = 'Bad state: prueba 9E'), 2,
  'el mismo error suma a la misma fila');
select is((select platform from private.client_errors where message = 'Bad state: prueba 9E'), 'ios',
  'con la plataforma de la última vez');

set local role anon;
select public.report_client_error(repeat('x', 900), repeat('y', 9000), 'consola', -5);
reset role;
select is((select char_length(message) || '/' || char_length(stack) || '/' || platform || '/' || app_build
             from private.client_errors where message like 'xxx%'),
  '500/4000/other/0', 'los textos largos se cortan y lo desconocido se normaliza');

-- Panel ----------------------------------------------------------------------

select pg_temp.as_user('11111111-9e00-0000-0000-000000000001');
set local role authenticated;
select ok(exists (select 1 from public.admin_list_client_errors() where message = 'Bad state: prueba 9E'),
  'el administrador ve el error');
select lives_ok($$ select public.admin_resolve_client_error(
  (select fingerprint from public.admin_list_client_errors() where message = 'Bad state: prueba 9E')) $$,
  'y lo marca como resuelto');
select ok(not exists (select 1 from public.admin_list_client_errors() where message = 'Bad state: prueba 9E'),
  'un error resuelto sale de la lista de abiertos');
reset role;

-- Reaparece en la misma compilación: sigue resuelto. En una más nueva: se reabre.
set local role anon;
select public.report_client_error('Bad state: prueba 9E', 'package:alpaso/a.dart 1:1', 'android', 3);
reset role;
select ok((select resolved_at is not null from private.client_errors where message = 'Bad state: prueba 9E'),
  'en la misma compilación sigue resuelto');
set local role anon;
select public.report_client_error('Bad state: prueba 9E', 'package:alpaso/a.dart 1:1', 'android', 4);
reset role;
select ok((select resolved_at is null and app_build = 4 from private.client_errors
            where message = 'Bad state: prueba 9E'),
  'en una compilación más nueva se reabre');

select * from finish();
rollback;
