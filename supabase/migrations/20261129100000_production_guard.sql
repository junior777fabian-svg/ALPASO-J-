-- Al Paso — el servidor de producción no acepta conectores demo (parte 8B)
--
-- AGENTS.md: "Los conectores demo llevan rótulo visible y no pueden
-- activarse en producción." Hasta ahora lo cuidaba sobre todo la app. Ahora
-- lo impide la base:
--   · Ajuste nuevo `environment`: 'demo' (local y entorno demo) o
--     'production' (el servidor de las tiendas). Es público.
--   · Con environment = 'production', `payments_provider` y `otp_provider`
--     no pueden ser 'demo'. Para pasar a producción primero se configuran
--     los conectores reales y después el entorno.
--   · Esos tres ajustes no se pueden borrar: las funciones usan 'demo' como
--     valor por omisión si faltaran.
-- Con conectores reales, la pasarela demo y el código 123456 ya se niegan a
-- funcionar (demo_gateway_complete y request_phone_code lo revisan).

insert into private.app_settings (key, value, is_public, description) values
  ('environment', '"demo"', true,
   'demo o production. En production no se aceptan conectores demo.');

create function private.guard_connectors()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_environment text;
  v_payments text;
  v_otp text;
begin
  if tg_op = 'DELETE' then
    if old.key in ('environment', 'payments_provider', 'otp_provider') then
      raise exception 'setting_required' using errcode = '23514',
        detail = old.key || ' no se puede borrar';
    end if;
    return old;
  end if;

  -- Cómo quedaría la configuración con este cambio.
  select coalesce(max(case when key = 'environment' then value #>> '{}' end), 'demo'),
         coalesce(max(case when key = 'payments_provider' then value #>> '{}' end), 'demo'),
         coalesce(max(case when key = 'otp_provider' then value #>> '{}' end), 'demo')
    into v_environment, v_payments, v_otp
    from (select s.key, s.value from private.app_settings s where s.key <> new.key
          union all select new.key, new.value) x;

  if v_environment not in ('demo', 'production') then
    raise exception 'invalid_environment' using errcode = '22023';
  end if;
  if v_environment = 'production' and 'demo' in (v_payments, v_otp) then
    raise exception 'demo_connector_in_production' using errcode = '23514',
      detail = 'payments_provider=' || v_payments || ', otp_provider=' || v_otp;
  end if;
  return new;
end;
$$;
revoke all on function private.guard_connectors() from public, anon, authenticated;

create trigger app_settings_guard_connectors
  before insert or update or delete on private.app_settings
  for each row execute function private.guard_connectors();

create function private.is_production()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce((select value #>> '{}' from private.app_settings where key = 'environment'), 'demo')
         = 'production';
$$;
revoke all on function private.is_production() from public, anon, authenticated;
