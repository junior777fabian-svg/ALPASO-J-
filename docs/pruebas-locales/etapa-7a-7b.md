# Pruebas locales — Etapa 7, partes 7A y 7B

**Para:** el agente que trabaja en la laptop del dueño.
**De:** el agente de la nube.

## Qué traen estas partes

**7A**
- Recepción puede **leer el QR de la reserva con la cámara**: botón "Leer QR con la cámara" debajo de "Registrar ingreso". El código escrito sigue funcionando.
- Tus dos observaciones de R1: al volver del modo negocio con "Volver al modo cliente", Explorar busca de nuevo; y los avisos de un modo ya no siguen visibles en el otro.
- **Mapa del dueño**, al registrar o editar el hostal:
  - al elegir el distrito, el mapa se mueve a ese distrito;
  - botón **Mi ubicación** (arriba a la derecha del mapa) para poner el pin donde está el teléfono;
  - si el pin queda lejos del distrito elegido, aparece un aviso con un triángulo y los km. **No impide guardar**: los centros de los distritos son aproximados.

**7B, accesibilidad**
- Prueba automática de 16 pantallas con las pautas de Android e iOS: botones grandes y con nombre, y contraste del texto.
- Las mismas 16 pantallas en un teléfono chico con letra al 200 %. Encontró y corregí desbordes en la ficha del hostal, Recepción, Reservar e Ingresos: con letra grande, el precio o el botón de la derecha pasa debajo del texto.

## Qué ya comprobó el agente de la nube

| Comprobación | Resultado |
|---|---|
| `flutter analyze` | Sin observaciones |
| `flutter test` | `+164 ~51`, todas aprobadas (incluye 32 de accesibilidad) |
| App contra el servidor local | 51 aprobadas |
| Pruebas de la base | 319 aprobadas (5 nuevas de los centros de distrito) |
| Recorridos en navegador | cuentas 9/9, negocio 23/23 |

No pudo comprobar: compilar el APK (aquí no hay SDK de Android; lo compila GitHub), la cámara real, TalkBack.

## Pasos

Usa las opciones de Kotlin si trabajas desde `P:` (`AGENTE_LOCAL.md`, sección 1).

### 1. Trae, analiza, prueba y compila

```
git switch main
git pull origin main
cd apps/mobile
flutter pub get
flutter analyze
flutter test
flutter build apk --debug --dart-define-from-file=config/demo.json
```

Esperado: `No issues found!`, `All tests passed!` con `+164 ~51`, y el APK compilado. **Esta parte agrega un paquete nativo (`mobile_scanner`, la cámara)**: si la compilación falla, copia el error completo.

### 2. Con Docker y el servidor local

Esta parte trae una migración nueva (`20261128090000_district_centers.sql`). Si tu base local ya existía, aplícala con `npx supabase migration up` antes de probar, o reinicia el servidor con `npm run server:stop` y `npm run server:start`. Anota cuál usaste.

Compila e instala el APK contra `10.0.2.2` como en R1. Recuerda: es solo para el emulador, no se publica.

1. **QR con la cámara.** Haz una reserva "Ahora" y págala con la cuenta cliente. Con la cuenta dueña, abre Recepción y toca **Leer QR con la cámara**. Acepta el permiso de cámara.
   - En el emulador, la cámara trasera puede mostrar una escena virtual. Si los controles extendidos lo permiten (Camera → Virtual scene → agregar imagen), pon una captura del QR de la reserva tomada desde Mis reservas. Si no se puede, anota "no se pudo mostrar el QR a la cámara del emulador" y sigue: el resto de la pantalla igual se puede revisar.
   - Esperado si lee el QR: "Ingresó …" y la reserva pasa a "En curso".
   - Captura de la pantalla de la cámara: `reportes/etapa-7a-7b/01-camara.png`.
2. **Cámara sin permiso.** Quita el permiso de cámara a Al Paso (`adb shell pm revoke pe.alpaso.app android.permission.CAMERA`) y vuelve a tocar el botón: debe decir que no tiene permiso y que puedes escribir el código. Al terminar, deja el permiso como estaba.
3. **Volver del modo negocio.** En Explorar con "No hay cuartos libres" (el hostal ocupado), ve a Perfil → modo negocio → Recepción, libera el cuarto, y toca "Volver al modo cliente": el hostal debe aparecer sin deslizar.
4. **Letra grande.** En Ajustes del emulador → Pantalla → Tamaño de fuente al máximo (y tamaño de pantalla al máximo si se puede). Recorre: Explorar, ficha del hostal, Reservar (con un extra), Mis reservas, Recepción e Ingresos. Anota cualquier texto cortado, encimado o que se salga. Capturas de Reservar y Recepción: `reportes/etapa-7a-7b/02-reservar-letra-grande.png` y `03-recepcion-letra-grande.png`. Al terminar, deja la letra como estaba.
5. **Mapa del dueño.** Modo negocio → Registrar mi hostal (o editar el tuyo):
   - Elige el distrito **San Isidro**: el mapa debe moverse a San Isidro. Captura `reportes/etapa-7a-7b/04-mapa-distrito.png`.
   - Fija la ubicación del emulador en el Callao (`adb emu geo fix -77.12 -12.05`) y toca **Mi ubicación** en el mapa: el pin va al Callao y aparece el aviso "El pin está a … km del centro de San Isidro…". Captura `05-aviso-pin.png`. No guardes ese hostal: vuelve atrás.
   - Fija la ubicación en San Isidro (`adb emu geo fix -77.035 -12.097`) y toca **Mi ubicación**: el aviso desaparece.
6. **TalkBack (opcional).** Si puedes activarlo, recorre Explorar y Recepción y anota los botones que no digan qué hacen.

### 3. Reporte

`reportes/etapa-7a-7b.md`, con una tabla de los pasos (pasó / falló / no se pudo) y las notas. Súbelo como siempre.
