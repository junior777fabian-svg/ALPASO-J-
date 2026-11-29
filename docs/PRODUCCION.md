# Servidor de producción (etapa 8)

**Estado:** guía preparada; **no se ejecuta todavía**. Es el servidor de la app de tiendas, con dinero real. Se arma cuando el dueño tenga las cuentas de la sección 1. Hasta entonces, todo se prueba en el servidor local y en el demo (`docs/ENTORNO-DEMO.md`).

La base ya protege lo más importante (parte 8B): con `environment = 'production'` **no acepta conectores demo**, ni para pagos ni para el código del celular, y esos ajustes no se pueden borrar.

## 1. Qué tiene que conseguir el dueño antes

| Qué | Para qué | Costo aproximado |
|---|---|---|
| Proyecto de Supabase **Pro** (región São Paulo) | Servidor de producción con copias de seguridad diarias | US$ 25 al mes |
| Cuenta en una pasarela (Culqi, Izipay o Mercado Pago), con RUC | Cobrar con tarjeta y Yape | Comisión por venta |
| Proveedor de SMS o WhatsApp | Enviar el código del celular | Por mensaje |
| Dominio propio (por ejemplo `alpaso.pe`) | Páginas legales, correo de soporte y correos de la app | Unos US$ 30 al año |
| Servicio de correo (por ejemplo Resend o Brevo) | Confirmar cuentas y recuperar contraseñas | Plan gratuito al inicio |
| Proyecto de Firebase | Avisos push en Android (y acceso con Google) | Gratis |

## 2. Orden para armarlo

Cada paso lo puede hacer el agente de la nube con los datos que el dueño cargue como secretos de GitHub, igual que en el demo. **Nunca** se escriben llaves en el repositorio ni en el chat.

1. **Crear el proyecto** `alpaso-prod` en Supabase (Pro, São Paulo) y guardar su contraseña de base de datos en el gestor de contraseñas del dueño.
2. **Aplicar las migraciones** de `supabase/migrations/` (como hace `demo.yml`, con otra automatización `prod.yml` que se escribirá en ese momento y que **solo corre a mano**).
3. **Cuentas** (Authentication):
   - Confirmación de correo **encendida**, con el servicio de correo y el dominio propio.
   - Contraseñas de al menos 8 caracteres y protección contra contraseñas filtradas (plan Pro).
   - Direcciones de redirección: solo las de la app y las del dominio.
4. **Conectores reales**, en este orden:
   1. `update private.app_settings set value = '"<pasarela>"' where key = 'payments_provider';`
   2. `update private.app_settings set value = '"<proveedor-sms>"' where key = 'otp_provider';`
   3. Recién entonces: `update private.app_settings set value = '"production"' where key = 'environment';`
   Si se intenta el paso 3 con algún conector en demo, la base lo rechaza (`demo_connector_in_production`).
5. **Llaves de la pasarela y del SMS** como secretos del servidor (funciones del servidor), nunca en la app.
6. **Primer administrador:** `insert into private.admins (user_id) values ('<id de la cuenta>');`, desde el editor SQL del proyecto.
7. **Páginas legales** de `apps/site/` publicadas en el dominio, con `config.js` apuntando al proyecto de producción (para el Libro de Reclamaciones).
8. **La app de tiendas** se compila con `apps/mobile/config/prod.json`, copiado de `prod.example.json` con la dirección y la llave publicable del proyecto. Ese archivo no se sube al repositorio. La app de tiendas exige https y nunca muestra la pasarela ni el código demo.

## 3. Comprobaciones antes de abrir al público

- [ ] `get_public_settings()` devuelve `environment: production` y conectores reales.
- [ ] Las pruebas de la base (`npm run db:test`) pasan contra una copia del proyecto, nunca contra producción con datos reales.
- [ ] Un pago real pequeño, con devolución, en el modo de pruebas de la pasarela y después en real.
- [ ] Un código de celular real llega por SMS.
- [ ] Copias de seguridad diarias activas (Pro) y alguien sabe restaurar una.
- [ ] `docs/SEGURIDAD.md`, sección 4, revisada.
