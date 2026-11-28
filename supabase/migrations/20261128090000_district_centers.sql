-- Al Paso — centro aproximado de cada distrito (parte 7A)
--
-- Qué agrega:
--   · districts.center_latitude, center_longitude: un punto céntrico del
--     distrito (su plaza o su zona más poblada).
--   · districts.radius_km: radio aproximado que cubre la zona urbana.
--
-- Para qué: al registrar un hostal, el mapa se mueve al distrito elegido, y la
-- app avisa (sin bloquear) si el pin quedó lejos de ese distrito. Son valores
-- aproximados: no son los límites oficiales y no deciden nada. El
-- administrador sigue revisando la ubicación antes de publicar.

alter table public.districts
  add column center_latitude double precision
    check (center_latitude between -12.60 and -11.50),
  add column center_longitude double precision
    check (center_longitude between -77.30 and -76.50),
  add column radius_km real check (radius_km between 0.5 and 30);

update public.districts d
   set center_latitude = v.lat, center_longitude = v.lng, radius_km = v.r
  from (values
    (1, -11.773, -77.175, 15), (2, -12.026, -76.920, 9),
    (3, -12.149, -77.021, 2), (4, -12.059, -77.050, 1.8),
    (5, -11.900, -77.035, 15), (6, -11.975, -76.770, 5),
    (7, -12.170, -77.020, 6), (8, -12.070, -76.780, 10),
    (9, -11.940, -77.050, 5), (10, -12.045, -76.990, 3),
    (11, -11.990, -77.050, 5), (12, -12.075, -77.045, 2.5),
    (13, -12.080, -76.930, 6), (14, -12.070, -77.020, 3),
    (15, -12.046, -77.043, 4), (16, -12.085, -77.035, 1.8),
    (17, -11.970, -77.070, 4), (18, -11.940, -76.700, 18),
    (19, -12.275, -76.870, 10), (20, -12.090, -77.070, 2),
    (21, -12.120, -77.030, 3), (22, -12.230, -76.860, 15),
    (23, -12.480, -76.800, 8), (24, -12.075, -77.065, 2),
    (25, -11.860, -77.075, 9), (26, -12.335, -76.820, 7),
    (27, -12.365, -76.795, 7), (28, -12.030, -77.030, 4),
    (29, -12.390, -76.780, 6), (30, -12.100, -76.995, 3),
    (31, -12.097, -77.035, 2.8), (32, -11.980, -77.000, 10),
    (33, -12.160, -76.970, 5), (34, -12.075, -76.995, 2),
    (35, -12.000, -77.080, 6), (36, -12.080, -77.090, 3),
    (37, -12.045, -76.970, 3), (38, -12.400, -76.775, 3),
    (39, -11.800, -77.165, 6), (40, -12.140, -76.990, 6),
    (41, -12.115, -77.015, 2), (42, -12.210, -76.940, 6),
    (43, -12.160, -76.930, 7), (44, -12.050, -77.120, 10),
    (45, -12.060, -77.110, 2), (46, -12.040, -77.090, 1.5),
    (47, -12.070, -77.120, 1.5), (48, -12.072, -77.163, 1.2),
    (49, -11.875, -77.130, 10), (50, -11.855, -77.120, 3)
  ) as v(id, lat, lng, r)
 where d.id = v.id;

alter table public.districts
  alter column center_latitude set not null,
  alter column center_longitude set not null,
  alter column radius_km set not null;

comment on column public.districts.radius_km is
  'Radio aproximado de la zona urbana. Solo para avisar si el pin de un hostal quedó lejos.';
