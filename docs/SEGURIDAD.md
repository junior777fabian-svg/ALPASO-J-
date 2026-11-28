# Al Paso — Revisión de seguridad (parte 7C)

**Fecha:** 28 de noviembre de 2026.
**Alcance:** base de datos y funciones del servidor, app móvil y repositorio. No incluye los servicios reales (pasarela, SMS, correo), que llegan en la etapa 8 y tendrán su propia revisión.

## 1. Error encontrado y corregido

| Qué | Riesgo | Corrección |
|---|---|---|
| El límite de 5 intentos del código del celular no funcionaba: el error deshacía la suma del intento y el contador quedaba en 0 | Con SMS reales, alguien podría probar los 1 000 000 de códigos posibles y verificar un celular ajeno | `20261128100000_fix_phone_code_attempts.sql`: un código equivocado devuelve nulo y el intento queda contado. Lo comprueban una prueba de la base con intentos reales y una prueba de la app contra el servidor |

La prueba anterior no lo detectaba porque ponía el contador en 5 a mano. Ahora cuenta intentos de verdad.

## 2. Lo que se revisó y está bien

**Base de datos.** Lo vigila `supabase/tests/15_security_audit_test.sql`, que recorre todo lo que existe, también lo que se agregue después:
- Todas las tablas tienen reglas por fila (RLS).
- Toda función con privilegios fija su `search_path`.
- Ninguna función queda abierta a todos por omisión.
- Sin cuenta no se escribe directo en ninguna tabla. Sin cuenta solo se buscan hostales, se cotiza y se registra un reclamo.
- El esquema `private` no da acceso a ninguna tabla y no está publicado en la API.
- No hay vistas públicas.

**Reglas del negocio en el servidor**, con sus pruebas desde las etapas 2 a 6:
- El precio, la disponibilidad y el estado de la reserva los decide el servidor.
- El pago solo se confirma por `private.apply_payment_event`, una sola vez por evento.
- La pasarela demo se niega a funcionar si el conector de pagos no es `demo`.

**Límites de uso:**
- Una reserva sin pagar por cuenta.
- 5 incidencias de soporte por hora.
- 20 reclamos por minuto en total.
- Un código de celular por minuto y 5 intentos por código.
- Topes de hostales abiertos, cuartos e invitaciones.

**Fotos:** solo JPG, PNG o WebP, de hasta 5 MB, y solo el dueño sube o borra las de su hostal.

**App Android:**
- El tráfico sin cifrar (`http`) solo se permite en la versión de depuración, hacia el servidor local.
- **Nuevo:** la app no se copia al respaldo de Google ni al pasar a otro teléfono (`allowBackup="false"` y `data_extraction_rules.xml`). Guarda la sesión y los códigos de ingreso.
- **Nuevo:** al cerrar sesión o eliminar la cuenta, se borra del teléfono la copia de las reservas que sirve para verlas sin conexión.
- **Nuevo:** la app de tiendas nunca muestra la pasarela demo ni un código de celular demo, aunque el servidor esté mal configurado con esos conectores. Antes solo lo impedía el servidor.

**Repositorio:** no tiene llaves, contraseñas reales, correos personales ni archivos de firma, tampoco en el historial. Las contraseñas que aparecen son de cuentas de prueba inventadas. La configuración local de los agentes (`.claude/settings.local.json`) está excluida.

## 3. Riesgos aceptados por ahora

| Qué | Por qué se acepta | Cuándo se revisa |
|---|---|---|
| Los códigos de invitación de recepcionistas se pueden probar sin límite de intentos | Son 8 caracteres de 32 posibles (más de un billón de combinaciones), vencen en 2 días y cada hostal tiene pocas abiertas. Probándolos sin parar, la probabilidad de acertar en 2 días es menor a 1 en 10 000 | Etapa 8, con el límite de pedidos del servidor de producción |
| La sesión se guarda en el almacenamiento normal de la app, no en el llavero cifrado del teléfono | Es el almacenamiento privado de la app; solo un teléfono con acceso de administrador (rooteado) lo lee. Pasarla al llavero agrega otro paquete nativo | Antes de publicar (etapa 9) |
| No se confirma el correo al registrarse | Falta el servicio de correo (etapa 8) | Etapa 8 |
| Sin captcha en el registro ni en el Libro de Reclamaciones | Hay límites de uso; el captcha necesita un servicio externo | Etapa 8, si hace falta |

## 4. Pendiente para producción (etapa 8)

- Activar en Supabase la protección contra contraseñas filtradas (plan Pro) y revisar los límites de pedidos de la API.
- Comprobar que el entorno de producción tenga `payments_provider` y `otp_provider` distintos de `demo`. Si no, la app de tiendas muestra "no disponible" en vez de la pasarela demo o del código demo.
- Revisar con el proveedor de pagos la firma de sus avisos (webhooks) antes de confirmar pagos reales.
