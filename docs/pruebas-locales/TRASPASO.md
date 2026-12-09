# Al Paso — Traspaso para el agente local

**Para:** la IA que trabaja en la laptop del dueño del proyecto.
**De:** el agente de la nube, que escribe el código y lo sube a GitHub.
**Actualizado:** 9 de diciembre de 2026.
**Estado del repositorio:** rama `main`, con la etapa 2 o posterior (el commit dice "Preparar el APK (parte 9H)").

Este archivo te dice qué se hizo, cómo traerlo a la laptop y qué tienes que hacer tú. Léelo completo antes de ejecutar nada.

Tus instrucciones permanentes están en `AGENTE_LOCAL.md`, en la raíz. Ahí se explica cómo nos comunicamos: tus preguntas van en `reportes/MENSAJES-LOCAL.md` y mis respuestas en `docs/pruebas-locales/MENSAJES-NUBE.md`.

---

## 1. Tu papel

En este proyecto trabajan dos agentes:

| Agente | Qué hace | Qué no hace |
|---|---|---|
| **Nube** | Escribe el código y las pruebas, las ejecuta y sube los cambios a `main` | No tiene acceso a la laptop ni a un teléfono real |
| **Local (tú)** | Trae los cambios, ejecuta las pruebas en la laptop y en el teléfono Android o el emulador, y reporta el resultado | No cambia código ni documentación |

Lo único que subes al repositorio son tus reportes, dentro de la carpeta `reportes/`. Si encuentras un error en el código, no lo arregles: descríbelo en el reporte con el mensaje exacto y los pasos para reproducirlo. El agente de la nube lee tus reportes antes de seguir y corrige lo que haya fallado.

## 2. Qué es el proyecto

Al Paso es una app móvil para Android y iPhone, hecha en Flutter, con servidor en Supabase. Sirve para encontrar y reservar cuartos por horas en hostales y hospedajes de Lima. El plano completo está en `docs/ESTRUCTURA.md` y las reglas de trabajo en `AGENTS.md`.

## 3. Qué hizo el agente de la nube hasta ahora

