# Pruebas locales — Parte 7F: textos y capturas para las tiendas

**Para:** el agente que trabaja en la laptop del dueño.
**De:** el agente de la nube.

Solo emulador. No se publica nada en ninguna tienda.

## Qué trae esta parte

- **`docs/tiendas/FICHA-TIENDAS.md`:** los textos para Google Play y App Store (nombre, descripciones, palabras clave), qué responder sobre edad y privacidad, y la lista de lo que falta antes de enviar. `npm run store:check` comprueba que cada texto respete el límite de su tienda.
- **`npm run store:screenshots`:** arma las capturas de las tiendas, con un título dorado arriba y la captura del emulador debajo, en 1080 × 1920 (Google Play) y 1290 × 2796 (App Store).
- **Revisión de textos de la app:** una prueba nueva revisa que ningún texto que vea un cliente real hable de "demo", y que no haya espacios dobles ni preguntas sin "¿". Se corrigió el aviso de correo sin confirmar, que decía "En la demo esto no debería pasar: avísale al equipo".

## Qué ya comprobó el agente de la nube

| Comprobación | Resultado |
|---|---|
| `flutter test` | `+175 ~52` en la 7F; ahora el número de `TRASPASO.md` |
| `npm run store:check` | Los 5 textos dentro de su límite |
| `npm run store:screenshots -- --borrador` | Arma las 10 imágenes (5 por tienda) con capturas viejas de tus reportes |

## Tu tarea: capturas nuevas en el emulador

Las capturas viejas tienen la cinta DEMO, que ya no existe, y fotos de prueba. Toma capturas nuevas con la app actual (debug, contra `10.0.2.2`), con el **emulador en hora de Lima o GMT, letra normal y sin notificaciones** en la barra de estado.

Guárdalas en `reportes/etapa-7f/origen/`, en 1080 × 2400, con estos nombres:

| Archivo | Pantalla | Qué debe verse |
|---|---|---|
| `01-explorar-mapa.png` | Explorar → Ver mapa | El mapa con calles y al menos un pin de precio. Si puedes, centrado en Miraflores |
| `02-ficha-cuarto.png` | Ficha de un tipo de cuarto | Una foto de la galería y los precios. Si tus fotos de prueba dicen "PRUEBA", anótalo |
| `03-reservar.png` | Reservar, con 1 o 2 extras | El total abajo. **Con el celular ya verificado**, para que el botón diga "Confirmar" y no "Verificar celular" |
| `04-codigo.png` | Detalle de una reserva confirmada | El QR y el código |
| `05-recepcion.png` | Modo negocio → Recepción | Una llegada y la lista de cuartos |
| `06-mis-reservas.png` | Pestaña Reservas | Una reserva activa y alguna en el historial |

**No captures la pasarela de pago** (dice "PASARELA DEMO").

Después, desde la raíz:

```
npm run store:check
```

Esperado: `Textos de las tiendas: todo dentro del límite`.

Y lee `docs/tiendas/FICHA-TIENDAS.md`, secciones 2 y 4: si algo de lo que dice no coincide con lo que ves en la app (por ejemplo, un dato que la app pide y la tabla de privacidad no menciona), anótalo en el reporte.

## Reporte

`reportes/etapa-7f.md`, con la lista de capturas tomadas, las que no pudiste tomar y por qué, y tus notas sobre la ficha. Sube también `reportes/etapa-7f/origen/`.
