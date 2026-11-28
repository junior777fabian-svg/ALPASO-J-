# Reporte local — Parte 7A2

**Fecha:** 28 de noviembre de 2026
**Commit probado:** 7a7da1d (incluye 7A2 y 7C)
**Dispositivo:** emulador `Medium_Phone_API_36.1`, Android 16 (API 36), x86_64, con 4 GB de RAM. Servidor local con Docker (`10.0.2.2`).

## 1. Análisis y pruebas

| Comprobación | Resultado | Tiempo |
|---|---|---|
| `flutter pub get` | Sin errores | 4 s |
| `flutter analyze` | `No issues found!` | 13 s |
| `flutter test` | `+167 ~52: All tests passed!` | 50 s |

## 2. Servidor local

| Comprobación | Resultado |
|---|---|
| `npm run server:start` | Levantó sin errores |
| `npx supabase migration up` | Aplicó `20261128090000_district_centers.sql` y `20261128100000_fix_phone_code_attempts.sql` |
| `npm run db:test` | `Files=15, Tests=327` · `Result: PASS` |

Compilé e instalé la app contra `10.0.2.2` (solo x86_64, por el espacio del emulador).

## 3. Pruebas a mano

| Paso | Resultado | Notas |
|---|---|---|
| 1. El mapa va al distrito | Pasó | Al elegir San Isidro, el mapa se movió a San Isidro. Captura `etapa-7a2/01-mapa-distrito.png` |
| 2. Mi ubicación lejos del distrito | Pasó | Ver la nota sobre la ubicación. Android pidió el permiso y acepté "While using the app". Con el emulador en el Callao: "El pin está a 10.6 km del centro de San Isidro. Revisa que el distrito y el pin sean los correctos.", con el triángulo. Captura `02-aviso-pin.png` |
| 3. Mi ubicación dentro del distrito | Pasó | Con el emulador en San Isidro (`-12.097, -77.035`), el aviso desapareció. No guardé el hostal |
| 4. Mi ubicación sin permiso | Pasó, con un detalle | "El permiso de ubicación está bloqueado. Actívalo en los ajustes o elige un distrito en Filtros.", con botón "Ajustes". En esta pantalla no hay "Filtros": es el mismo texto de Explorar. Captura `05-sin-permiso.png`. Al terminar dejé el permiso como estaba (concedido) |
| 5. Letra grande | Pasó | Ver la tabla. Al terminar dejé la letra y la pantalla como estaban |
| 6. QR con la cámara (opcional) | Pendiente | Pendiente para un teléfono real |

### Letra grande

Letra al 200 % (`font_scale 2.0`) y pantalla agrandada (densidad 546 en vez de 420).

| Pantalla | Resultado |
|---|---|
| Mis reservas | Pasó. En la reserva activa, el código `R34GHW` queda debajo del texto y no se parte ninguna palabra. Captura `03-mis-reservas-letra-grande.png` |
| Explorar | Pasó. "Llegada: Ahora" se lee completo y "Filtros" queda debajo. Captura `04-explorar-letra-grande.png` |
| Reservar | Pasó. Las líneas del total quedan alineadas a la izquierda y "Total" y "S/ 43.00" en la misma línea |
| Modo negocio | Pasó. "Publicado" queda debajo del nombre y la dirección. Captura `06-modo-negocio-letra-grande.png` |

## Errores

1. **El aviso de permiso bloqueado no se va solo y tapa "Volver al modo cliente".** Pasos: con el permiso de ubicación bloqueado, en Registrar hostal tocar "Mi ubicación" y volver atrás a Modo negocio. El aviso "El permiso de ubicación está bloqueado…" sigue abajo en la pantalla de Modo negocio, más de 40 segundos, sobre el botón "Volver al modo cliente", que no se puede tocar. Se quita solo deslizándolo hacia abajo. Lo vi con la letra grande. Captura `etapa-7a2/07-aviso-tapa-volver.png`.

## Observaciones

- **Ubicación del emulador.** `adb emu geo fix` respondió `OK`, pero la ubicación no cambió: seguía la de Miraflores de la parte R1. La cambié con el proveedor de prueba de Android (`cmd location providers set-test-provider-location`). Para eso permití la ubicación de prueba al shell del emulador (`appops set com.android.shell android:mock_location allow`). Al terminar quité los proveedores de prueba y volví a dejar `deny`.
- **"Mi ubicación" tarda.** Cada toque tardó entre 10 y 20 segundos en mover el pin, con el botón cargando. En el emulador puede deberse a que la ubicación de prueba se fija una sola vez. Conviene revisarlo en un teléfono real.
- Con la ubicación en Miraflores (`-12.1211, -77.0297`), el primer toque no mostró aviso. No sé a cuántos km del centro de San Isidro está ese punto ni desde cuántos km sale el aviso.
- Ningún comando modificó archivos del proyecto.
