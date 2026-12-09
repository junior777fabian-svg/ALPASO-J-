-- Al Paso — pausar las reservas del hostal y teléfono de recepción (parte 9C)
--
-- docs/ANTES-DEL-APK.md, F2 y F3.
--
-- Pausa: si el hostal se llena con clientes que llegan caminando, cierra un
-- rato o no hay quien atienda, deja de recibir reservas al instante, por un
-- tiempo o hasta volver a abrir. Lo hace el dueño o un recepcionista, nunca
-- de forma directa sobre la tabla: con host_pause_bookings y
-- host_resume_bookings, que quedan en el registro de auditoría.
--   · lodgings.bookings_paused_at: desde cuándo; nulo, abierto.
--   · lodgings.bookings_paused_until: hasta cuándo; nulo, hasta volver a abrir.
--   · Mientras dure: el hostal no sale en search_lodgings, get_lodging_offer
--     dice que no hay cuartos libres y compute_quote (cotizar y reservar)
--     responde lodging_paused. Las reservas ya pagadas siguen igual.
--
-- Teléfono de recepción: para que el cliente avise si llega tarde o no
-- encuentra la entrada. Va en una tabla aparte, lodging_contacts, porque
-- lodgings se lee completa sin cuenta. Lo ven el personal del hostal, los
-- administradores y quien tiene una reserva pagada y activa (confirmada o
-- con ingreso) en ese hostal. Lo escribe solo el dueño, con
-- set_reception_phone: celular (9 dígitos) o fijo de Lima (01 y 7 dígitos).

alter table public.lodgings
  add column bookings_paused_at timestamptz,
  add column bookings_paused_until timestamptz,
  add constraint lodgings_pause_check
    check (bookings_paused_until is null or bookings_paused_at is not null);

