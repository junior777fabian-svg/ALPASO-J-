-- Auditoría general de seguridad (parte 7C). A diferencia de las demás
-- pruebas, no revisa una función en particular: recorre todo lo que existe,
-- así que también vigila lo que se agregue después.
begin;
select plan(7);

select is(
  (select coalesce(array_agg(schemaname || '.' || tablename order by schemaname || '.' || tablename), '{}')
     from pg_tables
    where schemaname in ('public', 'private') and not rowsecurity),
  '{}'::text[],
  'todas las tablas tienen reglas por fila (RLS) encendidas');

select is(
  (select coalesce(array_agg(n.nspname || '.' || p.proname order by n.nspname || '.' || p.proname), '{}')
     from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where n.nspname in ('public', 'private') and p.prosecdef
      and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) c
                       where c like 'search_path=%')),
  '{}'::text[],
  'toda función con privilegios fija su search_path');

select is(
  (select coalesce(array_agg(p.proname::text order by p.proname::text), '{}')
     from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public' and has_function_privilege('public', p.oid, 'execute')),
  '{}'::text[],
  'ninguna función queda abierta a todos por omisión');

select is(
  (select coalesce(array_agg(table_schema || '.' || table_name || ':' || privilege_type order by table_schema || '.' || table_name || ':' || privilege_type), '{}')
     from information_schema.role_table_grants
    where grantee = 'anon' and table_schema in ('public', 'private')
      and privilege_type in ('INSERT', 'UPDATE', 'DELETE', 'TRUNCATE')),
  '{}'::text[],
  'sin cuenta no se escribe directo en ninguna tabla');

select is(
  (select coalesce(array_agg(p.proname::text order by p.proname::text), '{}')
     from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public' and has_function_privilege('anon', p.oid, 'execute')),
  array['get_lodging_offer', 'get_lodging_reviews', 'get_public_settings', 'get_quote',
        'report_client_error', 'search_lodgings', 'submit_complaint'],
  'sin cuenta solo se buscan hostales, se cotiza, se leen comentarios, se registra un reclamo y se informa un error de la app');

select is(
  (select coalesce(array_agg(table_schema || '.' || table_name order by table_schema || '.' || table_name), '{}')
     from information_schema.role_table_grants
    where grantee in ('anon', 'authenticated') and table_schema = 'private'),
  '{}'::text[],
  'el esquema private no da acceso a ninguna tabla');

select is(
  (select count(*)::int from pg_views where schemaname = 'public'),
  0,
  'no hay vistas públicas que se salten las reglas por fila');

select * from finish();
rollback;