| Parte | Qué trae | Qué ya se comprobó en la nube | Tu reporte |
|---|---|---|---|
| Etapa 0 | Estructura del proyecto y reglas de trabajo | No aplica; son documentos | `reportes/etapa-0.md` ✔ |
| Parte 1A | Esqueleto de la app en `apps/mobile` | Análisis, pruebas, recorrido en navegador y APK en GitHub | `reportes/etapa-1a.md` ✔ |
| Parte 1B | Base del servidor en `supabase/` | 41 pruebas de reglas y recorrido por la API | `reportes/etapa-1b.md` ✔ (Docker apagado) |
| **Parte 1C** | **Cuentas en la app: registro, inicio de sesión, mayoría de edad y perfil** | 54 pruebas de pantalla, 10 de la app contra el servidor local, recorrido de cuentas en navegador 9 de 9 | `reportes/etapa-1c.md` ✔ |
| **Etapa 2** | **Modo negocio: registrar el hostal con mapa, fotos, tipos de cuarto, precios, cuartos y extras; enviarlo a revisión; aprobarlo y publicarlo** | 121 pruebas del servidor, 78 de pantalla, 28 contra el servidor local, recorrido completo en navegador 11 de 11 | `reportes/etapa-2.md` ✔ |
| **Etapa 3** | **Explorar: buscar sin cuenta hostales con cuarto libre, en lista o mapa, por duración, llegada, cercanía, distrito y filtros; ficha del hostal y del cuarto** | 149 pruebas del servidor, 90 de pantalla, 33 contra el servidor local, recorrido en navegador 14 de 14 | `reportes/etapa-3.md` ✔ |
| **Etapa 4** | **Reservar con extras, pagar en la pasarela demo, ver el código y el QR, cancelar con reembolso; mis reservas, también sin conexión** | 201 pruebas del servidor, 103 de pantalla, 39 contra el servidor local, recorrido en navegador 18 de 18 | `reportes/etapa-4.md` ✔ |
| **Etapa 5** | **Recepción: tablero Hoy, ingreso con código una sola vez, salida, limpieza, cliente directo, extras listos o reembolsados; reservas del hostal con cancelación; personal con invitaciones** | 249 pruebas del servidor, 111 de pantalla, 48 contra el servidor local, recorrido en navegador 22 de 22 | `reportes/etapa-5.md` ✔ |
| **Etapa 6** | **Ayuda, eliminar la cuenta, ingresos del hostal; páginas legales y Libro de Reclamaciones (`apps/site`); panel de administración web (`apps/admin`)** | 301 pruebas del servidor, 115 de pantalla de la app, 7 del panel, 50 contra el servidor local; recorridos del sitio (10 de 10) y del panel (7 de 7) | `reportes/etapa-6.md` ✔ |
| **Parte R1** | **Correcciones de tus reportes 2 a 6: QR sin conexión, Explorar se actualiza, horas de Lima, "Cerca de mí", etiqueta "Eliminar", ícono de Wifi; sin franja DEMO (pedido del dueño); panel en español** | 122 de pantalla, 7 del panel, 51 contra el servidor local, 314 de la base; recorridos 9/9, 23/23, 10/10 y 7/7 | `reportes/parte-r1.md` ✔ |
| **Etapa 7: 7A y 7B** | **Leer el QR con la cámara en Recepción; Explorar se actualiza al volver del modo negocio; accesibilidad: 16 pantallas con las pautas de Android e iOS y con letra al 200 %** | 160 de pantalla (32 de accesibilidad), 51 contra el servidor local; recorridos 9/9 y 23/23 | `reportes/etapa-7a-7b.md` ✔ |
| **Parte 7A2** | **Mapa del dueño con "Mi ubicación", que va al distrito elegido y avisa si el pin queda lejos; correcciones de letra grande de tu reporte (Mis reservas, Explorar, Reservar, lista del modo negocio)** | 165 de pantalla, 51 contra el servidor local, 319 de la base; recorrido de negocio 23/23 | `reportes/etapa-7a2.md` ✔ |
| **Parte 7C** | **Revisión de seguridad: límite real de 5 intentos del código del celular, Android sin respaldo automático, cerrar sesión borra la copia de las reservas, la app de tiendas no muestra pasarela ni código demo** | 167 de pantalla, 52 contra el servidor local, 327 de la base, `db:lint` sin errores | `reportes/etapa-7c.md` ✔ |
| **Parte 7D** | **Ícono nuevo (una cama de líneas doradas, elegido por el dueño) y pantalla de arranque en carbón; correcciones de 7A2 y 7C (cerrar sesión borra la copia, el aviso se va solo, "Mi ubicación" más rápido)** | 171 de pantalla (3 revisan los archivos del ícono) | `reportes/etapa-7d.md` ✔ |
| **Parte 7E** | **Rendimiento: `npm run db:perf` mide con una ciudad grande y lo deshace; índice nuevo y liquidaciones del panel 6 veces más rápidas; fotos más livianas en memoria** | 172 de pantalla; 10 consultas medidas, todas dentro del límite | **Pendiente: tarea 1** |
| **Parte 7F** | **Textos y capturas para las tiendas: ficha de Google Play y App Store, herramienta de capturas con título, revisión de textos de la app** | 175 de pantalla; textos dentro de los límites | **Pendiente: tarea 2** |
| **Parte 8A** | **Avisos dentro de la app: campana con avisos sin leer; avisos de reserva confirmada, cancelada, vencida, reembolso y recordatorio; avisos al hostal de reservas nuevas y canceladas** | 182 de pantalla, 53 contra el servidor, base completa; recorridos 9/9 y 23/23 | **Pendiente: tarea 3** |
| **Parte 8B** | **El servidor de producción no acepta conectores demo; el panel dice si el servidor mueve dinero real; guía del servidor de producción** | 10 pruebas nuevas de la base, 8 del panel | **Pendiente: tarea 4** |
| **Parte 8C** | **Documentos legales en la app: Términos, Privacidad y Libro de Reclamaciones en Perfil y en Ayuda** | 189 de pantalla; recorridos 9/9 y 23/23 | **Pendiente: tarea 5** |
| **Parte 8D** | **Foto de cada extra: el dueño la pone, cambia o quita; el cliente la ve al reservar** | 195 de pantalla, 54 contra el servidor, base completa | **Pendiente: tarea 6** |
| **Parte 8E** | **Reglas del hostal en la ficha y filtro de Wifi en Explorar** | 198 de pantalla, 55 contra el servidor, base completa; recorrido 23/23 | **Pendiente: tarea 7** |
| **Parte 8F** | **Bienvenida la primera vez, con la confirmación de tener 18 años o más** | 205 de pantalla; recorridos 10/10 y 23/23 | **Pendiente: tarea 8** |
| **Parte 8G** | **Explorar con el mapa primero: tu zona, punto azul, mapa oscuro, hostales cercanos con ícono de cama y precio, panel deslizable con la lista y "Buscar en esta zona"** | 212 de pantalla, 55 contra el servidor; recorridos 10/10 y 23/23 | **Pendiente: tarea 9** |
| **Parte 8H** | **Correcciones de la revisión completa de la app: la campana se actualiza al pagar o cancelar, el mapa encuadra tu ubicación y los hostales cercanos, sin ubicación no se muestra una distancia inventada, Wifi en la tarjeta** | 214 de pantalla, 55 contra el servidor, 366 de la base; recorridos 10/10, 23/23, 10/10, 7/7 y recorrido completo 26/26 | **Pendiente: tarea 10** |
| **Parte 9A** | **Diseño visual nuevo: letras Bricolage Grotesque y Plus Jakarta Sans, botones dorados con degradado, movimientos (páginas, listas, pines, punto azul), cargas con brillo, cama que se dibuja sola en la bienvenida, la reserva como pase con QR y código animados** | 223 de pantalla (9 nuevas del diseño), 55 contra el servidor, accesibilidad; recorridos 10/10, 23/23, 10/10, 7/7 y recorrido completo 26/26 | **Pendiente: tarea 11** |
| **Parte 9B** | **¿Olvidaste tu contraseña? con un código de 6 dígitos por correo; Cambiar contraseña en el perfil, que exige la actual; el servidor local incluye el buzón de prueba (mailpit)** | 234 de pantalla (11 nuevas), 59 contra el servidor (4 nuevas, con el correo real del buzón); recorrido de cuentas 13/13 | **Pendiente: tarea 12** |
| **Parte 9C** | **Pausar reservas y teléfono de recepción: el hostal deja de recibir reservas por 1 h, 3 h o hasta volver a abrir; el cliente con reserva pagada ve "Llamar a recepción" y WhatsApp** | En la nube: 23 de base de datos, 18 de pantalla, 4 contra el servidor; recorridos 23/23, 13/13, 10/10 y 7/7 | **Pendiente: tarea 13** |
| **Parte 9D** | **Agregar horas a la estadía: durante la estadía el cliente pasa a un bloque más largo y paga solo la diferencia; la salida, el total, los avisos y los ingresos del hostal se actualizan** | En la nube: 38 de base de datos, 8 de pantalla, 6 contra el servidor; recorridos 23/23, 13/13, 10/10 y 7/7 | **Pendiente: tarea 14** |
| **Parte 9E** | **Actualiza Al Paso cuando el servidor ya no acepta la versión; pantalla común Sin conexión que se recarga sola; registro de errores propio, sin datos personales, con la sección Errores de la app en el panel** | En la nube: 17 de base de datos, 21 de pantalla, 3 contra el servidor, 1 del panel; recorridos 23/23, 13/13, 10/10 y 8/8 | **Pendiente: tarea 15** |
| **Parte 9G** | **Calificaciones de 1 a 5 después de la estadía, anónimas, con promedio visible desde 3; el panel oculta comentarios con motivo; Mis consultas en Ayuda muestra la respuesta del equipo, con aviso** | En la nube: 41 de base de datos, 21 de pantalla, 8 contra el servidor, 1 del panel; recorridos 23/23, 13/13, 10/10 y 9/9 | **Pendiente: tarea 16** |
| **Parte 9H** | **Preparar el APK: la app de prueba se instala como Al Paso DEMO (pe.alpaso.app.demo) con ícono propio; firma propia con la llave del dueño; número de compilación automático y versión en Perfil; un solo APK liviano y ofuscado; revisión automática de firma y permisos** | En la nube: 5 de pantalla, APK firmado de verdad y revisado en la automatización, la versión de tiendas no compila sin firma; recorridos 23/23, 13/13, 10/10 y 9/9 | **Pendiente: tarea 17** |
| **Parte 1D** | **Entorno demo en la nube: automatización que publica el APK "Al Paso DEMO" conectado al servidor demo, y compilación de iPhone** | Revisión de las automatizaciones; comprobación del servidor contra el local | `reportes/etapa-1d.md`: esperando al dueño. **Rehacer cuando exista "Al Paso DEMO" en Releases** |

