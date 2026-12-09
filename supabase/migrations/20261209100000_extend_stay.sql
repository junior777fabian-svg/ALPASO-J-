-- Al Paso — agregar horas a una estadía en curso (parte 9D)
--
-- docs/ANTES-DEL-APK.md, F6.
--
-- El cliente que ya está en el cuarto pasa a un bloque más largo de su tipo
-- de cuarto (por ejemplo, de 4 a 6 horas) y paga la diferencia.
--   · Se ofrecen los bloques más largos que el tipo de cuarto vende. El
--     precio es la tarifa vigente del bloque nuevo menos lo que ya pagó por
--     el cuarto; si no queda diferencia, ese bloque no se ofrece.
--   · El mismo cuarto tiene que estar libre después de la salida, con su
--     limpieza. Mientras se paga, ese tiempo queda retenido (hold_minutes).
--   · Al pagar, la reserva cambia su bloque, su hora de salida y su total, y
--     la ocupación del cuarto se alarga. El pago es un cobro más de la
--     reserva (payments.extension_id), así que entra solo en ventas,
--     comisión y liquidación, que ya suman todos los cobros.
--   · Si el pago llega tarde (la retención venció o la estadía terminó), se
--     devuelve completo, igual que con una reserva.
--   · La salida automática espera mientras haya un pago de horas en curso.
--   · Avisos nuevos: al cliente (booking_extended) y al personal del hostal
--     (host_booking_extended).
--   · No se agregan horas si el hostal pausó sus reservas (parte 9C).
--
-- Qué crea o cambia:
--   · public.booking_extensions          cada pedido de horas, con su estado
--   · payments.extension_id, room_occupancy.extension_id
--   · public.get_extension_options()     bloques que se pueden agregar y su precio
--   · public.request_extension()         retiene el tiempo extra, todo o nada
--   · public.start_extension_payment()   abre (o reanuda) su cobro
--   · private.apply_payment_event()      también aplica el pago de horas
--   · private.add_refund()               reparte un reembolso entre los cobros
--   · private.expire_pending_bookings()  también vence las horas sin pagar
--   · private.run_stay_transitions()     no cierra una estadía con horas por pagar

-- ──────────────────────────────────────────────────────────── pedidos
create table public.booking_extensions (
  id uuid primary key default gen_random_uuid(),
  booking_id uuid not null references public.bookings (id),
  from_block_hours smallint not null,
  to_block_hours smallint not null,
  -- Hora de salida con el bloque nuevo.
  departure_at timestamptz not null,
  -- Lo que se cobra: la diferencia, calculada por el servidor.
  amount_cents integer not null check (amount_cents > 0),
  status text not null default 'pending_payment'
    check (status in ('pending_payment', 'paid', 'expired', 'cancelled')),
  hold_expires_at timestamptz not null,
  paid_at timestamptz,
  -- Para que reintentar no cree dos pedidos.
  idempotency_key uuid not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (to_block_hours > from_block_hours),
  unique (booking_id, idempotency_key)
);

comment on table public.booking_extensions is
  'Horas agregadas a una estadía en curso (parte 9D). Solo cambian por funciones del servidor.';

-- Un solo pedido sin pagar por reserva.
create unique index booking_extensions_one_pending_idx on public.booking_extensions (booking_id)
  where status = 'pending_payment';
create index booking_extensions_pending_idx on public.booking_extensions (hold_expires_at)
  where status = 'pending_payment';

create trigger booking_extensions_set_updated_at
  before update on public.booking_extensions
  for each row execute function private.set_updated_at();

alter table public.booking_extensions enable row level security;
revoke all on table public.booking_extensions from public, anon, authenticated;
grant select on table public.booking_extensions to authenticated;
-- Como la reserva: el cliente, el personal del hostal y el admin.
create policy booking_extensions_select on public.booking_extensions for select to authenticated
  using ((select private.can_see_booking(booking_id)));

-- El cobro de unas horas es un cobro más de la reserva.
alter table public.payments
  add column extension_id uuid references public.booking_extensions (id);
