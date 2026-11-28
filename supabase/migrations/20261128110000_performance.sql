-- Al Paso — rendimiento con muchos datos (parte 7E)
--
-- Medido con tools/perf.sql (npm run db:perf): 3 000 hostales, 36 000
-- cuartos, ~720 000 ocupaciones y 200 000 reservas.
--
-- 1. refunds no tenía índice por reserva. Cada cálculo de "lo cobrado menos
--    lo devuelto" recorría la tabla entera de devoluciones, y eso empeora con
--    el tiempo.
-- 2. admin_pending_payouts calculaba las ventas reserva por reserva (0,65 s
--    con 50 000 reservas sin liquidar). Ahora suma pagos y devoluciones de
--    una vez. Devuelve lo mismo.

create index refunds_booking_idx on public.refunds (booking_id);

create or replace function public.admin_pending_payouts()
returns table (lodging_id uuid, lodging_name text, bookings_count integer,
               gross_cents integer, has_payout_account boolean)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_admin();
  return query
  with pending as (
    select b.id, b.lodging_id from public.bookings b
     where b.payout_id is null and b.status in ('checked_in', 'completed', 'no_show')
  ), paid as (
    select p.booking_id, sum(p.amount_cents) as cents from public.payments p
     where p.booking_id in (select id from pending) and p.status in ('paid', 'refunded')
     group by p.booking_id
  ), refunded as (
    select r.booking_id, sum(r.amount_cents) as cents from public.refunds r
     where r.booking_id in (select id from pending)
     group by r.booking_id
  )
  select l.id, l.name, count(*)::integer,
         sum(coalesce(paid.cents, 0) - coalesce(refunded.cents, 0))::integer,
         exists (select 1 from public.lodging_payout_accounts a where a.lodging_id = l.id)
    from pending
    join public.lodgings l on l.id = pending.lodging_id
    left join paid on paid.booking_id = pending.id
    left join refunded on refunded.booking_id = pending.id
   group by l.id, l.name
   order by l.name;
end;
$$;