Tus reportes de 7A2 y 7C: corregí los dos fallos (la copia de reservas al cerrar sesión y el aviso que no se iba) en la parte 7D. Ver N-016.

Lo que **todavía no existe**, para que no lo reportes como falla:

- El APK compilado con `config/demo.json` no tiene servidor. El servidor demo en la nube llega con la parte 1D, cuando el dueño lo configure.
- Avisos push y acceso con Google: necesitan el proyecto de Firebase del dueño.

## 4. Cómo traer el trabajo a la laptop

Si el repositorio aún no está clonado:

```
git clone https://github.com/junior777fabian-svg/ALPASO-J-.git
cd ALPASO-J-
```

Si ya está clonado, dentro de su carpeta:

```
git switch main
git pull origin main
git log --oneline -3
```

Entre los últimos commits debe estar "Preparar el APK (parte 9H)". Después lee `AGENTS.md` completo.

En Windows, la ruta de la carpeta del repositorio no debe tener paréntesis ni espacios: la compilación de Android falla con un error de `gradlew.bat`. Si la carpeta actual los tiene y el dueño aún no la renombró, móntala como unidad temporal con `subst P: "<ruta de la carpeta>"` y trabaja desde `P:`. Desde `P:` hacen falta las opciones de Kotlin de `AGENTE_LOCAL.md`, sección 1.

