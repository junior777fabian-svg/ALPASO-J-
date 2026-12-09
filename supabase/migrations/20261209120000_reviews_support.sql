-- Al Paso — calificaciones y respuestas de Ayuda (parte 9G)
--
-- docs/ANTES-DEL-APK.md, F7 y F8.
--
-- Calificaciones:
--   · Solo califica quien terminó una estadía (completed), hasta 14 días
--     después de la salida. Una por reserva; dentro del plazo se puede
--     cambiar.
--   · De 1 a 5 estrellas y un comentario opcional de hasta 500 letras.
--   · Son anónimas: nadie ve quién calificó, tampoco el hostal. La ficha
--     muestra las estrellas, el comentario y el mes.
--   · El promedio y los comentarios se muestran desde 3 calificaciones
--     visibles (antes, lodgings.rating_avg es nulo y la lista sale vacía):
--     así una sola no decide y el hostal no adivina quién escribió.
--   · El administrador oculta los comentarios ofensivos o con datos
--     personales; una calificación oculta deja de contar.
--   · Al terminar la estadía, el cliente recibe el aviso "¿Qué tal tu
--     estadía?" (review_request).
--   · Al eliminar la cuenta, sus comentarios se borran; las estrellas quedan.
--
-- Ayuda:
--   · Al resolver una consulta, su autor recibe el aviso "Respondimos tu
--     consulta" (support_resolved). La respuesta ya se podía leer: la tabla
--     support_cases deja a cada cuenta ver las suyas.
--
-- Qué crea o cambia:
--   · public.reviews, lodgings.rating_avg y lodgings.rating_count
--   · public.submit_review()             el cliente califica su estadía
--   · public.get_lodging_reviews()       comentarios visibles de un hostal
--   · public.admin_list_reviews(), admin_hide_review()
--   · public.search_lodgings()           devuelve también el promedio
--   · public.admin_resolve_support_case() avisa al autor
--   · public.delete_my_account()         borra los comentarios de la cuenta

