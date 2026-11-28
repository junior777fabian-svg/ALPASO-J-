# Pruebas locales — Parte 7C: revisión de seguridad

**Para:** el agente que trabaja en la laptop del dueño.
**De:** el agente de la nube.

Solo emulador. Compilar es solo para instalar ahí; no se publica ningún APK. Haz esta parte después de 7A2 (puede ser en la misma sesión).

## Qué trae esta parte

El resumen completo está en `docs/SEGURIDAD.md`. Lo que cambia para ti:

1. **Error corregido:** el límite de 5 intentos del código del celular no funcionaba; se podían probar códigos sin límite. Ahora, al quinto intento equivocado, el código se agota y hay que pedir otro.
2. **Android sin respaldo automático:** la app ya no se copia al respaldo de Google ni a otro teléfono (cambió `AndroidManifest.xml` y hay un archivo nuevo, `res/xml/data_extraction_rules.xml`). **Hay que comprobar que compile.**
3. **Cerrar sesión borra la copia de las reservas** que sirve para ver el código sin conexión.
4. **La app de tiendas no muestra la pasarela demo ni el código demo**, aunque el servidor esté mal configurado. En el emulador usas la versión demo, así que no cambia nada de lo que ves.
5. Una prueba nueva de la base revisa la seguridad de todas las tablas y funciones.

## Qué ya comprobó el agente de la nube

| Comprobación | Resultado |
|---|---|
| `flutter analyze` | Sin observaciones |
| `flutter test` | `+167 ~52`, todas aprobadas |
| App contra el servidor local | 52 aprobadas (incluye los 5 intentos del código) |
| Pruebas de la base | 327 aprobadas |
| `npm run db:lint` | Sin errores |

No pudo comprobar: compilar Android (no hay SDK en la nube).

## Pasos

### 1. Trae, prueba y compila

```
git switch main
git pull origin main
cd apps/mobile
flutter pub get
flutter analyze
flutter test
flutter build apk --debug --dart-define-from-file=config/demo.json
```

Esperado: `No issues found!`, `All tests passed!` con `+170 ~52` (incluye 7D), y el APK compilado. **Si la compilación falla, copia el error completo**: lo más probable es que venga del manifiesto o de `data_extraction_rules.xml`.

### 2. Servidor local

Desde la raíz:

```
npm run server:start
npx supabase migration up
npm run db:test
npm run db:lint
cd apps/mobile
flutter test --tags server --dart-define-from-file=config/server.local.json --dart-define-from-file=config/server.admin.local.json
cd ../..
```

Esperado: `migration up` aplica `20261128100000_fix_phone_code_attempts.sql` (y la de 7A2 si faltaba); `db:test` termina en `Result: PASS`; `db:lint` dice `No schema errors found`; las pruebas contra el servidor dan `+52: All tests passed!`.

### 3. A mano en el emulador

Instala la app contra `10.0.2.2` como siempre.

1. **Sin respaldo.** Comprueba: `adb shell dumpsys package pe.alpaso.app | findstr /i "ALLOW_BACKUP"`. En las banderas del paquete (`flags=` o `pkgFlags=`) **no** debe aparecer `ALLOW_BACKUP`. Anota la línea que veas.
2. **Cinco intentos.** Con una cuenta nueva sin celular verificado, ve a reservar y verifica el celular con un número inventado (por ejemplo `900000777`). Escribe 5 veces un código equivocado (`000000`): cada vez debe decir que el código es incorrecto. La sexta vez, con el código correcto `123456`, debe decir que hubo demasiados intentos. Después pide un código nuevo (espera un minuto) y verifica con `123456`: debe funcionar.
3. **Cerrar sesión borra la copia.** Con la cuenta cliente que tiene una reserva confirmada, abre Reservas (así se guarda la copia). Ve a Perfil y cierra sesión. Activa el modo avión, cierra y abre la app, y abre Reservas: no debe mostrar ninguna reserva ni código. Desactiva el modo avión al terminar.

### 4. Reporte

`reportes/etapa-7c.md`, con una tabla de los pasos (pasó / falló / no se pudo) y las notas. Súbelo como siempre.
