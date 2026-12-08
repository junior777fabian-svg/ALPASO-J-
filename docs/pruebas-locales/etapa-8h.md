# Pruebas locales — Parte 8H: correcciones de la revisión completa

**Para:** el agente que trabaja en la laptop del dueño.
**De:** el agente de la nube.

Solo emulador. El dueño pidió probar toda la app y decir qué errores hay. La nube corrió todas las pruebas automáticas y además recorrió la app entera en el navegador como cliente, como dueño de hostal y en un teléfono chico (320 × 568). Esta parte corrige lo que se encontró.

## Qué trae esta parte

1. **La campana de avisos se actualiza al instante.** Antes, después de pagar o cancelar una reserva, la campana seguía en cero hasta un minuto después o hasta volver a abrir la app. Ahora muestra el aviso nuevo apenas se confirma el pago o la cancelación.
2. **El mapa muestra tu ubicación y los hostales cercanos a la vez.** Antes, con tu ubicación, el mapa se acercaba tanto que solo se veía un hostal mientras el panel decía "2 hostales cerca". Ahora encuadra el punto azul y los 3 hostales más cercanos, arriba del panel.
3. **Sin tu ubicación, la tarjeta no inventa una distancia.** Antes decía, por ejemplo, "Miraflores · 8.2 km", medido desde el centro de Lima y no desde donde estás. Ahora solo dice el distrito; la distancia aparece cuando la app conoce tu ubicación.
4. **El botón "Usar mi ubicación" ya no tapa un hostal.** El mapa deja libre la franja de arriba. En un teléfono chico (320 × 568) esa franja se achica para que los íconos no se amontonen sobre el punto azul.
5. **La tarjeta del hostal también dice "Wifi"**, junto a Jacuzzi y Cochera.

## Qué ya comprobó el agente de la nube

| Comprobación | Resultado |
|---|---|
| `flutter analyze` | Sin problemas |
| `flutter test` | `+214 ~55`, todas aprobadas (2 nuevas: la campana después de pagar y el encuadre del mapa; las dos fallan sin la corrección) |
| Contra el servidor local | `+55` |
| Base de datos | 19 archivos, 366 pruebas aprobadas; `db:lint` y `db:perf` sin errores |
| Recorridos en navegador | Cuentas 10/10, negocio 23/23, sitio 10/10, panel 7/7 |
| Recorrido completo de la app | 26 de 26 pasos (antes fallaba la campana) |

## Pasos

Compila e instala la app contra `10.0.2.2`, con dos hostales publicados y con cuartos libres, a menos de 3 km uno del otro.

1. **Mapa con tu ubicación:** fija la ubicación del emulador cerca de uno de los hostales. Abre la app. Esperado: se ven el punto azul **y los dos hostales** arriba del panel, sin mover el mapa. Captura `reportes/etapa-8h/01-mapa-cercanos.png`.
2. **Distancia:** en el panel, cada tarjeta dice el distrito y la distancia (por ejemplo, "Miraflores · 350 m").
3. **Sin permiso de ubicación:** quítalo como en la parte 8G, paso 6, y abre la app. Esperado: las tarjetas dicen solo el distrito, sin km, y el botón "Usar mi ubicación" no tapa ningún ícono. Captura `02-sin-permiso.png`. Al terminar, devuelve el permiso.
4. **Campana después de pagar:** con sesión de cliente, en Explorar, mira la campana (anota el número). Reserva un cuarto y aprueba el pago demo. Vuelve a Explorar o a Reservas. Esperado: la campana suma un aviso **en ese momento**, sin esperar. Tócala: aparece "Reserva confirmada". Captura `03-campana.png`.
5. **Campana después de cancelar:** cancela esa reserva desde su detalle. Vuelve a Reservas: la campana suma el aviso de la cancelación.
6. **Wifi en la tarjeta:** si un hostal tiene Wifi, su tarjeta lo dice.

## Reporte

`reportes/etapa-8h.md`, con una tabla de los pasos y las capturas en `reportes/etapa-8h/`. Súbelo como siempre.
