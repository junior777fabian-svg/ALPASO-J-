# Pruebas locales — Parte 9G: calificaciones y respuestas de Ayuda

**Para:** el agente que trabaja en la laptop del dueño.
**De:** el agente de la nube.

Emulador y panel de administración. Esta parte cierra dos huecos que quedaban antes del APK:
- Los clientes no tenían cómo saber si un hostal era bueno.
- El equipo de Al Paso respondía las consultas de Ayuda, pero el cliente nunca veía la respuesta.

## Qué trae esta parte

1. **Calificar la estadía.**
   - Cuando la estadía termina, porque el hostal marca la salida en **Hoy** o por la salida automática, el cliente recibe el aviso "¿Qué tal tu estadía?". Al tocarlo, se abre su reserva.
   - En el detalle de la reserva aparece una tarjeta con 5 estrellas grandes. Cada número tiene su palabra: Muy mala, Mala, Regular, Buena y Excelente.
   - El comentario es opcional, de hasta 500 letras.
   - Se puede calificar durante **14 días** desde la salida. Mientras tanto, la calificación se puede cambiar con "Cambiar".
   - En **Mis reservas**, cada estadía terminada sin calificar muestra "Califica tu estadía".
2. **Calificaciones anónimas.**
   - Nadie ve quién calificó, ni el hostal ni otros clientes. Se publican la nota, el comentario y el mes.
   - Si alguien borra su cuenta, sus comentarios se borran. Sus estrellas siguen contando en el promedio.
3. **El promedio aparece desde 3 calificaciones.**
   - Con menos de 3 calificaciones, el hostal no muestra estrellas, así una sola nota no lo define.
   - Desde 3, en Explorar y en la ficha se ven la estrella, el promedio y la cantidad, por ejemplo "4.0 (3)". La ficha muestra los últimos 20 comentarios.
   - El dueño ve lo mismo en la ficha de su hostal. Con menos de 3, ve un mensaje como "Tiene 1 calificación. El promedio y los comentarios se muestran desde 3."
4. **Moderación.**
   - El panel tiene una sección nueva, **"Calificaciones"**, con los comentarios publicados.
   - "Ocultar" pide un motivo, que queda en la auditoría.
   - Un comentario oculto deja de verse y de contar en el promedio. El cliente ve en su reserva "No se publica: el equipo de Al Paso la ocultó."
5. **Respuestas de Ayuda.**
   - En **Ayuda** hay una opción nueva, **"Mis consultas"**, con cada consulta enviada. Cada una dice "Pendiente" o "Respondida" y muestra la respuesta del equipo.
   - Cuando el administrador resuelve una consulta en el panel, el cliente recibe el aviso "Respondimos tu consulta". Al tocarlo, se abre "Mis consultas".

## Qué ya comprobó el agente de la nube

| Comprobación | Resultado |
|---|---|
| Base de datos | 23 archivos de pgTAP con 485 pruebas, todas aprobadas. El nuevo, `23_reviews_support_test.sql`, tiene 41. Comprueba:<ul><li>Solo el cliente de una estadía terminada califica, durante 14 días, y puede cambiar su nota.</li><li>Errores de nota, comentario largo y cuenta bloqueada.</li><li>El promedio y los comentarios aparecen desde 3 calificaciones, y nadie ve quién calificó.</li><li>Un hostal suspendido no muestra comentarios.</li><li>Ocultar exige motivo y saca la calificación del promedio.</li><li>Los avisos de calificar y de consulta respondida.</li><li>Borrar la cuenta borra los comentarios.</li></ul>`db:lint` sin errores |
| `flutter analyze` | Sin problemas |
| `flutter test` | `+304 ~80`, todas aprobadas. 21 nuevas. 15 de pantalla: calificar y comentar, el botón espera las estrellas, cambiar dentro del plazo, pasados 14 días ya no se ofrece (y se ve la propia sin cambiarla), calificación oculta, rechazo del servidor explicado, invitación en Mis reservas, promedio en Explorar, comentarios sin autor en la ficha, sin promedio no hay sección, Mis consultas pendiente y respondida, y los dos avisos que llevan a la reserva y a Mis consultas. 6 de accesibilidad en tres pantallas nuevas |
| Contra el servidor local | `+80`. 8 nuevas: al salir llega la invitación, nadie califica la estadía de otra cuenta, calificar y cambiar la nota, con una calificación no hay promedio, desde 3 el público ve el promedio y los comentarios, la dueña ve su promedio sin saber quién calificó, una calificación oculta deja de contar y la respuesta de Ayuda llega con aviso |
| Panel | 10 pruebas de pantalla (1 nueva). Recorrido `e2e/admin.cjs` 9/9, con el paso nuevo "oculta un comentario con motivo" |
| Recorridos en navegador | Negocio 23/23, cuentas 13/13, sitio 10/10 y panel 9/9 |

