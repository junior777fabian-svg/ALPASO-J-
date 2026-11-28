-- Al Paso — el límite de intentos del código del celular (parte 7C)
--
-- Error que corrige: verify_phone_code sumaba el intento fallido y en la
-- misma transacción lanzaba 'wrong_code'. El error deshacía la suma, así que
-- el contador nunca pasaba de 0 y se podían probar códigos sin límite. La
-- prueba anterior no lo veía porque ponía el contador en 5 a mano.
--
-- Ahora, con un código equivocado la función guarda el intento y devuelve
-- nulo, sin lanzar error. La app trata el nulo como "código incorrecto". Con
-- 5 intentos fallidos, el código se agota igual que antes.

create or replace function public.verify_phone_code(p_code text)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_row private.phone_codes;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  select * into v_row from private.phone_codes where user_id = v_user_id for update;
  if not found or v_row.expires_at < now() then
    raise exception 'code_expired' using errcode = 'P0002';
  end if;
  if v_row.attempts >= 5 then
    raise exception 'too_many_attempts' using errcode = '54000';
  end if;
  if v_row.code_hash <> extensions.crypt(btrim(coalesce(p_code, '')), v_row.code_hash) then
    -- Sin lanzar error: así el intento queda guardado.
    update private.phone_codes set attempts = attempts + 1 where user_id = v_user_id;
    return null;
  end if;

  update public.profiles set phone = v_row.phone, phone_verified_at = now() where id = v_user_id;
  delete from private.phone_codes where user_id = v_user_id;
  return v_row.phone;
exception
  when unique_violation then
    raise exception 'phone_in_use' using errcode = '23505';
end;
$$;

comment on function public.verify_phone_code(text) is
  'Comprueba el código y deja el celular verificado. Devuelve nulo si el código es incorrecto (el intento queda contado).';
