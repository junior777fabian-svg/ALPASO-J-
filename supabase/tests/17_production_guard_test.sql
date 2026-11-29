-- En producción no se aceptan conectores demo (parte 8B).
begin;
select plan(10);

select is((public.get_public_settings() ->> 'environment'), 'demo',
  'el entorno local es demo, y la app puede leerlo');
select is(private.is_production(), false, 'no es producción');

select throws_ok($$ update private.app_settings set value = '"production"' where key = 'environment' $$,
  '23514', 'demo_connector_in_production', 'no se pasa a producción con conectores demo');
select throws_ok($$ update private.app_settings set value = '"prueba"' where key = 'environment' $$,
  '22023', 'invalid_environment', 'el entorno es demo o production');
select throws_ok($$ delete from private.app_settings where key = 'payments_provider' $$,
  '23514', 'setting_required', 'los ajustes de conectores no se borran');

-- Primero los conectores reales, después el entorno.
update private.app_settings set value = '"culqi"' where key = 'payments_provider';
update private.app_settings set value = '"sms"' where key = 'otp_provider';
select lives_ok($$ update private.app_settings set value = '"production"' where key = 'environment' $$,
  'con conectores reales sí se pasa a producción');
select is(private.is_production(), true, 'ahora es producción');

select throws_ok($$ update private.app_settings set value = '"demo"' where key = 'payments_provider' $$,
  '23514', 'demo_connector_in_production', 'en producción no se vuelve a la pasarela demo');

-- Y las funciones demo se niegan.
insert into auth.users (id, email) values ('22222222-8b00-0000-0000-000000000001', 'cli8b@example.test');
select set_config('request.jwt.claims',
  '{"sub":"22222222-8b00-0000-0000-000000000001","role":"authenticated"}', true);
set local role authenticated;
select throws_ok($$ select public.demo_gateway_complete(gen_random_uuid(), true) $$,
  '42501', 'demo_gateway_disabled', 'la pasarela demo no funciona en producción');
select throws_ok($$ select public.request_phone_code('987650099') $$,
  '55000', 'otp_provider_not_ready', 'ni el código demo del celular');
reset role;

select * from finish();
rollback;
