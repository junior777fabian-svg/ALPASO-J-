# Reporte local — Parte 7D

**Fecha:** 28 de noviembre de 2026
**Commit probado:** 7a1a40b
**Dispositivo:** emulador `Medium_Phone_API_36.1`, Android 16 (API 36), x86_64. Servidor local con Docker (`10.0.2.2`).

## 1. Pruebas y compilación

| Comprobación | Resultado | Tiempo |
|---|---|---|
| `flutter pub get` | Sin errores | 4 s |
| `flutter analyze` | `No issues found!` | 21 s |
| `flutter test` | `+171 ~52: All tests passed!` | 135 s |
| `flutter build apk --debug --dart-define-from-file=config/demo.json` | `√ Built build\app\outputs\flutter-apk\app-debug.apk`. **Compiló sin errores con los recursos nuevos** | 123 s |

Para las pruebas a mano levanté el servidor local (`migration up`: nada pendiente), desinstalé la versión anterior e instalé el APK contra `10.0.2.2` (solo x86_64).

## 2. Pruebas a mano

| Paso | Resultado | Notas |
|---|---|---|
| 1. Ícono | Pasó | En el cajón de apps, la cama de líneas doradas sobre fondo carbón, completa y sin recortes. Captura `etapa-7d/01-icono.png` (recortada para no mostrar las otras apps del emulador) |
| 2. Forma del ícono | No se pudo | "Wallpaper & style" → "Icons" ofrece Circle, Square, 4-sided cookie, 7-sided cookie y Arch. Elegí Square y "Apply", pero en el cajón **todos** los íconos siguieron redondos, no solo el de Al Paso: el lanzador del emulador no aplicó el cambio. Lo dejé otra vez en Circle |
| 3. Arranque | Pasó | Cerré la app con `force-stop` y la abrí. Tomé 8 capturas seguidas: la primera es la pantalla de inicio y las otras 7, fondo carbón con la cama al centro. Ninguna salió blanca. Después apareció Explorar. Captura `02-arranque.png`. No grabé video: sin `ffmpeg` no puedo sacar cuadros de la grabación |
| 4. Apps recientes | Pasó | La tarjeta muestra el ícono y "Al Paso", con Explorar debajo. Captura `03-recientes.png` |
| 5. Cerrar sesión borra la copia | Pasó | Con la cuenta cliente, abrí Reservas. Con sesión, las preferencias tenían `my_bookings_cache_v1:<id>` y el código `R34GHW`. Tras Perfil → Cerrar sesión, `run-as … cat FlutterSharedPreferences.xml` ya no tiene ninguno de los dos. Nota: esa reserva ya estaba en "No llegó"; la clave y el código se guardaban igual |
| 6. El aviso se va solo | Pasó | Con el permiso bloqueado: "El permiso de ubicación está bloqueado. Actívalo en los ajustes o mueve el mapa hasta la puerta del hostal.", con "Ajustes" y sin "Filtros". Desapareció solo en unos 7 s (cada lectura de pantalla tarda 1 a 2 s). Al volver atrás con el aviso visible, Modo negocio no lo mostraba y "Volver al modo cliente" funcionó. Captura `04-aviso-mapa.png`. Al terminar dejé el permiso como antes: sin conceder y sin bloquear |
| 7. "Mi ubicación" rápido | Pasó | Con el permiso concedido y la ubicación de prueba en el Callao, distrito San Isidro. El primer toque mostró "El pin está a 10.6 km…" en la primera lectura de pantalla; no saqué el tiempo exacto. Después moví el mapa (11.0 km) y toqué otra vez, dos veces: el pin volvió a 10.6 km en 2,4 s y 2,7 s. Una lectura de pantalla sola tarda 2,3 s, así que el pin se movió casi al instante. En 7A2 tardaba entre 10 y 20 s |

## Errores

Ninguno.

## Observaciones

- En el emulador también hay otra app llamada "Al paso" con el ícono de Flutter (paquete `com.alpaso.mobile`). No es esta app (`pe.alpaso.app`) y no la toqué.
- Para fijar la ubicación usé otra vez el proveedor de prueba de Android y la permití al shell (`appops … mock_location allow`). Al terminar quité los proveedores y dejé `deny`.
- Al terminar apagué el servidor local. "Al Paso" quedó instalada con la sesión de la cuenta dueña.
- Ningún comando modificó archivos del proyecto.
