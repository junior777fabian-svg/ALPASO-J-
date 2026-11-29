-- Al Paso — reglas del hostal y filtro de Wifi (parte 8E)
--
-- docs/ESTRUCTURA.md, C3: la ficha del hostal muestra sus reglas. C2: filtros
-- por "cochera y otros servicios"; se suma el Wifi.
--   · lodgings.house_rules: texto del dueño, hasta 600 caracteres.
--   · search_lodgings recibe p_needs_wifi (por omisión, falso). Se reemplaza
--     la función: con un parámetro más, la anterior quedaría duplicada.

alter table public.lodgings
  add column house_rules text not null default '' check (char_length(house_rules) <= 600);
grant update (house_rules) on table public.lodgings to authenticated;

drop function public.search_lodgings(double precision, double precision, timestamptz, integer, integer, smallint, integer, boolean, boolean);

create function public.search_lodgings(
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

comment on function public.search_lodgings(double precision, double precision, timestamptz, integer, integer, smallint, integer, boolean, boolean, boolean) is
  'Hostales publicados cercanos con al menos un cuarto libre para la llegada y el bloque pedidos.';
revoke all on function public.search_lodgings(double precision, double precision, timestamptz, integer, integer, smallint, integer, boolean, boolean, boolean) from public;
grant execute on function public.search_lodgings(double precision, double precision, timestamptz, integer, integer, smallint, integer, boolean, boolean, boolean) to anon, authenticated;