-- ──────────────────────────────────────────────────────── calificaciones
create table public.reviews (
  id uuid primary key default gen_random_uuid(),
  booking_id uuid not null unique references public.bookings (id),
  lodging_id uuid not null references public.lodgings (id),
  customer_id uuid not null references auth.users (id),
  rating smallint not null check (rating between 1 and 5),
  comment text not null default '' check (char_length(comment) <= 500),
  hidden_at timestamptz,
  hidden_reason text not null default '' check (char_length(hidden_reason) <= 300),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

comment on table public.reviews is
  'Calificaciones de estadías terminadas (parte 9G). Anónimas para el público y el hostal. Solo cambian por funciones del servidor.';

create index reviews_lodging_idx on public.reviews (lodging_id, created_at desc)
  where hidden_at is null;
create index reviews_customer_idx on public.reviews (customer_id);

create trigger reviews_set_updated_at
  before update on public.reviews
  for each row execute function private.set_updated_at();

alter table public.reviews enable row level security;
revoke all on table public.reviews from public, anon, authenticated;
-- Cada cuenta ve las suyas (para mostrarlas en su reserva); el público las
-- lee sin autor con get_lodging_reviews().
grant select on table public.reviews to authenticated;
create policy reviews_select_own on public.reviews for select to authenticated
  using (customer_id = (select auth.uid()) or (select private.is_admin()));

alter table public.lodgings
  add column rating_count integer not null default 0 check (rating_count >= 0),
  -- Nulo con menos de 3 calificaciones visibles.
  add column rating_avg numeric(2, 1) check (rating_avg between 1 and 5);

comment on column public.lodgings.rating_avg is
  'Promedio de las calificaciones visibles, con un decimal. Nulo con menos de 3.';

create function private.refresh_lodging_rating(p_lodging_id uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  update public.lodgings l
     set rating_count = s.n,
         rating_avg = case when s.n >= 3 then round(s.average, 1) end
    from (select count(*)::integer as n, avg(r.rating) as average
            from public.reviews r
           where r.lodging_id = p_lodging_id and r.hidden_at is null) s
   where l.id = p_lodging_id;
$$;
revoke all on function private.refresh_lodging_rating(uuid) from public, anon, authenticated;

create function private.on_review_change()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.refresh_lodging_rating(coalesce(new.lodging_id, old.lodging_id));
  return null;
end;
$$;
revoke all on function private.on_review_change() from public, anon, authenticated;

create trigger reviews_refresh_rating
  after insert or update of rating, hidden_at or delete on public.reviews
  for each row execute function private.on_review_change();

create function public.submit_review(p_booking_id uuid, p_rating integer, p_comment text default '')
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_booking public.bookings;
  v_comment text := btrim(coalesce(p_comment, ''));
begin
  select * into v_booking from public.bookings
   where id = p_booking_id and customer_id = v_user_id;
  if not found then
    raise exception 'booking_not_found' using errcode = 'P0002';
  end if;
  if exists (select 1 from public.profiles where id = v_user_id and is_blocked) then
    raise exception 'account_blocked' using errcode = '42501';
  end if;
  if v_booking.status <> 'completed' then
    raise exception 'invalid_status' using errcode = '55000';
  end if;
  if coalesce(v_booking.checked_out_at, v_booking.departure_at) < now() - interval '14 days' then
    raise exception 'review_window_closed' using errcode = '55000';
  end if;
  if p_rating is null or p_rating not between 1 and 5 then
    raise exception 'invalid_rating' using errcode = '22023';
  end if;
  if char_length(v_comment) > 500 then
    raise exception 'comment_too_long' using errcode = '22001';
  end if;

  insert into public.reviews (booking_id, lodging_id, customer_id, rating, comment)
  values (v_booking.id, v_booking.lodging_id, v_user_id, p_rating, v_comment)
  on conflict (booking_id) do update
    -- Una calificación oculta por el administrador sigue oculta.
    set rating = excluded.rating, comment = excluded.comment;
end;
$$;

comment on function public.submit_review(uuid, integer, text) is
  'El cliente califica una estadía terminada, hasta 14 días después de la salida. Se puede cambiar en ese plazo.';
revoke all on function public.submit_review(uuid, integer, text) from public, anon;
grant execute on function public.submit_review(uuid, integer, text) to authenticated;

create function public.get_lodging_reviews(p_lodging_id uuid)
returns table (rating smallint, comment text, month date)
language sql
stable
security definer
set search_path = ''
as $$
  select r.rating, r.comment,
         date_trunc('month', r.created_at at time zone 'America/Lima')::date
    from public.reviews r
    join public.lodgings l on l.id = r.lodging_id
   where r.lodging_id = p_lodging_id
     and r.hidden_at is null
     and r.comment <> ''
     and l.rating_count >= 3
     and (l.status = 'published'
          or private.is_lodging_member(l.id) or private.is_admin())
   order by r.created_at desc
   limit 20;
$$;

comment on function public.get_lodging_reviews(uuid) is
  'Comentarios visibles de un hostal, sin autor y con el mes. Vacío con menos de 3 calificaciones.';
revoke all on function public.get_lodging_reviews(uuid) from public;
grant execute on function public.get_lodging_reviews(uuid) to anon, authenticated;

create function public.admin_list_reviews()
returns table (id uuid, lodging_name text, rating smallint, comment text, created_at timestamptz)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_admin();
  return query
  select r.id, l.name, r.rating, r.comment, r.created_at
    from public.reviews r
    join public.lodgings l on l.id = r.lodging_id
   where r.hidden_at is null and r.comment <> ''
   order by r.created_at desc
   limit 100;
end;
$$;

comment on function public.admin_list_reviews() is
  'Comentarios visibles más recientes, para moderarlos. Solo administradores.';
revoke all on function public.admin_list_reviews() from public, anon;
grant execute on function public.admin_list_reviews() to authenticated, service_role;

create function public.admin_hide_review(p_review_id uuid, p_reason text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.require_admin();
  if btrim(coalesce(p_reason, '')) = '' then
    raise exception 'reason_required' using errcode = '23514';
  end if;
  update public.reviews
     set hidden_at = now(), hidden_reason = left(btrim(p_reason), 300)
   where id = p_review_id and hidden_at is null;
  if not found then
    raise exception 'review_not_found' using errcode = 'P0002';
  end if;
  perform private.audit('admin_hide_review', 'reviews', p_review_id::text,
                        jsonb_build_object('reason', p_reason));
end;
$$;

comment on function public.admin_hide_review(uuid, text) is
  'Oculta una calificación ofensiva o con datos personales; deja de contar en el promedio.';
revoke all on function public.admin_hide_review(uuid, text) from public, anon;
grant execute on function public.admin_hide_review(uuid, text) to authenticated, service_role;

-- ───────────────────────────────────────────────────────────── avisos
alter table public.notifications drop constraint notifications_kind_check;
alter table public.notifications add constraint notifications_kind_check check (kind in (
  'booking_confirmed', 'booking_cancelled', 'booking_expired', 'booking_no_show',
  'booking_reminder', 'refund', 'host_new_booking', 'host_booking_cancelled',
  'booking_extended', 'host_booking_extended', 'review_request', 'support_resolved'));

create function private.on_booking_completed()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  b record;
begin
  select bk.id, bk.customer_id, bk.lodging_id, l.name as lodging_name
    into b
    from public.bookings bk
    join public.lodgings l on l.id = bk.lodging_id
   where bk.id = new.booking_id;
  if found then
    perform private.notify(b.customer_id, 'review_request', '¿Qué tal tu estadía?',
      b.lodging_name || ': califícala de 1 a 5 desde tu reserva. Nadie ve quién calificó.',
      b.id, b.lodging_id);
  end if;
  return new;
end;
$$;
revoke all on function private.on_booking_completed() from public, anon, authenticated;

create trigger booking_events_review_request
  after insert on public.booking_events
  for each row when (new.to_status = 'completed')
  execute function private.on_booking_completed();

-- ──────────────────────────────────────────────────── respuestas de Ayuda
create or replace function public.admin_resolve_support_case(p_case_id uuid, p_resolution text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_case public.support_cases;
begin
  perform private.require_admin();
  if btrim(coalesce(p_resolution, '')) = '' then
    raise exception 'reason_required' using errcode = '23514';
  end if;
  update public.support_cases
     set status = 'resolved', resolution = left(btrim(p_resolution), 2000), resolved_at = now()
   where id = p_case_id and status = 'open'
  returning * into v_case;
  if not found then
    raise exception 'invalid_status' using errcode = '55000';
  end if;
  -- Parte 9G: el autor se entera y lee la respuesta en "Mis consultas".
  if v_case.user_id is not null then
    perform private.notify(v_case.user_id, 'support_resolved', 'Respondimos tu consulta',
      v_case.subject || '. Lee la respuesta en Ayuda, en "Mis consultas".');
  end if;
  perform private.audit('resolve_support_case', 'support_cases', p_case_id::text);
end;
$$;

-- ─────────────────────────────────────────────────── eliminar la cuenta
create or replace function public.delete_my_account()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  -- Primero se resuelve lo que está en curso.
  if exists (select 1 from public.bookings
              where customer_id = v_user_id
                and status in ('pending_payment', 'confirmed', 'checked_in')) then
    raise exception 'active_bookings' using errcode = '55000';
  end if;
  if exists (select 1 from public.lodging_members
              where user_id = v_user_id and role = 'owner') then
    raise exception 'owns_lodgings' using errcode = '55000';
  end if;

  -- Deja de ser personal de cualquier hostal.
  delete from public.lodging_members where user_id = v_user_id;
  delete from public.lodging_payout_accounts where updated_by = v_user_id;

  -- Parte 9G: sus comentarios se borran; las estrellas siguen contando.
  update public.reviews set comment = '' where customer_id = v_user_id and comment <> '';

  -- El perfil queda sin datos personales y bloqueado.
  update public.profiles
     set full_name = '', is_blocked = true
   where id = v_user_id;

  -- La cuenta queda sin correo, sin contraseña y sin forma de entrar. Las
  -- reservas pagadas siguen apuntando a ella como registro de dinero.
  update auth.users
     set email = 'eliminada+' || v_user_id::text || '@cuenta.invalid',
         encrypted_password = null,
         phone = null,
         raw_user_meta_data = '{}'::jsonb,
         -- Una fecha lejana: el servicio de cuentas no sabe leer 'infinity'.
         banned_until = '2999-12-31 00:00:00+00'::timestamptz,
         updated_at = now()
   where id = v_user_id;
  delete from auth.identities where user_id = v_user_id;
  delete from auth.sessions where user_id = v_user_id;
  delete from auth.refresh_tokens where user_id = v_user_id::text;

  perform private.audit('delete_my_account', 'auth.users', v_user_id::text);
end;
$$;

-- ─────────────────────────────────────────── búsqueda con el promedio
-- Mismo cuerpo que en la parte 9C, con dos columnas más al final. Cambiar
-- las columnas obliga a borrar y crear la función otra vez.
drop function public.search_lodgings(double precision, double precision, timestamptz, integer, integer, smallint, integer, boolean, boolean, boolean);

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
  cover_photo_path text,
  rating_avg numeric,
  rating_count integer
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
           where f.lodging_id = c.id order by f.sort_order, f.created_at limit 1),
         c.rating_avg, c.rating_count
    from candidates c
    join offer o on o.lodging_id = c.id
    join public.districts d on d.id = c.district_id
   group by c.id, c.name, d.name, c.address, c.address_reference, c.latitude,
            c.longitude, c.distance, c.has_parking, c.has_wifi, c.rating_avg,
            c.rating_count
   order by c.distance, min(o.price_cents)
   limit 100;
end;
$$;

comment on function public.search_lodgings(double precision, double precision, timestamptz, integer, integer, smallint, integer, boolean, boolean, boolean) is
  'Hostales publicados con cuarto libre para la llegada y el bloque pedidos, con su promedio de calificaciones (parte 9G).';
revoke all on function public.search_lodgings(double precision, double precision, timestamptz, integer, integer, smallint, integer, boolean, boolean, boolean) from public;
grant execute on function public.search_lodgings(double precision, double precision, timestamptz, integer, integer, smallint, integer, boolean, boolean, boolean) to anon, authenticated;
