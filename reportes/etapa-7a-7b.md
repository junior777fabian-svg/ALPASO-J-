# Reporte local — Etapa 7, partes 7A y 7B

**Fecha:** 28 de noviembre de 2026
**Commit probado:** 8d9b940
**Dispositivo:** emulador `Medium_Phone_API_36.1`, Android 16 (API 36), x86_64, con 4 GB de RAM. Servidor local con Docker (`10.0.2.2`).

## 1. Análisis, pruebas y compilación

| Comprobación | Resultado | Tiempo |
|---|---|---|
| `flutter pub get` | Sin errores | 6 s |
| `flutter analyze` | `No issues found!` | 15 s |
| `flutter test` | `+160 ~51: All tests passed!` | 67 s |
| `flutter build apk --debug --dart-define-from-file=config/demo.json` | `√ Built build\app\outputs\flutter-apk\app-debug.apk`. Compiló sin errores con `mobile_scanner` | 202 s |
| `npm run server:start` | Levantó sin errores | 27 s |

Compilé desde `P:` con `--android-project-arg=kotlin.incremental=false`, como dice `AGENTE_LOCAL.md`.

## 2. Pruebas a mano

| Paso | Resultado | Notas |
|---|---|---|
| 1. QR con la cámara | **No se pudo** completar | Hice la reserva "Ahora" con la cuenta cliente y la pagué (código `XDPPAY`). Con la dueña, en Recepción, toqué "Leer QR con la cámara". **Recién ahí** Android pidió el permiso de cámara; acepté "While using the app". La pantalla "Leer el QR de la reserva" abrió con la vista de la cámara y el texto "Apunta al QR que el cliente tiene en Mis reservas." Captura `etapa-7a-7b/01-camara.png`. **No se pudo mostrar el QR a la cámara del emulador:** puse la imagen del QR en la escena virtual (`adb emu virtualscene-image wall` y `table`, respondió `OK`), pero la cámara mira a otra parte de la escena. Para girarla hacen falta los controles de la ventana del emulador, que no puedo manejar. No comprobé "Ingresó …" |
| 2. Cámara sin permiso | Pasó | Con el permiso quitado y bloqueado: "No se pudo abrir la cámara. Al Paso no tiene permiso para usar la cámara. Actívalo en los ajustes del teléfono o escribe el código." Al terminar dejé el permiso como antes de la prueba: sin conceder y sin bloquear |
| 3. Volver del modo negocio | Pasó | Ocupé el 202 (el 201 estaba reservado) y el hostal desapareció de Explorar. En Recepción liberé el 202 y toqué "Volver al modo cliente": Explorar mostró "Hostal Prueba Local" **sin deslizar** |
| 4. Letra grande | Pasó, con un fallo en Mis reservas | Ver la tabla de abajo. Capturas `02-reservar-letra-grande.png`, `03-recepcion-letra-grande.png` y `04-mis-reservas-letra-grande.png` |
| 5. TalkBack (opcional) | No probado | TalkBack está instalado en el emulador, pero no lo activé: con TalkBack encendido los toques cambian de comportamiento y no puedo manejar la app con mis herramientas de forma confiable |

### Letra grande

Tamaño de letra al 200 % (`font_scale 2.0`, el máximo de Ajustes) y pantalla agrandada (densidad 546 en vez de 420). Al terminar dejé los dos como estaban (1.0 y 420).

| Pantalla | Resultado |
|---|---|
| Explorar | Bien. El botón "Llegada: Ahora" se ve cortado con puntos: "Llega…". Las duraciones se desplazan de lado |
| Ficha del hostal | Bien. El precio pasa debajo del nombre del cuarto |
| Reservar (con un extra) | Bien, nada cortado. Detalle: en el recuadro del total, las líneas quedan centradas y no alineadas a la izquierda |
| **Mis reservas** | **Falla:** en la tarjeta de la reserva, el código `XDPPAY` sigue a la derecha y el texto queda en una columna muy angosta. Las palabras se parten por la mitad: "Double estand / ar", "Confir / mada", y el precio "S/ 40.00" se separa en varias líneas |
| Recepción | Bien. La pista del campo se corta: "Código de la re…". Los botones "Registrar ingreso" y "Leer QR con la cámara" ocupan dos líneas y se leen completos |
| Ingresos | Bien. Los montos pasan debajo de su texto cuando no caben |

## Errores

1. **Mis reservas con letra grande.** Pasos: letra al 200 % y pantalla agrandada; entrar con una cuenta que tenga una reserva activa; abrir la pestaña Reservas. La tarjeta muestra el código a la derecha y parte las palabras del texto por la mitad ("estand / ar", "Confir / mada"). Captura `etapa-7a-7b/04-mis-reservas-letra-grande.png`.

## Observaciones

- Con letra grande se cortan con puntos "Llegada: Ahora" en Explorar ("Llega…") y la pista del código en Recepción ("Código de la re…").
- No pude probar la lectura del QR. Si quieren que la pruebe, el dueño puede abrir los controles del emulador (botón "…" → Camera) y mover la cámara virtual hacia el cartel con el QR; o puedo probarla en un teléfono real cuando se decida usar uno.
- Por falta de espacio en el emulador desinstalé Al Paso antes de instalar el APK nuevo (solo para x86_64, con el servidor local).
- Al terminar apagué el servidor local, devolví la escena de la cámara del emulador a sus imágenes de fábrica y dejé "Al Paso" instalada con la sesión de la cuenta cliente. La reserva `XDPPAY` quedó confirmada en la base local.
- Ningún comando modificó archivos del proyecto.
- La 1D sigue esperando: no hay release "Al Paso DEMO".
