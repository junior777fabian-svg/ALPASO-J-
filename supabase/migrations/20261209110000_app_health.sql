-- Al Paso — versión mínima de la app y registro de errores (parte 9E)
--
-- docs/ANTES-DEL-APK.md, F5 y T1.
--
--   · min_app_build: una app con un número de compilación menor muestra
--     "Actualiza Al Paso" y no deja seguir. update_url: dónde se descarga la
--     versión nueva; vacía, la app pide el APK a quien invitó a probar. Se
--     cambian con una migración, como el resto de la configuración, en la
--     misma que cambia el servidor de una forma que las apps viejas no
--     entienden.
--   · Registro de errores propio. La app envía sus errores inesperados, ya
--     sin datos personales, a private.client_errors. Los errores iguales se
--     juntan en una fila con su cuenta. El panel los lista y los marca como
--     resueltos; si reaparecen en una compilación más nueva, se reabren. No
--     hace falta una cuenta externa; Sentry queda como opción para después.
--   · Cualquiera puede informar un error, también sin cuenta (Explorar no la
--     pide). Por eso hay topes: textos cortados, como mucho 200 errores
--     nuevos por hora y 5000 filas; las que no se repiten en 90 días se
--     borran solas.
--
-- Qué crea:
--   · app_settings: min_app_build, update_url (públicas)
--   · private.client_errors
--   · public.report_client_error()          la app informa un error
--   · public.admin_list_client_errors()     el panel los lista
--   · public.admin_resolve_client_error()   el panel marca uno como resuelto

insert into private.app_settings (key, value, is_public, description) values
  ('min_app_build', '1', true,
   'Número de compilación mínimo de la app. Una app con uno menor pide actualizar.'),
  ('update_url', '""', true,
   'Dónde se descarga la versión nueva de la app. Vacío: la app pide el APK a quien invitó a probar.');

-- ──────────────────────────────────────────────────────────── errores
create table private.client_errors (
  -- md5 del mensaje y del comienzo de la pila: identifica errores iguales.
  fingerprint text primary key,
  message text not null check (char_length(message) between 1 and 500),
  stack text not null default '' check (char_length(stack) <= 4000),
  platform text not null check (platform in ('android', 'ios', 'web', 'other')),
  -- La compilación más nueva en la que apareció.
  app_build integer not null check (app_build >= 0),
  occurrences integer not null default 1 check (occurrences >= 1),
  first_seen_at timestamptz not null default now(),
  last_seen_at timestamptz not null default now(),
  resolved_at timestamptz,
  resolved_by uuid references auth.users (id) on delete set null
);

comment on table private.client_errors is
  'Errores inesperados de la app, sin datos personales, agrupados por huella (parte 9E).';

create index client_errors_first_seen_idx on private.client_errors (first_seen_at);

alter table private.client_errors enable row level security;
revoke all on table private.client_errors from public, anon, authenticated;

create function public.report_client_error(p_message text, p_stack text, p_platform text, p_app_build integer)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_message text := left(btrim(coalesce(p_message, '')), 500);
  v_stack text := left(coalesce(p_stack, ''), 4000);
  v_platform text := case when p_platform in ('android', 'ios', 'web') then p_platform else 'other' end;
  v_build integer := greatest(coalesce(p_app_build, 0), 0);
  v_fingerprint text;
begin
  if v_message = '' then
    return;
  end if;
  v_fingerprint := md5(v_message || '|' || left(v_stack, 600));

  update private.client_errors e
     set occurrences = e.occurrences + 1,
         last_seen_at = now(),
         platform = v_platform,
         -- Un error resuelto que aparece en una compilación más nueva se
         -- reabre; en las viejas, que ya no se corrigen, no.
         resolved_at = case when v_build > e.app_build then null else e.resolved_at end,
         resolved_by = case when v_build > e.app_build then null else e.resolved_by end,
         app_build = greatest(e.app_build, v_build)
   where e.fingerprint = v_fingerprint;
  if found then
    return;
  end if;

  delete from private.client_errors where last_seen_at < now() - interval '90 days';
  if (select count(*) from private.client_errors where first_seen_at > now() - interval '1 hour') >= 200
     or (select count(*) from private.client_errors) >= 5000 then
    return;
  end if;

  insert into private.client_errors (fingerprint, message, stack, platform, app_build)
  values (v_fingerprint, v_message, v_stack, v_platform, v_build)
  on conflict (fingerprint) do update
    set occurrences = private.client_errors.occurrences + 1, last_seen_at = now();
end;
$$;

comment on function public.report_client_error(text, text, text, integer) is
  'La app informa un error inesperado, ya sin datos personales. Errores iguales suman a la misma fila.';
revoke all on function public.report_client_error(text, text, text, integer) from public;
grant execute on function public.report_client_error(text, text, text, integer) to anon, authenticated;

create function public.admin_list_client_errors(p_only_open boolean default true)
returns setof private.client_errors
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_admin();
  return query select * from private.client_errors e
   where not p_only_open or e.resolved_at is null
   order by e.last_seen_at desc
   limit 200;
end;
$$;

comment on function public.admin_list_client_errors(boolean) is
  'Errores de la app, los más recientes primero. Solo administradores.';
revoke all on function public.admin_list_client_errors(boolean) from public, anon;
grant execute on function public.admin_list_client_errors(boolean) to authenticated, service_role;

create function public.admin_resolve_client_error(p_fingerprint text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.require_admin();
  update private.client_errors
     set resolved_at = now(), resolved_by = (select auth.uid())
   where fingerprint = p_fingerprint and resolved_at is null;
  if not found then
    raise exception 'error_not_found' using errcode = 'P0002';
  end if;
  perform private.audit('admin_resolve_client_error', 'client_errors', p_fingerprint);
end;
$$;

comment on function public.admin_resolve_client_error(text) is
  'Marca un error de la app como resuelto. Queda en el registro de acciones.';
revoke all on function public.admin_resolve_client_error(text) from public, anon;
grant execute on function public.admin_resolve_client_error(text) to authenticated, service_role;