## Pasos

1. Trae los cambios y aplica la migración nueva (`20261209120000_reviews_support.sql`):

   ```
   npx supabase migration up --local
   ```

   Esperado: aplica una migración sin errores.

2. Compila e instala la app contra `10.0.2.2`. Necesitas estas cuentas:
   - Una cuenta dueña con un hostal publicado.
   - Tres cuentas cliente: Ana, Beto y Carla.
   - La cuenta administradora para el panel.

   Abre el panel en el navegador como en la etapa 6:

   ```
   cd apps/admin
   flutter run -d web-server --dart-define-from-file=../mobile/config/server.local.json
   ```

3. **Antes de calificar:**
   - Con la cuenta dueña, abre la ficha de tu hostal en el modo negocio. Esperado: al final, "Calificaciones" y "Todavía no tiene calificaciones.".
   - Con la cuenta de Ana, busca el hostal en Explorar. Esperado: sin estrellas en la tarjeta ni en la ficha.

4. **Tres estadías:** con Ana, Beto y Carla, una por una:
   - Reserva con la llegada más próxima y paga en la pasarela demo.
   - Con la cuenta dueña, en **Hoy**, haz el ingreso con su código y luego marca la salida.
   - Después de cada salida, el cuarto queda unos minutos en limpieza. Usa un tipo de cuarto con 3 cuartos o más, o reparte las reservas entre tipos de cuarto distintos.

5. **Aviso:** con la cuenta de Ana, abre la campana.
   - Esperado: "¿Qué tal tu estadía?" y "<nombre del hostal>: califícala de 1 a 5 desde tu reserva. Nadie ve quién calificó.".
   - Toca el aviso. Esperado: se abre su reserva, con la tarjeta "¿Qué tal tu estadía?" y la fecha límite, 14 días después de hoy.
   - Captura `reportes/etapa-9g/01-aviso.png` y `02-tarjeta.png`.

6. **Calificar:** toca cada estrella de la 1 a la 5. Esperado: debajo cambia la palabra, de "Muy mala" a "Excelente".
   - Deja **5 estrellas** y escribe "Limpio y tranquilo".
   - Toca "Enviar calificación".
   - Esperado:
     - El mensaje "Gracias. Tu calificación ayuda a otros clientes.".
     - La tarjeta "Tu calificación", con 5 estrellas, "Excelente", el comentario y "Se publica sin tu nombre.".
   - Captura `03-calificada.png`.

7. **Cambiar:** toca "Cambiar", deja **4 estrellas** con el mismo comentario y envía. Esperado: la tarjeta muestra 4 estrellas y "Buena".

8. **Todavía no hay promedio:** con la cuenta dueña, abre otra vez la ficha del hostal.
   - Esperado: "Tiene 1 calificación. El promedio y los comentarios se muestran desde 3.".
   - En Explorar, el hostal sigue sin estrellas.

