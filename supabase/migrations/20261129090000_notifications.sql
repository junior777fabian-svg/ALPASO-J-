-- Al Paso — avisos dentro de la app (parte 8A)
--
-- Qué crea:
--   · public.notifications             avisos de cada cuenta (solo los suyos)
--   · public.mark_notifications_read() marca como leídos los avisos propios
--   · avisos automáticos a partir del historial de reservas y reembolsos:
--       cliente: reserva confirmada, cancelada, vencida, "no llegó",
--                reembolso, y recordatorio 30 minutos antes
--       hostal (dueño y recepcionistas): reserva nueva y reserva cancelada
--
-- Los avisos los escribe solo el servidor. La app los lee y los marca como
-- leídos. Cuando exista el push (Firebase, etapa 8), se enviará a partir de
-- esta misma tabla. Las horas se escriben en horario de Lima.

create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  kind text not null check (kind in (
    'booking_confirmed', 'booking_cancelled', 'booking_expired', 'booking_no_show',
    'booking_reminder', 'refund', 'host_new_booking', 'host_booking_cancelled')),
  title text not null check (char_length(title) between 1 and 80),
  body text not null default '' check (char_length(body) <= 300),
  booking_id uuid references public.bookings (id) on delete cascade,
  lodging_id uuid references public.lodgings (id) on delete cascade,
  created_at timestamptz not null default now(),
  read_at timestamptz
);

comment on table public.notifications is 'Avisos dentro de la app. Los escribe el servidor.';
create index notifications_user_idx on public.notifications (user_id, created_at desc);
create unique index notifications_reminder_idx on public.notifications (booking_id)
  where kind = 'booking_reminder';

alter table public.notifications enable row level security;
revoke all on table public.notifications from public, anon, authenticated;
grant select on table public.notifications to authenticated;
create policy notifications_select_own on public.notifications
  for select to authenticated using (user_id = (select auth.uid()));

create function public.mark_notifications_read()
returns integer
language sql
security definer
set search_path = ''
as $$
  with done as (
    update public.notifications set read_at = now()
     where user_id = (select auth.uid()) and read_at is null
    returning 1
  ) select count(*)::integer from done;
$$;
comment on function public.mark_notifications_read() is 'Marca como leídos todos los avisos de la cuenta.';
revoke all on function public.mark_notifications_read() from public, anon;
grant execute on function public.mark_notifications_read() to authenticated;

-- "hoy 21:30", "mañana 09:00" o "05/12 21:30", en horario de Lima.
create function private.lima_when(p_at timestamptz)
returns text
language sql
stable
set search_path = ''
as $$
  select case (p_at at time zone 'America/Lima')::date - (now() at time zone 'America/Lima')::date
           when 0 then 'hoy '
           when 1 then 'mañana '
           else to_char(p_at at time zone 'America/Lima', 'DD/MM ') end
         || to_char(p_at at time zone 'America/Lima', 'HH24:MI');
$$;
revoke all on function private.lima_when(timestamptz) from public, anon, authenticated;

create function private.soles(p_cents integer)
returns text
language sql
immutable
set search_path = ''
as $$ select 'S/ ' || to_char(p_cents / 100.0, 'FM999,990.00'); $$;
revoke all on function private.soles(integer) from public, anon, authenticated;

create function private.notify(
  p_user_id uuid, p_kind text, p_title text, p_body text,
  p_booking_id uuid default null, p_lodging_id uuid default null
)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.notifications (user_id, kind, title, body, booking_id, lodging_id)
  values (p_user_id, p_kind, p_title, left(p_body, 300), p_booking_id, p_lodging_id);
$$;
revoke all on function private.notify(uuid, text, text, text, uuid, uuid) from public, anon, authenticated;

-- Avisa al personal del hostal (dueño y recepcionistas), salvo a quien hizo
-- el cambio.
create function private.notify_lodging_staff(
  p_lodging_id uuid, p_except uuid, p_kind text, p_title text, p_body text, p_booking_id uuid
)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.notifications (user_id, kind, title, body, booking_id, lodging_id)
  select m.user_id, p_kind, p_title, left(p_body, 300), p_booking_id, p_lodging_id
    from public.lodging_members m
   where m.lodging_id = p_lodging_id and m.user_id is distinct from p_except;
$$;
revoke all on function private.notify_lodging_staff(uuid, uuid, text, text, text, uuid)
  from public, anon, authenticated;

