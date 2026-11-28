-- Centros aproximados de los distritos: completos, dentro de la zona de
-- servicio y públicos (los lee la app sin cuenta).
begin;
select plan(5);

select is((select count(*)::int from public.districts
            where center_latitude is null or center_longitude is null or radius_km is null),
  0, 'todos los distritos tienen centro y radio');

select is((select count(*)::int from public.districts), 50, 'siguen siendo los 50 distritos');

-- Un punto de Miraflores (Parque Kennedy) queda dentro del radio de
-- Miraflores y fuera del de Callao.
select ok((select extensions.st_distance(
             extensions.st_makepoint(center_longitude, center_latitude)::extensions.geography,
             extensions.st_makepoint(-77.0297, -12.1211)::extensions.geography) / 1000 <= radius_km
           from public.districts where name = 'Miraflores'),
  'el Parque Kennedy está dentro del radio de Miraflores');
select ok((select extensions.st_distance(
             extensions.st_makepoint(center_longitude, center_latitude)::extensions.geography,
             extensions.st_makepoint(-77.0297, -12.1211)::extensions.geography) / 1000 > radius_km
           from public.districts where name = 'La Punta'),
  'y fuera del radio de La Punta');

set local role anon;
select is((select radius_km from public.districts where name = 'Miraflores'), 3::real,
  'sin cuenta se leen el centro y el radio');
reset role;

select * from finish();
rollback;