-- Si el hostal tiene las reservas pausadas ahora mismo.
create function private.bookings_paused(p_lodging_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce((
    select l.bookings_paused_at is not null
           and (l.bookings_paused_until is null or l.bookings_paused_until > now())
      from public.lodgings l where l.id = p_lodging_id), false);
$$;
revoke all on function private.bookings_paused(uuid) from public, anon, authenticated;

create function public.host_pause_bookings(p_lodging_id uuid, p_minutes integer default null)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_row public.lodgings;
begin
  perform private.require_staff(p_lodging_id);
  if p_minutes is not null and (p_minutes < 15 or p_minutes > 1440) then
    raise exception 'invalid_minutes' using errcode = '22023';
  end if;
  update public.lodgings
     set bookings_paused_at = now(),
         bookings_paused_until = case when p_minutes is null then null
                                      else now() + make_interval(mins => p_minutes) end
   where id = p_lodging_id
  returning * into v_row;
  perform private.audit('pause_bookings', 'lodgings', p_lodging_id::text,
    jsonb_build_object('minutes', p_minutes));
  return jsonb_build_object('paused_at', v_row.bookings_paused_at,
                            'paused_until', v_row.bookings_paused_until);
end;
$$;
comment on function public.host_pause_bookings(uuid, integer) is
  'El dueño o un recepcionista deja de recibir reservas: por 15 a 1440 minutos, o sin minutos hasta volver a abrir.';
revoke all on function public.host_pause_bookings(uuid, integer) from public, anon;
grant execute on function public.host_pause_bookings(uuid, integer) to authenticated;

create function public.host_resume_bookings(p_lodging_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.require_staff(p_lodging_id);
  update public.lodgings
     set bookings_paused_at = null, bookings_paused_until = null
   where id = p_lodging_id;
  perform private.audit('resume_bookings', 'lodgings', p_lodging_id::text);
end;
$$;
comment on function public.host_resume_bookings(uuid) is
  'El dueño o un recepcionista vuelve a recibir reservas.';
revoke all on function public.host_resume_bookings(uuid) from public, anon;
grant execute on function public.host_resume_bookings(uuid) to authenticated;

-- Teléfono de recepción ------------------------------------------------------

-- Celular peruano o fijo de Lima y Callao, en formato internacional; nulo si
-- no es ninguno.
create function private.normalize_pe_phone(p_phone text)
returns text
language sql
immutable
set search_path = ''
as $$
  select case
    when d ~ '^9[0-9]{8}$' then '+51' || d
    when d ~ '^519[0-9]{8}$' then '+' || d
    when d ~ '^01[0-9]{7}$' then '+511' || right(d, 7)
    when d ~ '^1[0-9]{7}$' then '+51' || d
    when d ~ '^511[0-9]{7}$' then '+' || d
    else null end
    from (select regexp_replace(coalesce(p_phone, ''), '[^0-9]', '', 'g') as d) x;
$$;
revoke all on function private.normalize_pe_phone(text) from public, anon, authenticated;

create table public.lodging_contacts (
  lodging_id uuid primary key references public.lodgings (id) on delete cascade,
  reception_phone text not null check (reception_phone ~ '^\+51(9[0-9]{8}|1[0-9]{7})$'),
  updated_at timestamptz not null default now()
);
comment on table public.lodging_contacts is
  'Teléfono de recepción. Lo ve el personal, el admin y quien tiene una reserva pagada y activa en el hostal (parte 9C).';

alter table public.lodging_contacts enable row level security;
revoke all on table public.lodging_contacts from public, anon, authenticated;
grant select on table public.lodging_contacts to authenticated;

create policy lodging_contacts_select on public.lodging_contacts
  for select to authenticated
  using (
    private.is_lodging_member(lodging_id)
    or private.is_admin()
    or exists (
      select 1 from public.bookings b
       where b.lodging_id = lodging_contacts.lodging_id
         and b.customer_id = (select auth.uid())
         and b.status in ('confirmed', 'checked_in'))
  );

create function public.set_reception_phone(p_lodging_id uuid, p_phone text)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_phone text;
begin
  if (select auth.uid()) is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if not private.is_lodging_owner(p_lodging_id) then
    raise exception 'not_owner' using errcode = '42501';
  end if;
  if btrim(coalesce(p_phone, '')) = '' then
    delete from public.lodging_contacts where lodging_id = p_lodging_id;
    return null;
  end if;
  v_phone := private.normalize_pe_phone(p_phone);
  if v_phone is null then
    raise exception 'invalid_phone' using errcode = '22023';
  end if;
  insert into public.lodging_contacts (lodging_id, reception_phone)
  values (p_lodging_id, v_phone)
  on conflict (lodging_id) do update
     set reception_phone = excluded.reception_phone, updated_at = now();
  return v_phone;
end;
$$;
comment on function public.set_reception_phone(uuid, text) is
  'El dueño pone, cambia o (en blanco) quita el teléfono de recepción. Celular o fijo de Lima.';
revoke all on function public.set_reception_phone(uuid, text) from public, anon;
grant execute on function public.set_reception_phone(uuid, text) to authenticated;

-- Funciones que ahora tienen en cuenta la pausa --------------------------------
-- Copias de las anteriores con la pausa agregada; lo demás no cambia.

create or replace function private.compute_quote(
  p_room_type_id uuid,
  p_block_hours integer,
  p_items jsonb
)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_lodging_id uuid;
  v_room_price integer;
  v_extras jsonb := '[]'::jsonb;
  v_extras_cents integer := 0;
  v_units integer := 0;
  v_item record;
begin
  select t.lodging_id, r.price_cents into v_lodging_id, v_room_price
    from public.room_types t
    join public.lodgings l on l.id = t.lodging_id and l.status = 'published'
    join public.rates r on r.room_type_id = t.id and r.block_hours = p_block_hours
   where t.id = p_room_type_id and t.is_active;
  if not found then
    raise exception 'room_type_not_bookable' using errcode = 'P0002';
  end if;
  -- Parte 9C: el hostal pausó las reservas.
  if private.bookings_paused(v_lodging_id) then
    raise exception 'lodging_paused' using errcode = 'P0001';
  end if;

  if jsonb_typeof(coalesce(p_items, '[]'::jsonb)) <> 'array' then
    raise exception 'invalid_items' using errcode = '22023';
  end if;

  for v_item in
    select p.id, p.name, p.price_cents, x.quantity
      from jsonb_to_recordset(coalesce(p_items, '[]'::jsonb))
           as x(product_id uuid, quantity integer)
      left join public.products p
        on p.id = x.product_id and p.lodging_id = v_lodging_id and p.is_available
  loop
    if v_item.id is null then
      raise exception 'product_not_available' using errcode = 'P0002';
    end if;
    if v_item.quantity is null or v_item.quantity < 1 or v_item.quantity > 10 then
      raise exception 'invalid_quantity' using errcode = '22023';
    end if;
    v_units := v_units + v_item.quantity;
    v_extras_cents := v_extras_cents + v_item.price_cents * v_item.quantity;
    v_extras := v_extras || jsonb_build_object(
      'product_id', v_item.id, 'name', v_item.name,
      'unit_price_cents', v_item.price_cents, 'quantity', v_item.quantity,
      'subtotal_cents', v_item.price_cents * v_item.quantity);
  end loop;

  if v_units > coalesce((private.setting('max_items_per_booking'))::integer, 20) then
    raise exception 'too_many_items' using errcode = '22023';
  end if;
  if (select count(*) from jsonb_array_elements(coalesce(p_items, '[]'::jsonb))) <>
     (select count(distinct e ->> 'product_id') from jsonb_array_elements(coalesce(p_items, '[]'::jsonb)) e) then
    raise exception 'duplicate_items' using errcode = '22023';
  end if;

  return jsonb_build_object(
    'lodging_id', v_lodging_id,
    'room_price_cents', v_room_price,
    'extras', v_extras,
    'extras_cents', v_extras_cents,
    'total_cents', v_room_price + v_extras_cents);
end;
$$;

create or replace function public.get_lodging_offer(
  p_lodging_id uuid,
  p_arrival timestamptz,
  p_block_hours integer
)
returns table (
  room_type_id uuid,
  name text,
  description text,
  max_guests smallint,
  has_jacuzzi boolean,
  has_tv boolean,
  has_air_conditioning boolean,
  price_cents integer,
  is_available boolean,
  -- Todas las tarifas del tipo de cuarto: {"4": 4500, "12": 9000}.
  rates jsonb
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_cleaning smallint;
  v_paused boolean;
begin
  perform private.check_search_window(p_arrival, p_block_hours);
  select l.cleaning_minutes into v_cleaning
    from public.lodgings l
   where l.id = p_lodging_id and l.status = 'published';
  if not found then
    raise exception 'lodging_not_found' using errcode = 'P0002';
  end if;
  -- Parte 9C: con las reservas pausadas, ningún cuarto figura libre.
  v_paused := private.bookings_paused(p_lodging_id);

  return query
  select t.id, t.name, t.description, t.max_guests, t.has_jacuzzi, t.has_tv,
         t.has_air_conditioning, r.price_cents,
         not v_paused and exists (
           select 1 from public.rooms u
            where u.room_type_id = t.id and u.is_active
              and private.room_is_free(
                u.id,
                tstzrange(p_arrival,
                          p_arrival + make_interval(hours => p_block_hours, mins => v_cleaning),
                          '[)'))
         ),
         (select jsonb_object_agg(x.block_hours::text, x.price_cents)
            from public.rates x where x.room_type_id = t.id)
    from public.room_types t
    left join public.rates r on r.room_type_id = t.id and r.block_hours = p_block_hours
   where t.lodging_id = p_lodging_id and t.is_active
   order by r.price_cents nulls last, t.name;
end;
$$;

create or replace function public.search_lodgings(
  p_latitude double precision,
  p_longitude double precision,
  p_arrival timestamptz,
  p_block_hours integer,
  p_radius_m integer default 5000,
  p_district_id smallint default null,
  p_max_price_cents integer default null,
  p_needs_jacuzzi boolean default false,
  p_needs_parking boolean default false,
  p_needs_wifi boolean default false
)
returns table (
  lodging_id uuid,
  name text,
  district_name text,
  address text,
  address_reference text,
  latitude double precision,
  longitude double precision,
  distance_m integer,
  min_price_cents integer,
  available_room_types integer,
  has_parking boolean,
  has_wifi boolean,
  has_jacuzzi boolean,
  cover_photo_path text
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_origin extensions.geography;
  v_radius integer;
begin
  perform private.check_search_window(p_arrival, p_block_hours);
  v_origin := extensions.st_setsrid(
    extensions.st_makepoint(p_longitude, p_latitude), 4326)::extensions.geography;
  v_radius := least(
    greatest(coalesce(p_radius_m, 5000), 100),
    coalesce((private.setting('max_search_radius_m'))::integer, 30000));

  return query
  with candidates as (
    select l.*, extensions.st_distance(l.location, v_origin) as distance
      from public.lodgings l
     where l.status = 'published'
       and (p_district_id is null or l.district_id = p_district_id)
       and (p_district_id is not null
            or extensions.st_dwithin(l.location, v_origin, v_radius))
       and (not p_needs_parking or l.has_parking)
       and (not p_needs_wifi or l.has_wifi)
       -- Parte 9C: un hostal con las reservas pausadas no aparece.
       and not (l.bookings_paused_at is not null
                and (l.bookings_paused_until is null or l.bookings_paused_until > now()))
  ),
  offer as (
    -- Tipos de cuarto vendibles con al menos un cuarto libre durante la
    -- estadía más la limpieza.
    select t.lodging_id, t.id as room_type_id, t.has_jacuzzi, r.price_cents
      from candidates c
      join public.room_types t on t.lodging_id = c.id and t.is_active
      join public.rates r on r.room_type_id = t.id and r.block_hours = p_block_hours
     where (not p_needs_jacuzzi or t.has_jacuzzi)
       and (p_max_price_cents is null or r.price_cents <= p_max_price_cents)
       and exists (
         select 1 from public.rooms u
          where u.room_type_id = t.id and u.is_active
            and private.room_is_free(
              u.id,
              tstzrange(
                p_arrival,
                p_arrival + make_interval(hours => p_block_hours,
                                          mins => c.cleaning_minutes),
                '[)'))
       )
  )
  select c.id, c.name, d.name, c.address, c.address_reference,
         c.latitude, c.longitude, round(c.distance)::integer,
         min(o.price_cents)::integer, count(*)::integer,
         c.has_parking, c.has_wifi, bool_or(o.has_jacuzzi),
         (select f.storage_path from public.lodging_photos f
           where f.lodging_id = c.id order by f.sort_order, f.created_at limit 1)
    from candidates c
    join offer o on o.lodging_id = c.id
    join public.districts d on d.id = c.district_id
   group by c.id, c.name, d.name, c.address, c.address_reference, c.latitude,
            c.longitude, c.distance, c.has_parking, c.has_wifi
   order by c.distance, min(o.price_cents)
   limit 100;
end;
$$;
