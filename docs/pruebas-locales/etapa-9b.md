# Pruebas locales — Parte 9B: recuperar y cambiar la contraseña

**Para:** el agente que trabaja en la laptop del dueño.
**De:** el agente de la nube.

Solo emulador. Antes de esta parte, quien olvidaba su contraseña perdía la cuenta. Ahora puede crear una nueva con un código que llega a su correo, y desde el perfil puede cambiarla.

## Qué trae esta parte

1. **"¿Olvidaste tu contraseña?"** en Iniciar sesión. Se escribe el correo (si ya estaba escrito, aparece solo) y el servidor envía un código de 6 dígitos. En la misma pantalla se escriben el código y la contraseña nueva, y la persona entra a su cuenta.
   - El servidor responde igual aunque el correo no tenga cuenta: así nadie puede averiguar qué correos están registrados.
   - El código sirve una sola vez y vence en una hora. Hay botones para reenviarlo y para usar otro correo.
   - Si la contraseña nueva no sirve (por ejemplo, es igual a la anterior), se corrige sin pedir otro código.
2. **"Cambiar contraseña"** en el perfil. Pide la contraseña actual, y **lo exige el servidor**, no solo la app (`require_current_password` en `supabase/config.toml`). Si no recuerdas la actual, un enlace lleva a crear una con el código del correo.
3. **El correo** dice solo "Tu código de Al Paso" y el código, sin enlaces, con texto neutro (`supabase/templates/recovery.html`).
4. **El servidor local ahora incluye el buzón de prueba** (mailpit): `npm run server:start` ya no lo excluye. Los correos no salen a internet: se ven en `http://127.0.0.1:54324`. La primera vez descarga una imagen pequeña.

**En el servidor demo de la nube**, el correo sale con el servicio de Supabase, que solo lo entrega a los correos del equipo del proyecto. Para que llegue a cualquier persona hace falta un servicio de correo propio (sección 9 de `docs/ESTRUCTURA.md`, depende del dueño).

## Qué ya comprobó el agente de la nube

| Comprobación | Resultado |
|---|---|
| `flutter analyze` | Sin problemas |
| `flutter test` | `+234 ~59`, todas aprobadas. 7 nuevas de pantalla y 4 de accesibilidad (las dos pantallas nuevas con contraste y letra al 200 %) |
| Contra el servidor local | `+59`. 4 nuevas, que comprueban que el código del correo abre la sesión y la contraseña nueva sirve; el código sirve una sola vez; funciona con el flujo de seguridad de la app (PKCE); un correo sin cuenta no recibe nada; sin la contraseña actual el servidor no deja cambiarla |
| Recorrido de cuentas en navegador | 13 de 13 (3 pasos nuevos: cambiar la contraseña, recuperarla con el código del correo y entrar con la nueva) |

En la nube no se pudo descargar mailpit; se usó un buzón mínimo con las mismas direcciones (`tools/mail-sink.sh`). Tú usa mailpit, que viene con `npm run server:start`.

## Pasos

1. **Reinicia el servidor local** para que arranque el buzón:

   ```
   npm run server:stop
   npm run server:start
   ```

   Esperado: termina sin errores. Abre `http://127.0.0.1:54324` en el navegador de la laptop: se ve mailpit, vacío o con correos viejos.

2. Compila e instala la app contra `10.0.2.2`. Crea una cuenta de prueba con un correo `@example.test` y cierra sesión.

3. **Pedir el código:** Perfil → Iniciar sesión → escribe el correo → **"¿Olvidaste tu contraseña?"**. Esperado: el correo ya está escrito. Toca "Enviar código". Esperado: el texto dice que llegará un código y que revises la carpeta de spam. Captura `reportes/etapa-9b/01-codigo-enviado.png`.

4. **El correo:** en mailpit aparece "Tu código de Al Paso" con 6 dígitos, sin enlaces. Captura `02-correo.png` (solo con la cuenta `@example.test`).

5. **Código equivocado:** escribe `000000` y una contraseña nueva. Toca "Guardar contraseña". Esperado: "El código no es correcto o ya venció."

6. **Código correcto:** escribe el código del correo. Esperado: entras al perfil y aparece "Listo. Tu contraseña cambió y ya entraste a tu cuenta.". Captura `03-entro.png`.

7. **Cambiar contraseña:** en el perfil, toca "Cambiar contraseña". Con una actual equivocada, esperado: "La contraseña actual no es correcta.". Con la correcta y una nueva, esperado: "Tu contraseña cambió." y vuelve al perfil. Captura `04-cambiar.png`.

8. **Entrar con la nueva:** cierra sesión y entra con la última contraseña. Con la anterior, esperado: "El correo o la contraseña no son correctos."

9. **Letra grande:** con la letra del sistema al máximo, revisa las dos pantallas nuevas. Anota cualquier texto cortado.

## Reporte

`reportes/etapa-9b.md`, con una tabla de los pasos y las capturas en `reportes/etapa-9b/`. Súbelo como siempre.
