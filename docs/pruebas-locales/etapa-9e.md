# Pruebas locales — Parte 9E: versión mínima, sin conexión y registro de errores

**Para:** el agente que trabaja en la laptop del dueño.
**De:** el agente de la nube.

Solo emulador. Esta parte prepara la app para repartirla como APK a probadores:
- Que nadie se quede con una versión vieja que ya no funciona con el servidor.
- Que un corte de datos no deje una pantalla de error muerta.
- Que los errores que pasen en los teléfonos lleguen a alguien.

## Qué trae esta parte

1. **"Actualiza Al Paso".**
   - El servidor guarda la versión mínima que acepta (`min_app_build`) y, si se quiere, un enlace de descarga (`update_url`). Los dos se cambian con una migración.
   - Si el número de compilación de la app es menor, una pantalla tapa todo con "Actualiza Al Paso", "Tu versión: N. Mínima: M." y el botón "Descargar la versión nueva".
   - Sin enlace, dice "Pide la versión nueva a quien te invitó a probar Al Paso."
   - Se vuelve a consultar cada vez que la app vuelve al frente.
   - Si el servidor no responde, la app no se bloquea.
2. **Pantalla común "Sin conexión".** Explorar (lista y panel del mapa), la ficha del hostal, Mis reservas, el detalle de la reserva, el modo negocio, la ficha del hostal del dueño, **Hoy**, Personal, Ingresos, Avisos y Perfil usan la misma pantalla cuando algo no carga.
   - Si falta conexión, dice "Sin conexión" y "No hay conexión con el servidor. Volveremos a intentar solos."
   - La app pregunta al servidor a los 2, 4, 8 y 16 segundos, y después cada 30. Cuando responde, **la pantalla se recarga sola**. "Reintentar" lo hace al instante.
   - Los demás errores (por ejemplo, un permiso) se muestran como antes, sin "Sin conexión".
3. **Registro de errores propio.**
   - La app envía al servidor los errores inesperados, sin datos personales: borra correos, sesiones, identificadores, teléfonos y códigos de reserva.
   - Envía como mucho 20 errores distintos cada vez que se abre.
   - Los errores iguales se juntan en una fila con su cuenta.
   - El panel de administración tiene una sección nueva, **"Errores de la app"**, para verlos y marcarlos como resueltos.
   - No hace falta ninguna cuenta externa.

## Qué ya comprobó el agente de la nube

| Comprobación | Resultado |
|---|---|
| Base de datos | 22 archivos de pgTAP con 444 pruebas, todas aprobadas. El nuevo, `22_app_health_test.sql`, tiene 17: versión mínima legible sin cuenta, informar un error con y sin cuenta, mensajes vacíos y largos, errores repetidos, nadie lee la tabla salvo el servidor, el panel lista y resuelve, y un error resuelto que reaparece en una compilación más nueva se reabre. `db:lint` sin errores |
| `flutter analyze` | Sin problemas |
| `flutter test` | `+283 ~72`, todas aprobadas. 21 nuevas: qué cuenta como falta de conexión, pantalla común, recarga sola, esperas que crecen, "Reintentar", otro error sin "Sin conexión", "Actualiza Al Paso" con y sin enlace, versión al día, servidor que no responde, nueva consulta al volver al frente, limpieza de datos personales, envío de errores y la conexión con los errores que nadie atrapó. La accesibilidad revisa las dos pantallas nuevas |
| Contra el servidor local | `+72`. 3 nuevas: versión mínima, un error llega al panel ya limpio y una cuenta cliente no ve los errores |
| Panel | 9 pruebas de pantalla (1 nueva) y recorrido `e2e/admin.cjs` 8/8, con el paso nuevo de "Errores de la app" |
| Recorridos en navegador | Negocio 23/23, cuentas 13/13, sitio 10/10 y panel 8/8. Durante los recorridos la app web no envió ningún error |

## Pasos

1. Trae los cambios y aplica la migración nueva (`20261209110000_app_health.sql`):

   ```
   npx supabase migration up --local
   ```

   Esperado: aplica una migración sin errores.

2. Compila e instala la app contra `10.0.2.2`, como siempre. Su versión es `0.1.0+1`, o sea, compilación 1.

3. **Sin conexión:** abre Explorar con resultados. Pon el emulador en modo avión desde los ajustes rápidos, o con:

   ```
   adb shell cmd connectivity airplane-mode enable
   ```

   - Cambia la duración de la búsqueda (por ejemplo, de 4 a 6 horas) para que la app vuelva a preguntar.
   - Esperado: "Sin conexión" y "No hay conexión con el servidor. Volveremos a intentar solos.", con "Reintentar".
   - Captura `reportes/etapa-9e/01-sin-conexion.png`.

4. **Vuelve sola:** quita el modo avión (`adb shell cmd connectivity airplane-mode disable`). No toques nada.
   - Esperado: en menos de 30 segundos los hostales vuelven a aparecer solos.
   - Anota cuánto tardó.

5. **Otras pantallas:** repite el modo avión con **Mis reservas** y con **Hoy** en el modo negocio. Esperado: la misma pantalla "Sin conexión", y al volver la conexión se recargan solas.
   - En el detalle de una reserva pagada, sin conexión se sigue viendo la copia guardada con el código, como desde la etapa 4.

6. **Actualiza Al Paso:** sube la versión mínima a 2 en el servidor local:

   ```
   docker exec supabase_db_alpaso psql -U postgres -c "update private.app_settings set value = '2' where key = 'min_app_build'"
   ```

   - Manda la app al fondo con el botón de inicio y vuelve a abrirla.
   - Esperado: "Actualiza Al Paso", "Tu versión: 1. Mínima: 2." y "Pide la versión nueva a quien te invitó a probar Al Paso.". No se puede usar la app.
   - Captura `02-actualiza.png`.

7. **Con enlace:** agrega un enlace de descarga:

   ```
   docker exec supabase_db_alpaso psql -U postgres -c "update private.app_settings set value = '\"https://example.com/\"' where key = 'update_url'"
   ```

   Manda la app al fondo y vuelve. Esperado: el botón "Descargar la versión nueva". Tócalo. Esperado: abre el navegador en example.com.

8. **Deja todo como estaba** y comprueba que la app vuelve a abrir normal:

   ```
   docker exec supabase_db_alpaso psql -U postgres -c "update private.app_settings set value = '1' where key = 'min_app_build'; update private.app_settings set value = '\"\"' where key = 'update_url'"
   ```

9. **Registro de errores:** después de todos los pasos, mira si la app del emulador envió algún error:

   ```
   docker exec supabase_db_alpaso psql -U postgres -c "select message, occurrences, platform, app_build from private.client_errors order by last_seen_at desc"
   ```

   Esperado: ninguna fila, o solo errores sin correos, teléfonos ni códigos de reserva. **Copia en el reporte cada fila que aparezca**: son errores reales de la app que la nube tiene que corregir.

10. **Letra grande:** con la letra del sistema al máximo, repite los pasos 3 y 6. Anota cualquier texto cortado.

## Reporte

`reportes/etapa-9e.md`, con una tabla de los pasos, el tiempo del paso 4, las filas del paso 9 y las capturas en `reportes/etapa-9e/`. Súbelo como siempre.