drop index public.payments_one_active_idx;
create unique index payments_one_active_idx on public.payments (booking_id)
  where status in ('pending', 'paid') and extension_id is null;
create unique index payments_one_active_extension_idx on public.payments (extension_id)
  where status in ('pending', 'paid') and extension_id is not null;

-- La retención del tiempo extra apunta a su pedido.
alter table public.room_occupancy
  add column extension_id uuid references public.booking_extensions (id);
create unique index room_occupancy_extension_idx on public.room_occupancy (extension_id)
  where extension_id is not null;

-- Avisos nuevos.
alter table public.notifications drop constraint notifications_kind_check;
alter table public.notifications add constraint notifications_kind_check check (kind in (
  'booking_confirmed', 'booking_cancelled', 'booking_expired', 'booking_no_show',
  'booking_reminder', 'refund', 'host_new_booking', 'host_booking_cancelled',
  'booking_extended', 'host_booking_extended'));

-- ───────────────────────────────────────────────────────────── auxiliares
-- Cierra el pedido sin pagar de una reserva, si hay: libera su tiempo y
-- cierra su cobro abierto.
create function private.close_pending_extension(p_booking_id uuid, p_status text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_ext record;
begin
  for v_ext in
    select e.id from public.booking_extensions e
     where e.booking_id = p_booking_id and e.status = 'pending_payment'
     for update
  loop
    update public.booking_extensions set status = p_status where id = v_ext.id;
    delete from public.room_occupancy where extension_id = v_ext.id;
    update public.payments set status = 'failed'
     where extension_id = v_ext.id and status = 'pending';
  end loop;
end;
$$;
revoke all on function private.close_pending_extension(uuid, text) from public, anon, authenticated;

-- ¿Está libre el cuarto en este rango, sin contar lo que ya retuvo esta
-- misma reserva para agregar horas?
create function private.extension_range_free(p_booking_id uuid, p_room_id uuid, p_range tstzrange)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select not exists (
    select 1 from public.room_occupancy o
     where o.room_id = p_room_id
       and o.period && p_range
       and (o.kind <> 'hold' or o.expires_at > now())
       and o.booking_id is distinct from p_booking_id
       and not exists (
         select 1 from public.booking_extensions e
          where e.id = o.extension_id and e.booking_id = p_booking_id)
  );
$$;
revoke all on function private.extension_range_free(uuid, uuid, tstzrange) from public, anon, authenticated;

-- ────────────────────────────────────────────────────────────── opciones
create function public.get_extension_options(p_booking_id uuid)
returns table (block_hours smallint, extra_hours integer, price_cents integer,
               departure_at timestamptz, is_available boolean)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_booking public.bookings;
  v_lodging public.lodgings;
  v_upper timestamptz;
begin
  select * into v_booking from public.bookings
   where id = p_booking_id and customer_id = (select auth.uid());
  if not found then
    raise exception 'booking_not_found' using errcode = 'P0002';
  end if;
  if v_booking.status <> 'checked_in' or now() >= v_booking.departure_at then
    raise exception 'invalid_status' using errcode = '55000';
  end if;
  select * into v_lodging from public.lodgings where id = v_booking.lodging_id;
  if private.bookings_paused(v_lodging.id) then
    raise exception 'lodging_paused' using errcode = 'P0001';
  end if;
  select upper(o.period) into v_upper from public.room_occupancy o
   where o.booking_id = v_booking.id;

  return query
  select r.block_hours,
         (r.block_hours - v_booking.block_hours)::integer,
         r.price_cents - v_booking.room_price_cents,
         v_booking.arrival_at + make_interval(hours => r.block_hours),
         v_upper is not null and private.extension_range_free(
           v_booking.id, v_booking.room_id,
           tstzrange(v_upper,
                     greatest(v_booking.arrival_at
                                + make_interval(hours => r.block_hours, mins => v_lodging.cleaning_minutes),
                              v_upper + interval '1 minute'),
                     '[)'))
    from public.rates r
    join public.room_types t on t.id = r.room_type_id and t.is_active
   where r.room_type_id = v_booking.room_type_id
     and r.block_hours > v_booking.block_hours
     and r.price_cents > v_booking.room_price_cents
     and v_lodging.status = 'published'
   order by r.block_hours;
end;
$$;

comment on function public.get_extension_options(uuid) is
  'Bloques más largos que el cliente puede pedir durante su estadía, con la diferencia a pagar y si el cuarto sigue libre.';
revoke all on function public.get_extension_options(uuid) from public, anon;
grant execute on function public.get_extension_options(uuid) to authenticated;

-- ───────────────────────────────────────────────────────────────── pedir
create function public.request_extension(
  p_booking_id uuid,
  p_block_hours integer,
  p_idempotency_key uuid
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_booking public.bookings;
  v_lodging public.lodgings;
  v_ext public.booking_extensions;
  v_price integer;
  v_upper timestamptz;
  v_departure timestamptz;
  v_range tstzrange;
  v_hold_minutes integer := coalesce((private.setting('hold_minutes'))::integer, 10);
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if p_idempotency_key is null then
    raise exception 'idempotency_key_required' using errcode = '22023';
  end if;

  select * into v_booking from public.bookings
   where id = p_booking_id and customer_id = v_user_id
   for update;
  if not found then
    raise exception 'booking_not_found' using errcode = 'P0002';
  end if;

  -- Reintento: el mismo pedido, sin crear otro.
  select * into v_ext from public.booking_extensions
   where booking_id = p_booking_id and idempotency_key = p_idempotency_key;
  if found then
    return jsonb_build_object('extension_id', v_ext.id, 'status', v_ext.status,
                              'amount_cents', v_ext.amount_cents,
                              'block_hours', v_ext.to_block_hours,
                              'departure_at', v_ext.departure_at,
                              'hold_expires_at', v_ext.hold_expires_at);
  end if;

  if (select p.is_blocked from public.profiles p where p.id = v_user_id) then
    raise exception 'account_blocked' using errcode = '42501';
  end if;
  if v_booking.status <> 'checked_in' or now() >= v_booking.departure_at then
    raise exception 'invalid_status' using errcode = '55000';
  end if;
  select * into v_lodging from public.lodgings where id = v_booking.lodging_id;
  if v_lodging.status <> 'published' then
    raise exception 'extension_not_available' using errcode = 'P0002';
  end if;
  if private.bookings_paused(v_lodging.id) then
    raise exception 'lodging_paused' using errcode = 'P0001';
  end if;

  select r.price_cents - v_booking.room_price_cents into v_price
    from public.rates r
    join public.room_types t on t.id = r.room_type_id and t.is_active
   where r.room_type_id = v_booking.room_type_id
     and r.block_hours = p_block_hours
     and r.block_hours > v_booking.block_hours;
  if v_price is null or v_price <= 0 then
    raise exception 'extension_not_available' using errcode = 'P0002';
  end if;

  -- Un pedido anterior sin pagar se reemplaza: la persona eligió otro.
  perform private.close_pending_extension(p_booking_id, 'cancelled');

  select upper(o.period) into v_upper from public.room_occupancy o
   where o.booking_id = v_booking.id;
  if v_upper is null then
    raise exception 'invalid_status' using errcode = '55000';
  end if;
  v_departure := v_booking.arrival_at + make_interval(hours => p_block_hours);
  v_range := tstzrange(
    v_upper,
    greatest(v_departure + make_interval(mins => v_lodging.cleaning_minutes),
             v_upper + interval '1 minute'),
    '[)');

  if not private.room_is_free(v_booking.room_id, v_range) then
    raise exception 'no_room_available' using errcode = '55000';
  end if;
  -- Retenciones vencidas de otros que todavía estén en ese tiempo.
  delete from public.room_occupancy o
   where o.room_id = v_booking.room_id and o.kind = 'hold' and o.expires_at <= now()
     and o.period && v_range;

  insert into public.booking_extensions (booking_id, from_block_hours, to_block_hours,
                                         departure_at, amount_cents, hold_expires_at,
                                         idempotency_key)
  values (v_booking.id, v_booking.block_hours, p_block_hours, v_departure, v_price,
          now() + make_interval(mins => v_hold_minutes), p_idempotency_key)
  returning * into v_ext;

  -- La restricción de exclusión es la última garantía contra cruces.
  insert into public.room_occupancy (room_id, lodging_id, kind, period, expires_at, extension_id)
  values (v_booking.room_id, v_lodging.id, 'hold', v_range, v_ext.hold_expires_at, v_ext.id);

  return jsonb_build_object('extension_id', v_ext.id, 'status', v_ext.status,
                            'amount_cents', v_ext.amount_cents,
                            'block_hours', v_ext.to_block_hours,
                            'departure_at', v_ext.departure_at,
                            'hold_expires_at', v_ext.hold_expires_at);
exception
  when exclusion_violation then
    raise exception 'no_room_available' using errcode = '55000';
end;
$$;

comment on function public.request_extension(uuid, integer, uuid) is
  'El cliente pide pasar a un bloque más largo durante su estadía: el servidor calcula la diferencia y retiene el tiempo extra mientras paga.';
revoke all on function public.request_extension(uuid, integer, uuid) from public, anon;
grant execute on function public.request_extension(uuid, integer, uuid) to authenticated;

-- ────────────────────────────────────────────────────────────────── pagar
create function public.start_extension_payment(p_extension_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_ext public.booking_extensions;
  v_payment public.payments;
  v_provider text := coalesce(private.setting('payments_provider') #>> '{}', 'demo');
begin
  perform private.expire_pending_bookings();
  select e.* into v_ext from public.booking_extensions e
    join public.bookings b on b.id = e.booking_id
   where e.id = p_extension_id and b.customer_id = (select auth.uid())
   for update of e;
  if not found then
    raise exception 'booking_not_found' using errcode = 'P0002';
  end if;
  if v_ext.status in ('expired', 'cancelled') then
    raise exception 'extension_expired' using errcode = '55000';
  end if;
  if v_ext.status <> 'pending_payment' then
    raise exception 'invalid_status' using errcode = '55000';
  end if;

  select * into v_payment from public.payments
   where extension_id = p_extension_id and status = 'pending';
  if not found then
    insert into public.payments (booking_id, provider, status, amount_cents, extension_id)
    values (v_ext.booking_id, v_provider, 'pending', v_ext.amount_cents, v_ext.id)
    returning * into v_payment;
  end if;

  return jsonb_build_object('payment_id', v_payment.id, 'provider', v_payment.provider,
                            'amount_cents', v_payment.amount_cents,
                            'hold_expires_at', v_ext.hold_expires_at);
end;
$$;

comment on function public.start_extension_payment(uuid) is
  'Abre (o reanuda) el cobro de unas horas agregadas en el conector activo.';
revoke all on function public.start_extension_payment(uuid) from public, anon;
grant execute on function public.start_extension_payment(uuid) to authenticated;

-- Aplica un pago de horas aprobado por el conector. Lo llama
-- apply_payment_event con el cobro ya bloqueado.
create function private.apply_extension_payment(p_payment public.payments)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_ext public.booking_extensions;
  v_booking public.bookings;
  v_hold public.room_occupancy;
  v_lodging_name text;
  v_type_name text;
  v_room text;
begin
  select * into v_ext from public.booking_extensions where id = p_payment.extension_id for update;
  select * into v_booking from public.bookings where id = v_ext.booking_id for update;
  update public.payments set status = 'paid' where id = p_payment.id;
  select * into v_hold from public.room_occupancy where extension_id = v_ext.id;

  if p_payment.status = 'pending' and v_ext.status = 'pending_payment'
     and v_booking.status = 'checked_in' and v_hold.id is not null then
    begin
      delete from public.room_occupancy where id = v_hold.id;
      update public.room_occupancy
         set period = tstzrange(lower(period), upper(v_hold.period), '[)')
       where booking_id = v_booking.id;
      update public.bookings
         set block_hours = v_ext.to_block_hours,
             departure_at = v_ext.departure_at,
             room_price_cents = room_price_cents + v_ext.amount_cents,
             total_cents = total_cents + v_ext.amount_cents
       where id = v_booking.id;
      update public.booking_extensions set status = 'paid', paid_at = now() where id = v_ext.id;
      perform private.log_booking(v_booking.id, 'checked_in', 'checked_in',
        'horas agregadas: de ' || v_ext.from_block_hours || ' h a ' || v_ext.to_block_hours || ' h');

      select l.name, t.name, u.label into v_lodging_name, v_type_name, v_room
        from public.lodgings l
        join public.room_types t on t.id = v_booking.room_type_id
        join public.rooms u on u.id = v_booking.room_id
       where l.id = v_booking.lodging_id;
      perform private.notify(v_booking.customer_id, 'booking_extended', 'Agregaste horas',
        v_lodging_name || ' · ahora sales ' || private.lima_when(v_ext.departure_at)
          || '. Pagaste ' || private.soles(v_ext.amount_cents) || '.',
        v_booking.id, v_booking.lodging_id);
      perform private.notify_lodging_staff(v_booking.lodging_id, null, 'host_booking_extended',
        'Horas agregadas',
        v_type_name || ' ' || v_room || ' · código ' || v_booking.code || ' · ahora sale '
          || private.lima_when(v_ext.departure_at),
        v_booking.id);
      return 'paid';
    exception
      when exclusion_violation then
        -- Algo ocupó el cuarto: no debería pasar con la retención. Se
        -- devuelve abajo.
        null;
    end;
  end if;

  -- Llegó tarde (la retención venció o la estadía ya terminó): se devuelve.
  insert into public.refunds (booking_id, payment_id, amount_cents, status, reason, processed_at)
  values (v_booking.id, p_payment.id, p_payment.amount_cents,
          case when p_payment.provider = 'demo' then 'processed' else 'pending' end,
          'pago tardío de horas agregadas',
          case when p_payment.provider = 'demo' then now() end);
  update public.payments set status = 'refunded' where id = p_payment.id;
  if v_ext.status = 'pending_payment' then
    update public.booking_extensions set status = 'expired' where id = v_ext.id;
  end if;
  delete from public.room_occupancy where extension_id = v_ext.id;
  return 'refunded';
end;
$$;
revoke all on function private.apply_extension_payment(public.payments) from public, anon, authenticated;

-- El aviso del conector, ahora también para el pago de horas. Igual al de
-- la parte 4A salvo el bloque marcado.
create or replace function private.apply_payment_event(
  p_payment_id uuid,
  p_provider_event_id text,
  p_paid boolean,
  p_payload jsonb default '{}'
)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_payment public.payments;
  v_booking public.bookings;
begin
  insert into public.payment_events (payment_id, provider_event_id, result, payload)
  values (p_payment_id, p_provider_event_id, case when p_paid then 'paid' else 'failed' end,
          coalesce(p_payload, '{}'))
  on conflict (provider_event_id) do nothing;
  if not found then
    -- Aviso repetido: no se vuelve a aplicar.
    select status into v_payment.status from public.payments where id = p_payment_id;
    return v_payment.status;
  end if;

  select * into v_payment from public.payments where id = p_payment_id for update;

  if not p_paid then
    if v_payment.status = 'pending' then
      update public.payments set status = 'failed' where id = p_payment_id;
    end if;
    return (select status from public.payments where id = p_payment_id);
  end if;

  -- Ya contado: no se cobra dos veces.
  if v_payment.status in ('paid', 'refunded') then
    return v_payment.status;
  end if;

  -- Parte 9D: el pago de unas horas agregadas.
  if v_payment.extension_id is not null then
    return private.apply_extension_payment(v_payment);
  end if;

  -- Desde aquí el dinero llegó. Si el cobro ya se había cerrado (la reserva
  -- venció o se canceló mientras se pagaba), se devuelve más abajo.
  select * into v_booking from public.bookings where id = v_payment.booking_id for update;

  update public.payments set status = 'paid' where id = p_payment_id;

  if v_payment.status = 'pending' and v_booking.status = 'pending_payment' and exists (
       select 1 from public.room_occupancy o where o.booking_id = v_booking.id) then
    update public.bookings
       set status = 'confirmed', paid_at = now(), hold_expires_at = null
     where id = v_booking.id;
    update public.room_occupancy set kind = 'booking', expires_at = null
     where booking_id = v_booking.id;
    perform private.log_booking(v_booking.id, 'pending_payment', 'confirmed', 'pago aprobado');
    return 'paid';
  end if;

  -- Llegó el pago de una reserva que ya venció o se canceló: se devuelve.
  insert into public.refunds (booking_id, payment_id, amount_cents, status, reason, processed_at)
  values (v_booking.id, p_payment_id, v_payment.amount_cents,
          case when v_payment.provider = 'demo' then 'processed' else 'pending' end,
          'pago tardío de una reserva ' || v_booking.status,
          case when v_payment.provider = 'demo' then now() end);
  update public.payments set status = 'refunded' where id = p_payment_id;
  return 'refunded';
end;
$$;
revoke all on function private.apply_payment_event(uuid, text, boolean, jsonb) from public, anon, authenticated;

-- Un reembolso ahora puede repartirse entre varios cobros de la reserva:
-- primero el de la reserva y después, si no alcanza, el de las horas
-- agregadas. Un extra que faltó se devuelve solo del cobro de la reserva,
-- que es el que lo pagó. Igual que antes, nunca se devuelve más de lo
-- cobrado.
create or replace function private.add_refund(
  p_booking_id uuid, p_amount integer, p_reason text, p_item_id uuid default null
)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_payment public.payments;
  v_left integer := greatest(coalesce(p_amount, 0), 0);
  v_amount integer;
  v_total integer := 0;
begin
  for v_payment in
    select * from public.payments
     where booking_id = p_booking_id and status in ('paid', 'refunded')
       and (p_item_id is null or extension_id is null)
     order by (extension_id is not null), created_at
     for update
  loop
    exit when v_left <= 0;
    v_amount := least(v_left, private.refundable_cents(v_payment.id));
    continue when v_amount <= 0;
    insert into public.refunds (booking_id, payment_id, amount_cents, status, reason,
                                processed_at, booking_item_id)
    values (p_booking_id, v_payment.id, v_amount,
            case when v_payment.provider = 'demo' then 'processed' else 'pending' end,
            coalesce(p_reason, ''),
            case when v_payment.provider = 'demo' then now() end, p_item_id);
    if private.refundable_cents(v_payment.id) = 0 then
      update public.payments set status = 'refunded' where id = v_payment.id;
    end if;
    v_left := v_left - v_amount;
    v_total := v_total + v_amount;
  end loop;
  return v_total;
end;
$$;
revoke all on function private.add_refund(uuid, integer, text, uuid) from public, anon, authenticated;

-- Vence las reservas sin pagar y, desde la parte 9D, también las horas
-- agregadas sin pagar. Igual a la de la parte 4A más el segundo bloque.
create or replace function private.expire_pending_bookings()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_count integer := 0;
  v_booking record;
  v_ext record;
begin
  for v_booking in
    select b.id from public.bookings b
     where b.status = 'pending_payment' and b.hold_expires_at < now()
     for update skip locked
  loop
    update public.bookings set status = 'expired' where id = v_booking.id;
    delete from public.room_occupancy where booking_id = v_booking.id;
    update public.payments set status = 'failed'
     where booking_id = v_booking.id and status = 'pending';
    perform private.log_booking(v_booking.id, 'pending_payment', 'expired', 'retención vencida');
    v_count := v_count + 1;
  end loop;

  for v_ext in
    select e.id from public.booking_extensions e
     where e.status = 'pending_payment' and e.hold_expires_at < now()
     for update skip locked
  loop
    update public.booking_extensions set status = 'expired' where id = v_ext.id;
    delete from public.room_occupancy where extension_id = v_ext.id;
    update public.payments set status = 'failed'
     where extension_id = v_ext.id and status = 'pending';
    v_count := v_count + 1;
  end loop;
  return v_count;
end;
$$;
revoke all on function private.expire_pending_bookings() from public, anon, authenticated;

-- "No llegó" y salida automática. Igual a la de la parte 5A, salvo que la
-- salida automática espera mientras haya un pago de horas en curso.
create or replace function private.run_stay_transitions()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_count integer := 0;
  v_booking record;
  v_wait integer := coalesce((private.setting('no_show_minutes'))::integer, 30);
begin
  for v_booking in
    select b.id from public.bookings b
     where b.status = 'confirmed'
       and now() > b.arrival_at + make_interval(mins => v_wait)
     for update skip locked
  loop
    update public.bookings set status = 'no_show' where id = v_booking.id;
    -- El cuarto se libera desde ya.
    update public.room_occupancy set period = tstzrange(lower(period), greatest(now(), lower(period) + interval '1 second'), '[)')
     where booking_id = v_booking.id;
    perform private.log_booking(v_booking.id, 'confirmed', 'no_show', 'no llegó a tiempo');
    v_count := v_count + 1;
  end loop;

  for v_booking in
    select b.id from public.bookings b
     where b.status = 'checked_in' and now() >= b.departure_at
       and not exists (
         select 1 from public.booking_extensions e
          where e.booking_id = b.id and e.status = 'pending_payment'
            and e.hold_expires_at > now())
     for update skip locked
  loop
    -- La ocupación ya incluye la limpieza: queda como estaba.
    update public.bookings set status = 'completed', checked_out_at = now() where id = v_booking.id;
    perform private.log_booking(v_booking.id, 'checked_in', 'completed', 'salida automática');
    -- Un pedido de horas que quedó sin pagar se cierra con la estadía.
    perform private.close_pending_extension(v_booking.id, 'expired');
    v_count := v_count + 1;
  end loop;
  return v_count;
end;
$$;
revoke all on function private.run_stay_transitions() from public, anon, authenticated;

-- Salida registrada por recepción. Igual a la corrección de la etapa 5,
-- salvo que primero cierra un pedido de horas sin pagar: su retención ya no
-- sirve y la limpieza que empieza ahora no debe chocar con ella.
create or replace function public.host_check_out(p_booking_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_booking public.bookings;
  v_cleaning smallint;
  v_start timestamptz;
begin
  select * into v_booking from public.bookings where id = p_booking_id for update;
  if not found then
    raise exception 'booking_not_found' using errcode = 'P0002';
  end if;
  perform private.require_staff(v_booking.lodging_id);
  if v_booking.status <> 'checked_in' then
    raise exception 'invalid_status' using errcode = '55000';
  end if;
  select cleaning_minutes into v_cleaning from public.lodgings where id = v_booking.lodging_id;

  update public.bookings set status = 'completed', checked_out_at = now() where id = p_booking_id;
  perform private.close_pending_extension(p_booking_id, 'cancelled');

  -- La estadía termina ahora. Si ni siquiera llegó la hora reservada, su
  -- ocupación se quita entera; la reserva queda en el historial.
  select lower(period) into v_start from public.room_occupancy where booking_id = p_booking_id;
  if now() > v_start then
    update public.room_occupancy set period = tstzrange(v_start, now(), '[)')
     where booking_id = p_booking_id;
  else
    delete from public.room_occupancy where booking_id = p_booking_id;
  end if;

  -- La limpieza empieza en el momento de la salida.
  if v_cleaning > 0 then
    insert into public.room_occupancy (room_id, lodging_id, kind, period)
    values (v_booking.room_id, v_booking.lodging_id, 'cleaning',
            tstzrange(now(), now() + make_interval(mins => v_cleaning), '[)'));
  end if;
  perform private.log_booking(p_booking_id, 'checked_in', 'completed', 'salida registrada por recepción');
end;
$$;