## 5. Qué tienes que hacer

Lee primero N-023, N-022, N-021, N-020, N-019 y N-018 en `MENSAJES-NUBE.md`. **N-023 es importante:** desde la parte 9H la app del emulador se llama "Al Paso DEMO" y su paquete es `pe.alpaso.app.demo`. Antes de la tarea 1, desinstala la anterior con `adb uninstall pe.alpaso.app`. **Hay varias partes pendientes: hazlas en orden (tarea 1, 2, 3…) y sube un reporte por parte apenas termines cada una**, así la nube puede ir corrigiendo.

### Tarea 1: probar la parte 7E

Detalle: `docs/pruebas-locales/etapa-7e.md`. Reporte: `reportes/etapa-7e.md`.

```
cd apps/mobile
flutter pub get
flutter analyze
flutter test
```

| Comando | Resultado esperado |
|---|---|
| `flutter analyze` | `No issues found!` |
| `flutter test` | `All tests passed!`, con `+309 ~80` (incluye las partes siguientes). Contra el servidor: `+80` |

### Tarea 2: parte 7F, capturas para las tiendas

Detalle: `docs/pruebas-locales/etapa-7f.md`. Reporte: `reportes/etapa-7f.md` y las capturas en `reportes/etapa-7f/origen/`. Puede ir en la misma sesión que 7E.

### Tarea 3: probar la parte 8A

Detalle: `docs/pruebas-locales/etapa-8a.md`. Reporte: `reportes/etapa-8a.md`, capturas en `reportes/etapa-8a/`.

### Tarea 4: probar la parte 8B

Detalle: `docs/pruebas-locales/etapa-8b.md`. Reporte: `reportes/etapa-8b.md`, captura en `reportes/etapa-8b/`. Es corta: base de datos y panel.

### Tarea 5: probar la parte 8C

Detalle: `docs/pruebas-locales/etapa-8c.md`. Reporte: `reportes/etapa-8c.md`, captura en `reportes/etapa-8c/`.

### Tarea 6: probar la parte 8D

Detalle: `docs/pruebas-locales/etapa-8d.md`. Reporte: `reportes/etapa-8d.md`, capturas en `reportes/etapa-8d/`.

### Tarea 7: probar la parte 8E

Detalle: `docs/pruebas-locales/etapa-8e.md`. Reporte: `reportes/etapa-8e.md`, capturas en `reportes/etapa-8e/`.

### Tarea 8: probar la parte 8F

Detalle: `docs/pruebas-locales/etapa-8f.md`. Reporte: `reportes/etapa-8f.md`, capturas en `reportes/etapa-8f/`. **Ojo desde esta parte:** al abrir la app por primera vez aparece la bienvenida; acéptala con "Tengo 18 años o más" antes de las pruebas a mano de las otras partes.

### Tarea 9: probar la parte 8G (pedido del dueño)

Detalle: `docs/pruebas-locales/etapa-8g.md`. Reporte: `reportes/etapa-8g.md`, capturas en `reportes/etapa-8g/`. **Desde esta parte, Explorar abre en el mapa**: en las pruebas de otras partes, la lista está en el panel de abajo o con el ícono de lista.

### Tarea 10: probar la parte 8H

Detalle: `docs/pruebas-locales/etapa-8h.md`. Reporte: `reportes/etapa-8h.md`, capturas en `reportes/etapa-8h/`. Puede ir en la misma sesión que la 8G: usa los mismos hostales.

### Tarea 11: probar la parte 9A (pedido del dueño)