create function private.on_booking_event()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  b record;
begin
  select bk.id, bk.code, bk.customer_id, bk.lodging_id, bk.arrival_at, bk.block_hours,
         bk.cancel_reason, l.name as lodging_name, t.name as type_name
    into b
    from public.bookings bk
    join public.lodgings l on l.id = bk.lodging_id
    join public.room_types t on t.id = bk.room_type_id
   where bk.id = new.booking_id;
  if not found then
    return new;
  end if;

  if new.to_status = 'confirmed' then
    perform private.notify(b.customer_id, 'booking_confirmed', 'Reserva confirmada',
      b.lodging_name || ' · llegada ' || private.lima_when(b.arrival_at)
        || '. Tu código: ' || b.code || '.', b.id, b.lodging_id);
    perform private.notify_lodging_staff(b.lodging_id, null, 'host_new_booking', 'Nueva reserva',
      b.type_name || ' · ' || b.block_hours || ' h · llega ' || private.lima_when(b.arrival_at)
        || ' · código ' || b.code, b.id);

  elsif new.to_status = 'cancelled' then
    -- Se avisa a la otra parte: si canceló el cliente, al hostal; si
    -- canceló el hostal o el sistema, al cliente.
    if new.actor_id is distinct from b.customer_id then
      perform private.notify(b.customer_id, 'booking_cancelled', 'Reserva cancelada',
        b.lodging_name || ' · ' || private.lima_when(b.arrival_at)
          || case when b.cancel_reason <> '' then '. Motivo: ' || b.cancel_reason else '' end,
        b.id, b.lodging_id);
    end if;
    -- Solo si estaba confirmada: una reserva sin pagar no llegó al hostal.
    if new.from_status = 'confirmed' then
      perform private.notify_lodging_staff(b.lodging_id, new.actor_id, 'host_booking_cancelled',
        'Reserva cancelada', b.type_name || ' · ' || private.lima_when(b.arrival_at)
          || ' · código ' || b.code, b.id);
    end if;

  elsif new.to_status = 'expired' then
    perform private.notify(b.customer_id, 'booking_expired', 'Tu reserva venció',
      b.lodging_name || ': no se completó el pago a tiempo. No se te cobró nada.', b.id, b.lodging_id);

  elsif new.to_status = 'no_show' then
    perform private.notify(b.customer_id, 'booking_no_show', 'Marcamos que no llegaste',
      b.lodging_name || ': pasó el tiempo de espera de tu reserva. Si fue un error, escríbenos desde Ayuda.',
      b.id, b.lodging_id);
  end if;
  return new;
end;
$$;
revoke all on function private.on_booking_event() from public, anon, authenticated;

create trigger booking_events_notify
  after insert on public.booking_events
  for each row execute function private.on_booking_event();

create function private.on_refund()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  b record;
begin
  select bk.customer_id, bk.lodging_id, l.name as lodging_name
    into b
    from public.bookings bk join public.lodgings l on l.id = bk.lodging_id
   where bk.id = new.booking_id;
  if found then
    perform private.notify(b.customer_id, 'refund',
      'Te devolvimos ' || private.soles(new.amount_cents),
      b.lodging_name || '. Puede tardar unos días en verse en tu cuenta.', new.booking_id, b.lodging_id);
  end if;
  return new;
end;
$$;
revoke all on function private.on_refund() from public, anon, authenticated;

create trigger refunds_notify
  after insert on public.refunds
  for each row execute function private.on_refund();

-- Recordatorio 30 minutos antes, solo si la reserva se hizo con más
-- anticipación (para una reserva "ahora" sería ruido). Una sola vez por
-- reserva.
create function private.send_booking_reminders()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_count integer;
begin
  insert into public.notifications (user_id, kind, title, body, booking_id, lodging_id)
  select bk.customer_id, 'booking_reminder', 'Tu reserva empieza pronto',
         l.name || ' · llegada ' || private.lima_when(bk.arrival_at) || '. Tu código: ' || bk.code
           || '. Lleva tu DNI.', bk.id, bk.lodging_id
    from public.bookings bk
    join public.lodgings l on l.id = bk.lodging_id
   where bk.status = 'confirmed'
     and bk.arrival_at > now() and bk.arrival_at <= now() + interval '30 minutes'
     and bk.paid_at < bk.arrival_at - interval '45 minutes'
  on conflict (booking_id) where kind = 'booking_reminder' do nothing;
  get diagnostics v_count = row_count;
  -- Limpieza: los avisos de más de 60 días ya no sirven.
  delete from public.notifications where created_at < now() - interval '60 days';
  return v_count;
end;
$$;
revoke all on function private.send_booking_reminders() from public, anon, authenticated;

select cron.schedule('booking-reminders', '* * * * *', $$select private.send_booking_reminders()$$);
