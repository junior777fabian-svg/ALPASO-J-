# Pruebas locales — Parte 8G: Explorar con el mapa primero

**Para:** el agente que trabaja en la laptop del dueño.
**De:** el agente de la nube.

Solo emulador. Pedido del dueño: "al abrir la app, que me muestre el mapa de la zona donde estoy y los hostales cercanos, como InDrive o Uber".

## Qué trae esta parte

- **Explorar abre en el mapa**, a pantalla completa debajo de la duración, la llegada y los filtros.
- **Mapa oscuro** (pedido del dueño): las calles se ven en tonos oscuros, a juego con la app, no en blanco. También el mapa del dueño al registrar el hostal.
- **Cada hostal con un ícono** (pedido del dueño): una cama en un círculo dorado, con una punta que señala el lugar y el precio debajo. El elegido se ve en perla.
- **Al abrir la app** (una sola vez por apertura) busca la ubicación del teléfono: la primera vez, Android pide el permiso. Con permiso, el mapa va a tu zona, con un **punto azul** donde estás y los **hostales con cuarto libre** cerca marcados con su precio.
- **Panel deslizable abajo** con la lista: "N hostales con cuarto libre cerca". Se sube o se baja con el dedo.
- **Tocar un precio** del mapa muestra la tarjeta de ese hostal; tocar el mapa la quita.
- **Mover el mapa** muestra el botón "Buscar en esta zona".
- **Botón redondo** arriba a la derecha: vuelve a tu ubicación (es "Cerca de mí").
- **Sin permiso:** el mapa muestra los hostales encontrados en Lima, encuadrados, y arriba un botón "Usar mi ubicación". Al abrir no salen avisos.
- La **vista de solo lista** sigue en el botón de la esquina (ícono de lista).

## Qué ya comprobó el agente de la nube

| Comprobación | Resultado |
|---|---|
| `flutter test` | `+212 ~55`, todas aprobadas (7 nuevas del mapa) |
| Contra el servidor local | `+55` |
| Recorridos en navegador | 10 de 10 y 23 de 23 |

Desde la nube el mapa no carga sus imágenes (la red lo bloquea): **es la primera vez que se ve con calles de verdad**. También se corrigió que en el navegador "Cerca de mí" se quedaba cargando.

## Pasos

Compila e instala la app contra `10.0.2.2`, con al menos un hostal publicado y con cuartos libres (libera los cuartos desde Recepción si quedaron ocupados).

1. **Primera apertura con permiso:** fija la ubicación del emulador cerca de tu hostal de prueba (por ejemplo, unos 500 m). Borra los datos de la app (`adb shell pm clear pe.alpaso.app.demo`), ábrela y acepta la bienvenida. Android pide el permiso de ubicación: acepta "While using the app". Esperado: el mapa **oscuro** con sus **calles** visibles, el **punto azul** y el **ícono de cama** de tu hostal con su precio, y abajo "1 hostal con cuarto libre cerca". Captura `reportes/etapa-8g/01-mapa-al-abrir.png`. Anota cuánto tardó en aparecer el punto azul.
2. **Tocar el precio:** aparece la tarjeta del hostal; tocarla abre la ficha. Vuelve atrás y toca el mapa vacío: vuelve el panel.
3. **Panel:** súbelo y bájalo con el dedo. Captura con el panel subido: `02-panel-subido.png`.
4. **Mover el mapa:** arrástralo lejos (otro distrito): aparece "Buscar en esta zona". Tócalo: el panel muestra lo que hay en esa zona (puede ser "No hay cuartos libres"). Captura `03-buscar-zona.png`.
5. **Volver a tu ubicación:** toca el botón redondo de arriba a la derecha: el mapa vuelve al punto azul.
6. **Sin permiso:** quita el permiso de ubicación (`adb shell pm revoke pe.alpaso.app.demo android.permission.ACCESS_FINE_LOCATION` y `ACCESS_COARSE_LOCATION`), cierra la app por completo y ábrela. Esperado: sin avisos; el mapa muestra tu hostal y arriba "Usar mi ubicación". Captura `04-sin-permiso.png`. Al terminar, devuelve el permiso.
7. **Vista de lista:** el ícono de lista arriba a la derecha muestra la lista de siempre; el ícono de mapa vuelve al mapa.
8. **Mapa oscuro e íconos:** anota si las calles y los nombres de las calles se leen bien en oscuro, y si el ícono de cama se distingue. Revisa también el mapa del dueño (modo negocio → Registrar mi hostal): también oscuro.
9. **Fluidez:** mueve y acerca el mapa varias veces; anota si se traba.

## Reporte

`reportes/etapa-8g.md`, con una tabla de los pasos, el tiempo del paso 1 y las capturas en `reportes/etapa-8g/`. Súbelo como siempre.