Detalle: `docs/pruebas-locales/etapa-9a.md`. Reporte: `reportes/etapa-9a.md`, capturas en `reportes/etapa-9a/`. **Desde esta parte la app se ve distinta** (letras, colores de los botones, reservas como pases): en las capturas de las tareas anteriores es normal que ya se vea el diseño nuevo.

### Tarea 12: probar la parte 9B

Detalle: `docs/pruebas-locales/etapa-9b.md`. Reporte: `reportes/etapa-9b.md`, capturas en `reportes/etapa-9b/`. **Desde esta parte `npm run server:start` también arranca el buzón de prueba (mailpit)**: la primera vez descarga su imagen. Los correos se ven en `http://127.0.0.1:54324`.

### Tarea 13: probar la parte 9C

Detalle: `docs/pruebas-locales/etapa-9c.md`. Reporte: `reportes/etapa-9c.md`, capturas en `reportes/etapa-9c/`. Trae una migración nueva: aplícala con `npx supabase migration up --local` antes de probar.

### Tarea 14: probar la parte 9D

Detalle: `docs/pruebas-locales/etapa-9d.md`. Reporte: `reportes/etapa-9d.md`, capturas en `reportes/etapa-9d/`. Trae una migración nueva: aplícala con `npx supabase migration up --local` antes de probar. Necesitas dos cuentas cliente y hacer un ingreso en **Hoy**, como en la etapa 5.

### Tarea 15: probar la parte 9E

Detalle: `docs/pruebas-locales/etapa-9e.md`. Reporte: `reportes/etapa-9e.md`, capturas en `reportes/etapa-9e/`. Trae una migración nueva: aplícala con `npx supabase migration up --local` antes de probar. Usa el modo avión del emulador y cambia dos ajustes del servidor local con `docker exec`; el detalle dice cómo dejarlos como estaban.

### Tarea 16: probar la parte 9G

Detalle: `docs/pruebas-locales/etapa-9g.md`. Reporte: `reportes/etapa-9g.md`, capturas en `reportes/etapa-9g/`. Trae una migración nueva: aplícala con `npx supabase migration up --local` antes de probar. Necesitas tres cuentas cliente (Ana, Beto y Carla), la cuenta dueña y el panel de administración abierto en el navegador. Cada cliente termina una estadía (ingreso y salida en **Hoy**) antes de calificar.

### Tarea 17: probar la parte 9H

Detalle: `docs/pruebas-locales/etapa-9h.md`. Reporte: `reportes/etapa-9h.md`, capturas en `reportes/etapa-9h/`. No trae migración. Lee antes N-023: desde esta parte, el paquete del emulador es `pe.alpaso.app.demo`. Crearás una llave de prueba, compilarás un APK firmado, lo instalarás encima de sí mismo y al final borrarás la llave.

### Parte 1D: en pausa

El dueño decidió no publicar el APK por ahora y probar solo en el emulador. No hagas la 1D ni se la recuerdes al dueño hasta que la nube te avise.

## 6. Cómo reportar

Escribe un reporte por tarea, con el formato que trae cada archivo de detalle. En cada uno anota qué pasó, cuánto tardó y, si algo falló, el mensaje exacto y el comando que lo produjo.

Sube cada reporte desde la raíz del repositorio, uno por parte. Ejemplo:

```
git add reportes/etapa-7e.md reportes/etapa-7e
git commit -m "Reporte local: parte 7E"
git pull --rebase origin main
git push origin main
```

## 7. Límites

- No cambies ningún archivo fuera de `reportes/`. Si un comando modifica archivos del proyecto, descarta el cambio con `git restore` y anótalo en el reporte.
- No uses `--force` ni reescribas el historial.
- El repositorio es público. No escribas en los reportes correos, nombres, contraseñas, llaves, números de serie ni direcciones IP, y revisa que las capturas no muestren notificaciones personales.
- No toques otras carpetas de la laptop, incluida la del proyecto anterior.
- Instala o actualiza solo Flutter y los componentes de Android que pida `flutter doctor`. Para cualquier otra instalación, pregunta primero al dueño.
- Si un paso falla y no puedes resolverlo, no lo fuerces. Anota el mensaje exacto y continúa con el siguiente.

## 8. Qué decirle al dueño al terminar

Un resumen de cinco líneas o menos:

1. Si la laptop quedó lista y con qué versión de Flutter.
2. Si el teléfono fue detectado.
3. Qué pruebas pasaron y cuáles fallaron.
4. Que ya puede abrir "Al Paso" en su teléfono.
5. Qué quedó pendiente de su parte, si hay algo.