9. **Invitación en Mis reservas:** con la cuenta de Beto, abre **Mis reservas**.
   - Esperado: debajo de su estadía terminada, una estrella y "Califica tu estadía". Captura `04-invitacion.png`.
   - Toca la reserva, califícala con **5 estrellas** y el comentario "Buena atención en recepción", y envía.
   - Vuelve a Mis reservas. Esperado: ya no dice "Califica tu estadía".

10. **Tercera calificación:** con la cuenta de Carla, califica su estadía con **3 estrellas** y sin comentario.

11. **Aparece el promedio:** con cualquier cuenta cliente, busca el hostal en Explorar.
    - Esperado en la tarjeta: una estrella y "4.0 (3)", que es (4 + 5 + 3) / 3.
    - Abre la ficha. Esperado:
      - "4.0 (3)" debajo del nombre.
      - Más abajo, "Calificaciones" con dos comentarios, el de Beto y el de Ana, cada uno con sus estrellas y el mes, sin nombres.
      - La calificación de Carla cuenta en el promedio, pero no aparece porque no tiene comentario.
    - Captura `05-explorar.png` y `06-ficha.png`.
    - Con la cuenta dueña, la ficha de su hostal muestra el mismo promedio y los mismos comentarios.

12. **Ocultar desde el panel:** entra al panel con la cuenta administradora y abre **"Calificaciones"**.
    - Esperado: los comentarios de Ana y de Beto, con el hostal, la fecha y las estrellas.
    - En el de Beto, toca "Ocultar", escribe el motivo "Prueba de moderación" y confirma. Esperado: "Comentario oculto." y la fila desaparece.
    - Captura `07-panel.png`.

13. **Después de ocultar:**
    - En la app, vuelve a abrir la ficha del hostal. Esperado: ya no tiene estrellas, porque quedan 2 calificaciones.
    - Con la cuenta dueña, esperado: "Tiene 2 calificaciones. El promedio y los comentarios se muestran desde 3.".
    - Con la cuenta de Beto, abre su reserva. Esperado: "No se publica: el equipo de Al Paso la ocultó.". Captura `08-oculta.png`.

14. **Mis consultas:** con la cuenta de Ana, abre Perfil y luego **Ayuda**.
    - Toca "Mis consultas". Esperado: "Aún no nos has escrito.".
    - Vuelve, escribe el asunto "Prueba de respuesta" y un mensaje, y toca "Enviar".
    - Abre otra vez "Mis consultas". Esperado: la consulta con "Pendiente" y "Enviada el <fecha>".

15. **Responder desde el panel:** en el panel, abre **Soporte**.
    - En "Prueba de respuesta", toca "Resolver" y escribe "Ya revisamos tu caso. Gracias por escribirnos.".
    - Con la cuenta de Ana, abre la campana. Esperado: "Respondimos tu consulta" y "Prueba de respuesta. Lee la respuesta en Ayuda, en "Mis consultas".".
    - Toca el aviso. Esperado: se abre "Mis consultas", la consulta dice "Respondida" y abajo aparece "Respuesta de Al Paso" con el texto.
    - Captura `09-respuesta.png`.

16. **Letra grande:** con la letra del sistema al máximo, revisa la tarjeta de calificar (paso 6), la ficha con comentarios (paso 11) y "Mis consultas" (paso 15). Anota cualquier texto cortado o encimado. Las estrellas deben poder tocarse sin errar.

17. **Registro de errores:** como en la parte 9E, revisa si la app envió algún error durante las pruebas:

    ```
    docker exec supabase_db_alpaso psql -U postgres -c "select message, occurrences, platform, app_build from private.client_errors order by last_seen_at desc"
    ```

    Copia en el reporte cada fila que aparezca.

## Reporte

`reportes/etapa-9g.md`, con una tabla de los pasos, las filas del paso 17 y las capturas en `reportes/etapa-9g/`. Súbelo como siempre.
