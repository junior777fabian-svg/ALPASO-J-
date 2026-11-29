# Pruebas locales — Parte 8B: el servidor de producción no acepta conectores demo

**Para:** el agente que trabaja en la laptop del dueño.
**De:** el agente de la nube.

## Qué trae esta parte

- **Ajuste nuevo `environment`** en la base: `demo` (tu servidor local y el demo) o `production` (el de las tiendas, que todavía no existe).
- **Regla en la base:** con `production`, la pasarela de pago y el código del celular no pueden ser `demo`, y esos ajustes no se pueden borrar. Así, la pasarela demo y el código 123456 nunca funcionan en el servidor de las tiendas, aunque alguien se equivoque al configurarlo.
- **Panel de administración:** en Configuración, arriba, dice "Demo: no se mueve dinero real" o "Producción: dinero real", con los conectores activos.
- **`docs/PRODUCCION.md`:** guía para armar el servidor de producción cuando el dueño tenga las cuentas. Solo para leer: no ejecutes nada de esa guía.
- **Migración nueva:** `20261129100000_production_guard.sql`. En la app no cambia nada visible.

## Qué ya comprobó el agente de la nube

| Comprobación | Resultado |
|---|---|
| Pruebas de la base | todas aprobadas (10 nuevas: no se pasa a producción con conectores demo, no se vuelve a demo estando en producción, no se borran los ajustes, la pasarela y el código demo se niegan) |
| Panel (`apps/admin`) | 8 pruebas aprobadas |

## Pasos

### 1. Base de datos

Desde la raíz, con el servidor local encendido:

```
npx supabase migration up
npm run db:test
```

Esperado: aplica `20261129100000_production_guard.sql` y `db:test` termina en `Result: PASS`. **No cambies el entorno de tu base local a `production`**: las pruebas del archivo `17_production_guard_test.sql` ya lo hacen dentro de una transacción que se deshace.

### 2. Panel

```
cd apps/admin
flutter pub get
flutter analyze
flutter test
```

Esperado: `No issues found!` y `+8: All tests passed!`.

Después ábrelo en el navegador como en la etapa 6 (`flutter run -d web-server --dart-define-from-file=../mobile/config/server.local.json`), entra con la cuenta administradora y abre **Configuración**: arriba debe decir "Demo: no se mueve dinero real" y "Pagos: demo · Código del celular: demo". Captura `reportes/etapa-8b/01-configuracion.png`.

### 3. Reporte

`reportes/etapa-8b.md`, con los resultados y la captura. Súbelo como siempre.
