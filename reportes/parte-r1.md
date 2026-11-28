# Reporte local — Parte R1

**Fecha:** 28 de noviembre de 2026
**Commit probado:** 7f69ec6
**Dispositivo:** emulador `Medium_Phone_API_36.1`, Android 16 (API 36), x86_64, con 4 GB de RAM, **zona horaria GMT sin cambiar**. Servidor local con Docker (`10.0.2.2`). El panel lo abrí en el navegador de la laptop.

## Análisis y pruebas

| Comprobación | Resultado | Tiempo |
|---|---|---|
| `flutter analyze` (app) | `No issues found!` | 17 s |
| `flutter test` (app) | `+122 ~51: All tests passed!` | 29 s |
| `flutter analyze` (panel) | `No issues found!` | — |
| `flutter test` (panel) | `+7: All tests passed!` | 37 s |
| `npm run server:start` | Levantó sin errores, con los datos de la etapa 2 todavía en la base | 60 s |

## Pruebas a mano

| Paso | Resultado | Notas |
|---|---|---|
| 1. Sin franja DEMO | Pasó | No hay franja ni cinta en ninguna pantalla vista. Los botones de arriba a la derecha (Cerca de mí, ver mapa, editar hostal, papelera) quedan libres. La pasarela sigue diciendo "PASARELA DEMO · No se cobra dinero real" y el código del celular "DEMO · No se envía un mensaje real…". Capturas `parte-r1/01-sin-franja.png` y `parte-r1/03-ficha-negocio.png` |
| 2. Horas de Lima | Pasó | Ver la tabla de horas |
| 3. QR sin conexión | Pasó | En modo avión, tras cerrar y abrir la app: "Sin conexión. Te mostramos la copia guardada en tu teléfono: tu código sirve igual en recepción.", con el QR y el código, y **sin** "Cancelar". Captura `parte-r1/02-qr-sin-conexion.png` |
| 4. Explorar se actualiza | Pasó, con un detalle | Ocupé el cuarto 202 desde Recepción (el 201 estaba reservado) y el hostal desapareció de Explorar. Al liberarlo: **deslizar hacia abajo** lo hizo aparecer, y **Perfil → Explorar** también. Ver Observaciones |
| 5. Cerca de mí | Pasó | Con `geo fix` en Miraflores (esta vez sí se aplicó), Android pidió el permiso y acepté "While using the app". **No salió el aviso "Location Accuracy" de Google.** La búsqueda pasó a la ubicación y mostró "No hay cuartos libres", que es correcto: comprobé en la base que el hostal publicado más cercano está a 8,4 km de ese punto, fuera del radio de 5 km. Con el permiso bloqueado: "El permiso de ubicación está bloqueado. Actívalo en los ajustes o elige un distrito en Filtros.", con un botón "Ajustes" |
| 6. Etiquetas e íconos | Pasó | Wifi con ícono de wifi, en la ficha del cliente y en la del modo negocio. En "Editar tipo de cuarto", la papelera se llama "Eliminar". No la pulsé. Captura `parte-r1/04-editar-cuarto.png` |
| 7. Panel | Pasó | Busqué el código: "RWJAK7 · Confirmada · 28 Nov 2026 13:36 (hora de Lima)" e historial "Esperando pago · Confirmada pago aprobado". Sin franja DEMO; "Salir" queda libre |

### Horas del paso 2

Reserva "Ahora" hecha a las 18:36 UTC, que son las 13:36 en Lima:

| Dónde | Hora mostrada |
|---|---|
| Mis reservas (app, emulador en GMT) | Llegada: Hoy 13:36 · Salida: Hoy 17:36 |
| Recepción (app, dueña) | Llega 13:36 |
| Panel | 28 Nov 2026 13:36 (hora de Lima) |

Las tres coinciden con la hora de Lima.

## Errores

Ninguno.

## Observaciones

- **Explorar al volver desde el modo negocio.** Si se libera el cuarto en Recepción y se vuelve con "Volver al modo cliente", Explorar se muestra con el resultado viejo, sin el hostal. Se actualiza con el deslizamiento o al cambiar de pestaña, como pide la prueba. Lo anoto por si se quiere cubrir también ese camino.
- **El aviso de ubicación sigue visible al cambiar de pantalla.** El aviso "El permiso de ubicación está bloqueado…" de Explorar seguía en pantalla al entrar al modo negocio (se ve en `parte-r1/03-ficha-negocio.png`).
- El primer toque de "Cerca de mí" tras dar el permiso mostró un indicador de carga. La búsqueda cercana terminó bien, aunque no confirmé si vino de ese toque o del siguiente.
- Para quitar el permiso usé `adb shell pm revoke` y lo marqué como bloqueado por el usuario, que equivale a negarlo en Ajustes. Al terminar lo dejé sin bloquear.
- Instalé el APK compilado solo para x86_64 (`--target-platform android-x64`), por el poco espacio del emulador. Es el mismo código y la misma configuración.
- Al terminar apagué el servidor local y el panel. "Al Paso" quedó instalada en el emulador con el APK conectado al servidor local.
- Ningún comando modificó archivos del proyecto.
- La 1D sigue esperando: no hay release "Al Paso DEMO".
