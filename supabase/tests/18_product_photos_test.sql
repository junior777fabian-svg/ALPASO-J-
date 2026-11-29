-- Foto de cada extra (parte 8D): solo el dueño la pone, en la carpeta de su
-- hostal, y el archivo debe existir.
begin;
select plan(6);

insert into auth.users (id, email) values
  ('11111111-8d00-0000-0000-000000000001', 'ana8d@example.test'),
  ('11111111-8d00-0000-0000-000000000002', 'luis8d@example.test');
update public.profiles set adult_confirmed_at = now() where id::text like '11111111-8d00-%';

create function pg_temp.act_as(p_id text) returns void language sql as $$
  select set_config('request.jwt.claims',
    json_build_object('sub', p_id, 'role', 'authenticated')::text, true);
$$;
create temp table ids (name text primary key, id uuid) on commit drop;
grant all on ids to authenticated;

select pg_temp.act_as('11111111-8d00-0000-0000-000000000001');
set local role authenticated;
insert into ids values ('sol', public.create_lodging(
  'Hostal Fotos 8D', 21::smallint, 'Av. Larco 88', '', -12.12, -77.03));
insert into public.products (lodging_id, name, category, price_cents)
values ((select id from ids where name = 'sol'), 'Gaseosa', 'drinks', 400);
insert into ids select 'gaseosa', id from public.products where lodging_id = (select id from ids where name = 'sol');
insert into storage.objects (bucket_id, name)
values ('lodging-photos', (select id from ids where name = 'sol')::text || '/gaseosa.jpg');

select throws_ok(
  $$ update public.products set photo_path = (select id from ids where name = 'sol')::text || '/no-existe.jpg'
      where id = (select id from ids where name = 'gaseosa') $$,
  '23503', 'photo_not_uploaded', 'la foto solo apunta a un archivo ya subido');
reset role;
-- El archivo existe, pero en la carpeta de otro hostal.
insert into storage.objects (bucket_id, name) values ('lodging-photos', 'otro-hostal/gaseosa.jpg');
select pg_temp.act_as('11111111-8d00-0000-0000-000000000001');
set local role authenticated;
select throws_ok(
  $$ update public.products set photo_path = 'otro-hostal/gaseosa.jpg'
      where id = (select id from ids where name = 'gaseosa') $$,
  '23514', null, 'la foto tiene que estar en la carpeta de su hostal');
select lives_ok(
  $$ update public.products set photo_path = (select id from ids where name = 'sol')::text || '/gaseosa.jpg'
      where id = (select id from ids where name = 'gaseosa') $$,
  'la dueña pone la foto del extra');
select lives_ok(
  $$ update public.products set photo_path = null where id = (select id from ids where name = 'gaseosa') $$,
  'y la puede quitar');
update public.products set photo_path = (select id from ids where name = 'sol')::text || '/gaseosa.jpg'
 where id = (select id from ids where name = 'gaseosa');
reset role;

select pg_temp.act_as('11111111-8d00-0000-0000-000000000002');
set local role authenticated;
update public.products set photo_path = null where id = (select id from ids where name = 'gaseosa');
reset role;
select isnt((select photo_path from public.products where id = (select id from ids where name = 'gaseosa')),
  null, 'otra cuenta no cambia la foto de un extra ajeno');

select pg_temp.act_as('11111111-8d00-0000-0000-000000000001');
set local role authenticated;
select throws_ok(
  $$ update public.products set price_cents = 1, photo_path = null
      where id = (select id from ids where name = 'gaseosa') $$,
  '23514', null, 'las demás reglas del producto siguen igual');
reset role;

select * from finish();
rollback;
