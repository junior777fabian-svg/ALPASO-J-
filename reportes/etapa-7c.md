# Reporte local — Parte 7C

**Fecha:** 28 de noviembre de 2026
**Commit probado:** 7a7da1d
**Dispositivo:** emulador `Medium_Phone_API_36.1`, Android 16 (API 36), x86_64. Servidor local con Docker (`10.0.2.2`).

## 1. Pruebas y compilación

| Comprobación | Resultado | Tiempo |
|---|---|---|
| `flutter analyze` | `No issues found!` | 13 s |
| `flutter test` | `+167 ~52: All tests passed!` | 50 s |
| `flutter build apk --debug --dart-define-from-file=config/demo.json` | `√ Built build\app\outputs\flutter-apk\app-debug.apk`. **Compiló sin errores con el manifiesto nuevo** y `data_extraction_rules.xml` | 66 s |

## 2. Servidor local

| Comprobación | Resultado |
|---|---|
| `npx supabase migration up` | Aplicó `20261128090000_district_centers.sql` y `20261128100000_fix_phone_code_attempts.sql` |
| `npm run db:test` | `Files=15, Tests=327` · `15_security_audit_test.sql ..... ok` · `Result: PASS` |
| `npm run db:lint` | `No schema errors found` |
| `flutter test --tags server …` | `+52: All tests passed!` (57 s) |

## 3. Pruebas a mano

| Paso | Resultado | Notas |
|---|---|---|
| 1. Sin respaldo | Pasó | `pkgFlags=[ DEBUGGABLE HAS_CODE ALLOW_CLEAR_USER_DATA ]` y `flags=[ DEBUGGABLE HAS_CODE ALLOW_CLEAR_USER_DATA ]`. No aparece `ALLOW_BACKUP` |
| 2. Cinco intentos | Pasó | Cuenta nueva de prueba, número inventado `900000777`. Cinco veces `000000`: "El código no es correcto o ya venció." La sexta, con `123456`: "Demasiados intentos. Espera un momento y vuelve a probar." Captura `etapa-7c/02-sexto-intento.png`. Después de un minuto pedí otro código ("Cambiar número" → "Enviar código") y `123456` funcionó: volvió a Reservar con el celular verificado. No hice la reserva |
| 3. Cerrar sesión borra la copia | **Falló** | Lo que se ve, bien: en modo avión, tras cerrar y abrir la app, Reservas dice "Aún no tienes reservas · Inicia sesión para ver tus reservas…" (captura `01-sin-sesion-modo-avion.png`). Pero **la copia sigue guardada en el teléfono**. Ver Errores |

## Errores

1. **Cerrar sesión no borra la copia de las reservas del teléfono.** Pasos:
   1. Entrar con la cuenta cliente, que tiene una reserva confirmada (`R34GHW`), y abrir Reservas.
   2. Perfil → Cerrar sesión.
   3. Revisar las preferencias de la app (es la compilación debug): `adb shell run-as pe.alpaso.app cat /data/data/pe.alpaso.app/shared_prefs/FlutterSharedPreferences.xml`.

   Resultado: sigue la clave `flutter.my_bookings_cache_v1:<id de la cuenta cliente>` y el archivo contiene `R34GHW`. Lo repetí dos veces, antes y después de cerrar y abrir la app, con el mismo resultado. La app no la muestra porque no hay sesión, pero el código queda guardado en el teléfono. En `profile_screen.dart`, `_signOut` llama a `forgetOfflineCopy()`. No sé por qué la clave sigue: quizá Reservas la vuelve a guardar después de borrarla.

## Observaciones

- Creé en la base local una cuenta de prueba nueva ("Cliente Tres", correo `@example.test`) para el paso 2. Quedó con el celular de prueba `900000777` verificado.
- Al terminar desactivé el modo avión y apagué el servidor local. "Al Paso" quedó instalada en el emulador con la sesión de la cuenta de prueba nueva.
- Ningún comando modificó archivos del proyecto.
