# Al Paso — Estructura del proyecto

**Estado:** Etapa 1: partes 1A, 1B y 1C verificadas; 1D preparada, a la espera del proyecto demo. Etapas 2 a 6 implementadas y verificadas en la nube y en el emulador del agente local (parte R1 comprobada). Etapa 7: 7A a 7F implementadas y verificadas en la nube; 7A a 7D comprobadas en el emulador. Etapa 8: se avanza lo que no depende de cuentas del dueño (8A en adelante). Etapa 9: 9A (diseño visual nuevo), 9B (recuperar y cambiar la contraseña), 9C (pausar reservas y teléfono de recepción), 9D (agregar horas a la estadía) 9E (versión mínima, pantalla sin conexión y registro de errores) 9G (calificaciones y respuestas de Ayuda) y 9H (preparación del APK: firma propia, número de compilación, variante "Al Paso DEMO", APK más liviano y ofuscado, permisos) implementadas en la nube. El dueño indicó avanzar por partes; las propuestas de este documento siguen abiertas a cambios. Lo implementado se marca en cada sección.
**Última actualización:** 9 de diciembre de 2026.

Este documento es el plano del proyecto: qué se construye, con qué, en qué orden y cómo se comprueba. Se escribe antes del código y se actualiza cada vez que cambia una decisión.

Cada punto lleva uno de tres estados: **propuesto**, **implementado** o **verificado**. Hoy todo es propuesto. Una función solo pasa a "verificada" cuando tiene pruebas que la respaldan.

La versión anterior (repositorio `al-paso-principal`) queda como referencia de diseño. Su código no se copia.

---

## 1. El producto

Al Paso es una app móvil para Android y iPhone, pensada para Lima Metropolitana y Callao. Resuelve dos problemas: ir de hostal en hostal preguntando si hay cuarto, y pagar un cuarto sin saber cómo es por dentro.

Con la app una persona:

1. Ve en un mapa los hostales y hospedajes cercanos que tienen cuarto disponible, con su precio.
2. Mira el cuarto antes de reservar: fotos de la habitación, del baño y del jacuzzi si tiene.
3. Reserva por horas (4, 6 u 8), por 12 horas o por 24 horas.
4. Agrega extras (gaseosa, agua, preservativos, papel, vino, cerveza y otros) para encontrarlos en el cuarto al llegar.
5. Paga en la app y entra mostrando un código.

No compite con Booking ni Airbnb. Apunta a hospedajes de precio accesible, por horas, para ahora o para hoy.

### Principios

1. **Disponibilidad verdadera.** Lo que la app muestra como libre se puede reservar. Si el hostal alquila un cuarto a alguien que llegó caminando, la app se entera.
2. **El servidor decide.** Precio, disponibilidad, estados de la reserva, pagos y permisos se calculan y validan en el servidor. La app solo muestra y solicita.
3. **Nada simulado se presenta como real.** Lo simulado se aclara donde ocurre ("No se cobra dinero real"), sin la palabra "demo" (pedido del dueño), y no puede activarse en la versión de tiendas.
4. **Discreción.** Avisos con texto neutro, datos personales mínimos, y el hostal solo ve del cliente lo necesario para atenderlo.
5. **Solo mayores de 18 años.**
6. **Gratis primero.** Se construye con herramientas sin costo. Cada servicio de pago queda detrás de un conector que se activa cuando se adquiera.

---

## 2. Decisiones

### Tomadas por el dueño del proyecto (14/11/2026)

| Tema | Decisión |
|---|---|
| Plataformas | Android y iPhone con un solo código, en Flutter |
| Pago | Total en la app al reservar |
| Costos | Solo herramientas gratuitas por ahora; lo que exige pago queda en demo, listo para conectar |
| Pruebas | Automáticas y a cargo del agente de la nube |
| Forma de trabajo | Dos agentes autónomos; el trabajo se divide en partes y cada parte termina con un prompt para el agente local |
| Repositorio | `ALPASO-J-`; el agente de la nube escribe y el PC del dueño descarga |
| Equipos disponibles | PC con Windows, celular Android, iPhone, y una Mac en el instituto |

### Propuestas por el agente, pendientes de confirmación

| Tema | Propuesta | Motivo |
|---|---|---|
| Servidor | Supabase: Postgres con PostGIS, Auth, Storage, Edge Functions y Realtime | Postgres garantiza que no haya doble reserva; PostGIS resuelve "cerca de mí"; tiene plan gratuito |
| Mapa | OpenStreetMap con `flutter_map` | No pide tarjeta ni llave y se puede probar de forma automática |
| Interruptor "pago en el hostal" | Existe como configuración, apagado por defecto | Permite un piloto real antes de tener pasarela |
| Panel de administrador | Web aparte, fuera de la app de tiendas | Menos riesgo y revisión de tiendas más simple |
| Zona inicial | Lima Metropolitana y Callao | Foco del lanzamiento |

---

## 3. Piezas del sistema

```
  App móvil Al Paso (Flutter)          Panel admin (web)      Web pública
  modo Cliente · modo Negocio                 │              (páginas legales)
              │                               │
              └───────────────┬───────────────┘
                              ▼
                     Supabase (servidor)
     Auth · Postgres + PostGIS · Funciones · Fotos · Tiempo real
                              │
                              ▼
                         Conectores
        Pagos · SMS · Push · Correo     (demo ahora, real después)
```

| Pieza | Qué es | Etapa |
|---|---|---|
| App móvil | Una sola app con dos modos: Cliente y Negocio. Quien tiene un hostal o trabaja en uno cambia de modo desde su perfil | 1 a 5 |
| Servidor | Base de datos, cuentas, fotos y las reglas del negocio | 1 a 5 |
| Panel admin | Aprobar hostales, cuentas, reservas, liquidaciones e incidencias. Implementado en `apps/admin` (Flutter web) | 6 |
| Web pública | Términos, privacidad, eliminación de cuenta y libro de reclamaciones. Implementada en `apps/site` (borradores legales) | 6 |

---

## 4. Roles

| Rol | Puede | No puede |
|---|---|---|
| **Cliente** | Buscar, reservar, pagar, pedir extras, ver su código, cancelar según las reglas | Ver reservas ajenas ni alterar precios o estados |
| **Dueño** | Gestionar su hostal: cuartos, tarifas, fotos, carta de extras, personal, reservas e ingresos | Tocar hostales ajenos ni modificar pagos |
| **Recepcionista** | Atender el día en los hostales que le asignaron: ingresos, salidas, limpieza, clientes directos y extras | Cambiar precios, ver ingresos, invitar personal |
| **Administrador** | Aprobar hostales, gestionar cuentas, resolver incidencias, registrar liquidaciones | Actuar sin dejar registro |

Una cuenta puede ser cliente y además dueño o recepcionista. El modo Negocio aparece solo si la cuenta pertenece a algún hostal. El rol de administrador no se puede obtener desde la app.

---

## 5. Módulos y pantallas

### Modo Cliente

| Código | Módulo | Pantallas y funciones |
|---|---|---|
| C1 | Acceso | Bienvenida, confirmación de mayoría de edad, registro e inicio de sesión (correo y Google; Apple cuando se conecte), verificación de celular antes de la primera reserva. "¿Olvidaste tu contraseña?" con un código por correo (parte 9B) |
| C2 | Explorar | Abre en el mapa de la zona donde está el cliente, con pines de precio y la lista en un panel deslizable (parte 8G). Selector de duración (4, 6, 8, 12, 24 h) y de llegada (ahora, más tarde, otra fecha). Filtros: precio, jacuzzi, cochera y otros servicios. Búsqueda por distrito. Se puede explorar sin cuenta. Cada hostal muestra su promedio de calificaciones desde 3 (parte 9G) |
| C3 | Hostal | Fotos, servicios, dirección y referencia, reglas, y los tipos de cuarto disponibles con su precio para la duración elegida. Si el hostal pausó sus reservas, un aviso (parte 9C). Promedio y comentarios de quienes se quedaron, sin autor y con el mes, desde 3 calificaciones (parte 9G) |
| C4 | Cuarto | Galería etiquetada (habitación, baño, jacuzzi), características y tarifas por bloque |
| C5 | Reservar | Duración y hora de llegada, extras, resumen con el total, pago y confirmación con código |
| C6 | Mis reservas | Reserva activa con código y QR, cómo llegar, tiempo restante y cancelación. "Llamar a recepción" y WhatsApp mientras la reserva está pagada o en curso (parte 9C). "Agregar horas" durante la estadía, pagando solo la diferencia (parte 9D). Al terminar, calificar de 1 a 5 con un comentario opcional, hasta 14 días después de la salida; se puede cambiar en ese plazo (parte 9G). Historial |
| C7 | Perfil | Datos personales, cambiar la contraseña (pide la actual; parte 9B), ayuda con "Mis consultas" y sus respuestas (parte 9G), documentos legales, eliminar cuenta, cambio a modo Negocio |

### Modo Negocio

| Código | Módulo | Pantallas y funciones |
|---|---|---|
| N1 | Registro del hostal | Datos, ubicación marcada en el mapa, fotos y envío a revisión. Teléfono de recepción opcional, que solo ve quien pagó una reserva (parte 9C). La ficha muestra el promedio y los comentarios de los clientes, sin saber quién escribió (parte 9G) |
| N2 | Cuartos | Tipos de cuarto con fotos y características, unidades (201, 202…), tarifas por bloque y tiempo de limpieza |
| N3 | Extras | Carta propia: producto, foto, precio, categoría, disponible o agotado |
| N4 | Hoy | Tablero de recepción: llegadas próximas, cuartos ocupados y por limpiar. Ingreso con código o QR, salida, marcar limpio, ocupar un cuarto para un cliente directo, extras por preparar. Pausar las reservas por 1 h, 3 h o hasta volver a abrir, también desde la ficha del hostal (parte 9C) |
| N5 | Reservas | Lista y detalle, cancelar con motivo |
| N6 | Personal | Invitar y retirar recepcionistas |
| N7 | Ingresos | Ventas, comisión y liquidaciones recibidas |

### Panel admin (web)

| Código | Módulo |
|---|---|
| A1 | Hostales por aprobar y publicados |
| A2 | Cuentas: buscar, bloquear |
| A3 | Reservas y pagos, reembolsos |
| A4 | Liquidaciones a hostales |
| A5 | Incidencias de soporte. La respuesta la lee el cliente en "Mis consultas", con un aviso (parte 9G) |
| A6 | Configuración: comisión, tiempos, duraciones permitidas, conectores activos, versión mínima de la app |
| A7 | Errores de la app: los que llegaron de los teléfonos, sin datos personales, para marcarlos como resueltos (parte 9E) |
| A8 | Calificaciones: los comentarios publicados, para ocultar los que insultan o traen datos personales; los ocultos dejan de contar en el promedio (parte 9G) |

---

## 6. Reglas de negocio

Los números de esta sección son propuestas de partida. Las que requieren decisión del dueño están en la sección 17.

### 6.1 Duraciones

- Bloques permitidos: 4, 6, 8, 12 y 24 horas. La lista es configuración de la plataforma, no código.
- Cada hostal activa los bloques que vende y les pone precio por tipo de cuarto.
- El cliente elige la hora de llegada: desde "en 15 minutos" hasta 7 días adelante.
- Todas las horas se manejan en horario de Lima.

### 6.2 Disponibilidad

- Un hostal tiene **tipos de cuarto**, que es lo que el cliente ve y elige, y **cuartos**, que son las unidades físicas (201, 202…).
- Si cada cuarto es distinto, se crea un tipo por cuarto. Así el cliente siempre ve fotos del cuarto que va a recibir.
- Un cuarto puede estar ocupado por cuatro motivos: una reserva (incluida la retención mientras se paga), un cliente directo, la limpieza o estar fuera de servicio.
- **Regla central, aplicada por la base de datos:** dos ocupaciones del mismo cuarto nunca se cruzan en el tiempo.
- Cada reserva bloquea el cuarto hasta la hora de salida más el tiempo de limpieza.
- Un tipo de cuarto está disponible si al menos una de sus unidades está libre durante todo el rango pedido.
- Al reservar, el servidor asigna una unidad. Recepción puede cambiarla por otra libre del mismo tipo.

### 6.3 Precio

- Total = precio del bloque + extras.
- Lo calcula el servidor con las tarifas vigentes. La app nunca envía precios.
- La reserva guarda una copia del precio cobrado. Si el hostal cambia sus tarifas después, la reserva no cambia.
- Los montos son en soles y se guardan en céntimos, como números enteros.

### 6.4 Pago

1. El cliente confirma. El servidor crea la reserva en estado "pendiente de pago" y retiene el cuarto 10 minutos.
2. La app abre el pago del conector activo (demo o pasarela real).
3. El conector avisa al servidor. Solo entonces la reserva pasa a "confirmada" y se emite el código. Pulsar un botón en la app no confirma nada por sí solo.
4. Si no se paga a tiempo, la reserva vence y el cuarto se libera.
5. Reintentos, avisos repetidos o cierre de la app producen una sola reserva y un solo cobro.

Con el interruptor "pago en el hostal" encendido, la reserva nace confirmada y el cobro lo hace el hostal.

### 6.5 Ingreso y salida

- Cada reserva confirmada tiene un código corto y un QR, visibles en "Mis reservas" incluso sin conexión.
- Recepción escanea el QR o escribe el código. El servidor valida que sea de ese hostal, que la reserva esté confirmada, que esté en horario y que no se haya usado antes.
- Se puede ingresar desde 15 minutos antes, si el cuarto ya está libre.
- Si el cliente no llega dentro de los 30 minutos posteriores a su hora, la reserva pasa a "no llegó" y el cuarto se libera.
- El tiempo corre desde la hora reservada, no desde la llegada.
- La salida la marca recepción, o se registra sola al terminar el tiempo. El cuarto pasa a limpieza y vuelve a estar libre cuando recepción lo marca limpio o vence el tiempo de limpieza.

### 6.6 Cancelación y reembolso

- El cliente recibe reembolso total si cancela hasta 1 hora antes de su hora de llegada.
- Si reservó para dentro de menos de 1 hora, tiene 5 minutos de gracia desde el pago.
- Pasados esos plazos no hay reembolso desde la app; queda la vía de soporte.
- Si cancela el hostal o el administrador, el reembolso es total.
- Ninguna reserva pagada se borra: cambia de estado y queda enlazada a su reembolso.

### 6.7 Extras

- Cada hostal administra su propia carta, con sus precios.
- La reserva guarda cada producto con su cantidad y el precio del momento.
- Recepción ve qué preparar y marca "listo en el cuarto". Si un producto falta, lo marca "no disponible" y ese monto se reembolsa.
- Los licores se ofrecen solo si la plataforma y el hostal los activan.

### 6.8 Estados de la reserva

```
pending_payment ──pago aprobado──▶ confirmed ──ingreso──▶ checked_in ──salida──▶ completed
       │                               │
       └── vence ──▶ expired           ├── cancelación ──▶ cancelled
                                       └── no llega ────▶ no_show
```

El estado del pago se lleva aparte: `created`, `pending`, `paid`, `failed`, `refunded`.

---

## 7. Datos

Tablas previstas, agrupadas por tema. Las columnas se definen en cada etapa, dentro de las migraciones.

| Grupo | Tablas | Para qué |
|---|---|---|
| Personas | `profiles`, `lodging_members`, `lodging_invites`, `admins` | Cuenta, pertenencia a un hostal como dueño o recepcionista, invitaciones, administradores |
| Oferta | `lodgings`, `lodging_contacts`, `lodging_photos`, `room_types`, `room_type_photos`, `rooms`, `rates`, `products` | Hostal, tipos de cuarto con fotos etiquetadas, unidades físicas, tarifas por bloque, carta de extras |
| Reservas | `bookings`, `booking_items`, `booking_extensions`, `room_occupancy`, `booking_events` | Reserva, extras pedidos, horas agregadas, ocupación de cada cuarto, historial de cambios |
| Dinero | `payments`, `payment_events`, `refunds`, `payouts`, `lodging_payout_accounts` | Cobros, avisos del conector, reembolsos, liquidaciones al hostal y su cuenta de destino |
| Operación | `notifications`, `device_tokens`, `support_cases`, `audit_log`, `client_errors` | Avisos, teléfonos registrados para push, incidencias, registro de acciones sensibles, errores de la app |
| Configuración | `app_settings`, `districts` | Comisión, tiempos, duraciones, conectores activos; distritos de Lima y Callao |

Implementado en la parte 1B: `profiles`, `admins` y `app_settings`, con las funciones `confirm_adult` y `get_public_settings`. En la etapa 2: `districts`, `lodgings`, `lodging_members`, `room_types`, `rooms`, `rates`, `products`, `lodging_photos` y `room_type_photos`, con `create_lodging`, `submit_lodging`, `admin_review_lodging` y `save_room_type`. En la parte 9C: `lodging_contacts` y las columnas `bookings_paused_at` y `bookings_paused_until` de `lodgings`. En la parte 9D: `booking_extensions` y las columnas `extension_id` de `payments` y `room_occupancy`. En la parte 9E: `private.client_errors` y los ajustes públicos `min_app_build` y `update_url`. En la parte 9G: `reviews` y las columnas `rating_avg` y `rating_count` de `lodgings`. El resto sigue propuesto.

Las tablas que la app nunca debe leer ni escribir directamente, como `admins` y `app_settings`, viven en un esquema `private` que la API no expone. Las reglas para escribir migraciones están en `supabase/README.md`.

Reglas de integridad:

- **`room_occupancy` es la única fuente de verdad de la disponibilidad.** Reservas, clientes directos, limpieza y mantenimiento escriben ahí, y una restricción de exclusión impide que dos filas del mismo cuarto se crucen.
- La ubicación de cada hostal se guarda como punto geográfico (PostGIS) con índice espacial.
- Para publicar un tipo de cuarto se exige al menos una foto de habitación y una de baño, y una de jacuzzi si lo declara.
- Todas las tablas tienen seguridad por fila (RLS) activa.
- Reservas, pagos, ocupación y estados solo se modifican mediante funciones del servidor.
- El contenido del hostal (cuartos, tarifas, carta) lo edita su dueño directamente, limitado por RLS y validaciones.
- El recepcionista ve del cliente solo el nombre y el código de la reserva.
- El teléfono de recepción vive en `lodging_contacts`, aparte de `lodgings`, que cualquiera puede leer. Lo ven el personal del hostal, los administradores y quien tiene una reserva pagada o en curso en ese hostal (parte 9C).
- Un hostal en pausa no aparece en la búsqueda, su oferta sale sin cuartos libres y el servidor rechaza cotizar o reservar (`lodging_paused`). Las reservas ya pagadas no cambian.
- Agregar horas es pasar a un bloque más largo del mismo tipo de cuarto, en el mismo cuarto. El precio es la tarifa vigente del bloque nuevo menos lo ya pagado por el cuarto. El tiempo extra se retiene en `room_occupancy` mientras se paga; el pago es un cobro más de la reserva (`payments.extension_id`), así que entra en ventas, comisión y liquidación. Un pago que llega tarde se devuelve completo (parte 9D).
- Las calificaciones son anónimas: el público y el hostal ven las estrellas, el comentario y el mes, nunca quién escribió; cada cuenta lee solo las suyas. El promedio y los comentarios se muestran desde 3 calificaciones visibles, para que una sola no decida y el hostal no adivine quién escribió. Al eliminar la cuenta, sus comentarios se borran y las estrellas siguen contando (parte 9G).

---

## 8. Operaciones del servidor

| Operación | Quién | Qué garantiza |
|---|---|---|
| `search_lodgings` | Cualquiera | Devuelve hostales cercanos con cuarto libre para la hora y duración pedidas, con precio, distancia y promedio de calificaciones (parte 9G) |
| `get_quote` | Cualquiera | Calcula el total de cuarto más extras con tarifas vigentes |
| `create_booking` | Cliente | En una sola transacción: revalida disponibilidad, asigna unidad, calcula precio, crea reserva y retención |
| `payments-start` | Cliente | Abre el cobro en el conector activo |
| `payments-webhook` | Conector | Verifica la firma, confirma el pago una sola vez y confirma la reserva |
| `cancel_booking` | Cliente, hostal, admin | Aplica las reglas de cancelación y dispara el reembolso |
| `host_check_in` | Dueño, recepcionista | Valida el código y registra el ingreso una única vez |
| `host_check_out`, `host_mark_clean` | Dueño, recepcionista | Cierra la estadía y libera el cuarto |
| `host_block_room` | Dueño, recepcionista | Ocupa un cuarto para un cliente directo o por mantenimiento |
| `host_set_item_status` | Dueño, recepcionista | Marca un extra como listo o no disponible |
| `host_pause_bookings`, `host_resume_bookings` | Dueño, recepcionista | Deja de recibir reservas por 15 minutos a 24 horas o hasta volver a abrir, y vuelve a abrir. Queda en el registro de acciones (parte 9C) |
| `set_reception_phone` | Dueño | Guarda un celular o un fijo de Lima en formato +51, o lo quita (parte 9C) |
| `report_client_error` | Cualquiera, también sin cuenta | Guarda un error de la app ya sin datos personales; los iguales suman a la misma fila. Con topes: textos cortados, 200 errores nuevos por hora y 5000 filas; los que no se repiten en 90 días se borran (parte 9E) |
| `admin_list_client_errors`, `admin_resolve_client_error` | Admin | Lista los errores abiertos y marca uno como resuelto, con registro de la acción. Si reaparece en una compilación más nueva, se reabre (parte 9E) |
| `submit_review` | Cliente | Califica de 1 a 5, con un comentario opcional de hasta 500 letras, una estadía suya terminada, hasta 14 días después de la salida. Una por reserva; se puede cambiar en el plazo. Una cuenta bloqueada no califica (parte 9G) |
| `get_lodging_reviews` | Cualquiera | Los 20 comentarios visibles más recientes de un hostal publicado, sin autor y con el mes; vacío con menos de 3 calificaciones (parte 9G) |
| `admin_list_reviews`, `admin_hide_review` | Admin | Lista los comentarios publicados y oculta uno con motivo, con registro de la acción; una calificación oculta deja de contar en el promedio (parte 9G) |
| `get_extension_options`, `request_extension`, `start_extension_payment` | Cliente | Durante la estadía: bloques más largos con su diferencia de precio y si el cuarto sigue libre; retiene el tiempo extra, todo o nada; abre su cobro. Al pagarse, la reserva cambia de bloque, salida y total (parte 9D) |
| `invite_staff`, `accept_invite`, `revoke_staff` | Dueño, invitado | Gestiona el personal del hostal |
| `submit_lodging`, `admin_review_lodging` | Dueño, admin | Envía el hostal a revisión y lo publica o rechaza |
| `admin_create_payout`, `admin_mark_payout_paid` | Admin | Calcula y registra la liquidación a un hostal |
| `delete_my_account` | Cualquier cuenta | Elimina la cuenta y sus datos personales |
| Tareas automáticas | Servidor | Vence retenciones impagas (también las de horas agregadas), marca "no llegó", cierra estadías terminadas (espera si hay horas por pagar), envía recordatorios |

---

## 9. Conectores: demo ahora, real después

Cada servicio externo que cuesta dinero o exige un trámite queda detrás de un conector. El conector tiene una implementación demo, hecha por nosotros y gratuita, y una real que se activa por configuración. Las pantallas y las reglas no cambian al conectar.

| Conector | Demo (ahora) | Real (después) | Qué hace falta |
|---|---|---|---|
| Pagos | Pasarela demo: pantalla de cobro ficticio con resultado aprobado, rechazado o vencido | Culqi, Izipay o Mercado Pago, con Yape y tarjeta | RUC, cuenta aprobada en la pasarela, comisión por venta |
| Verificación de celular | Código fijo de prueba | SMS o WhatsApp | Proveedor de mensajes, costo por mensaje |
| Push en Android | Firebase, gratuito | No cambia | Proyecto de Firebase |
| Push en iPhone | Avisos dentro de la app | Push real | Cuenta de desarrollador de Apple |
| Inicio de sesión con Apple | Oculto | Activo | Cuenta de desarrollador de Apple |
| Correo de la app (confirmar cuenta, recuperar contraseña) | Registro sin correo de confirmación. El código para crear contraseña (9B) llega al buzón de prueba en local; en el servidor demo, Supabase solo lo entrega a los correos del equipo del proyecto | Servicio de correo | Dominio propio |
| Teselas del mapa | OpenStreetMap | Proveedor con garantía de servicio | Se decide al lanzar |
| Monitoreo de errores | Registro propio en el servidor (parte 9E): la app envía sus errores inesperados sin datos personales y el panel los muestra (A7) | Sentry, plan gratuito, si hace falta más detalle | Cuenta gratuita |
| Servidor | Supabase gratuito | Supabase Pro | Unos US$ 25 al mes |

Reglas de seguridad de los conectores:

1. Lo simulado se aclara donde ocurre, sin la palabra "demo": la pasarela de pago simulada dice "No se cobra dinero real" y el código del celular aparece en pantalla. El 28 de noviembre de 2026 el dueño pidió quitar la franja "DEMO" que iba encima de todas las pantallas, y el 9 de diciembre de 2026, que la app no muestre la palabra "demo" en ningún lugar: ni en el nombre, ni en el ícono, ni en el perfil (parte 9I).
2. El entorno de producción se niega a funcionar con el conector demo de pagos o de verificación de celular.
3. Las llaves de los servicios reales viven como secretos del servidor. Nunca en la app ni en el repositorio.
4. Cada conector real se prueba primero en el modo de pruebas del proveedor.

---

## 10. Estructura de carpetas

```
ALPASO-J-/
├─ README.md
├─ AGENTS.md                    reglas de trabajo para agentes y colaboradores
├─ docs/
│  ├─ ESTRUCTURA.md             este documento
│  └─ pruebas-locales/          instrucciones de cada parte para el agente local
├─ reportes/                    resultados que sube el agente local
├─ apps/
│  ├─ mobile/                   la app Flutter (Cliente y Negocio)
│  │  ├─ lib/
│  │  │  ├─ app/                arranque, rutas, tema, configuración por entorno
│  │  │  ├─ core/               errores, red, ubicación, permisos, formato de soles y fechas
│  │  │  ├─ design/             sistema de diseño: colores, tipografía, componentes
│  │  │  └─ features/
│  │  │     ├─ auth/            C1
│  │  │     ├─ explore/         C2: mapa, lista, filtros
│  │  │     ├─ lodging/         C3 y C4: ficha de hostal y de cuarto
│  │  │     ├─ booking/         C5: reservar, extras, pago, confirmación
│  │  │     ├─ my_bookings/     C6
│  │  │     ├─ profile/         C7
│  │  │     └─ business/        N1 a N7
│  │  │        ├─ onboarding/   rooms/   catalog/   today/
│  │  │        └─ bookings/     staff/   earnings/
│  │  ├─ test/                  pruebas unitarias, de pantalla y de imagen
│  │  ├─ integration_test/      recorridos completos en emulador y simulador
│  │  └─ android/  ios/  web/
│  ├─ admin/                    panel web (etapa 6)
│  └─ site/                     páginas legales (etapa 6)
├─ supabase/
│  ├─ migrations/               esquema versionado; se aplica solo
│  ├─ functions/                pagos, avisos, eliminación de cuenta
│  │  └─ _shared/connectors/    implementaciones demo y real de cada conector
│  ├─ tests/                    pruebas de reglas y permisos
│  └─ seed.sql                  datos de prueba de Lima
├─ e2e/                         recorridos en navegador sobre la app web
├─ tools/                       scripts de apoyo
└─ .github/workflows/           pruebas y compilación automáticas
```

Cada carpeta de `features/` se divide igual:

- `data/`: comunicación con el servidor.
- `domain/`: modelos y reglas.
- `presentation/`: pantallas y su estado.

---

## 11. La app por dentro

| Necesidad | Elección propuesta |
|---|---|
| Estado | Riverpod |
| Navegación | go_router |
| Modelos | freezed y json_serializable |
| Servidor | supabase_flutter |
| Mapa y ubicación | flutter_map, latlong2, geolocator |
| Fotos | image_picker con compresión antes de subir; caché de imágenes |
| Código de ingreso | qr_flutter para mostrar, mobile_scanner para leer |
| Avisos | firebase_messaging y avisos locales |
| Textos | Centralizados en archivos de traducción, en español |

Las versiones exactas quedan fijadas en `apps/mobile/pubspec.lock`.

Decisiones tomadas al crear el proyecto (parte 1A, implementadas):

- **Flutter 3.50 estable.** Desde esta versión Material se importa de `package:material_ui/material_ui.dart`; el import anterior está obsoleto.
- **Identificador `pe.alpaso.app`** en Android y iOS. Es la propuesta de la sección 17 y se puede cambiar hasta el día de publicar.
- **Marca:** se conservan los colores de la versión anterior (oro, carbón y perla), en tema oscuro. Desde la parte 9A, dos letras viajan dentro de la app y no se descargan al abrirla: **Bricolage Grotesque** para títulos, precios y códigos, y **Plus Jakarta Sans** para el resto (las dos con licencia libre SIL OFL 1.1, visible en Perfil → Licencias de código abierto). El sistema de diseño está en `lib/app/theme/` (colores, letras, componentes) y `lib/design/` (movimiento, pase, ícono animado).
- **Textos** centralizados en `lib/l10n/app_es.arb`.

La app tiene dos entornos, elegidos al compilar con un archivo de `apps/mobile/config/`:

- **demo**: usa los conectores simulados. La pasarela de pago dice "No se cobra dinero real" y el código del celular aparece en pantalla. Puede correr sin servidor. No muestra la palabra "demo" en ningún lugar (pedidos del dueño del 28 de noviembre y del 9 de diciembre de 2026).
- **prod**: la que irá a las tiendas. Exige servidor con https y no arranca con conectores demo.

Decisiones de la parte 1C (cuentas en la app, implementadas):

- **Registro con correo y contraseña**, de al menos 8 caracteres, igual que la regla del servidor. Google y Apple llegan cuando se conecten (sección 9).
- **El registro exige marcar "Confirmo que tengo 18 años o más".** La app llama entonces a `confirm_adult`, y la fecha la pone el servidor. Si esa llamada falla, el perfil vuelve a pedir la confirmación con un botón. La app no puede escribir `adult_confirmed_at` ni `is_blocked`: lo impiden los permisos de la base.
- **Sin correo de confirmación.** El servicio de cuentas entrega la sesión al registrarse. Así está el servidor local y así debe quedar el entorno demo (parte 1D) mientras no haya servicio de correo (sección 9). Si el servidor pidiera confirmar el correo, la app lo explica en vez de fallar en silencio.
- **La sesión se guarda en el teléfono** y se recupera al abrir la app.
- **Perfil (C7):** nombre editable, correo, estado de la mayoría de edad, aviso de cuenta bloqueada, cierre de sesión y paso al modo negocio. Sin servidor configurado, el perfil avisa que las cuentas no están disponibles.
- **Direcciones:** `/ingresar` y `/registro`.
- **Los errores del servidor se traducen a mensajes en español.** El texto técnico nunca se muestra.
- **Android:** el permiso de internet va en todas las compilaciones. Solo la compilación de depuración puede usar http, y solo hacia el servidor local (`10.0.2.2`, `127.0.0.1`).

Decisiones de la parte 9H (preparación del APK, implementadas en Android):

- **Un solo nombre en todas las versiones:** toda compilación se instala como **"Al Paso"**, paquete `pe.alpaso.app`, con el mismo ícono. La 9H había creado una variante "Al Paso DEMO" (`pe.alpaso.app.demo`) con ícono propio; el 9 de diciembre de 2026 el dueño pidió quitarla (parte 9I). Consecuencia: la versión de prueba y la de tiendas no pueden estar instaladas a la vez en un mismo teléfono. Gradle sigue leyendo `APP_ENV` de las mismas `--dart-define` que la app, para exigir la firma propia en la de tiendas.
- **Firma propia:** si existe `android/key.properties`, la versión "release" se firma con la llave del proyecto. La automatización lo crea desde 4 secretos de GitHub. La versión de tiendas no compila sin esa llave, y la de prueba usa la de depuración mientras el dueño no la cree. Guía: `docs/FIRMA-ANDROID.md`.
- **Número de compilación:** la cantidad de commits de `main`, puesta por la automatización con `--build-number`. Es el número que compara la versión mínima (9E). No cambia con el tipo de procesador (`force-version-code-ignoring-abi`). Perfil muestra la versión, por ejemplo "Versión 0.1.0 (154)".
- **Un solo APK** (unos 25 MB) para procesadores de 32 y 64 bits, con librerías comprimidas y código ofuscado. Los símbolos para leer los errores se guardan 90 días en la automatización. El registro de errores deja en la pila solo lo que no cambia entre aperturas, para juntar los errores iguales y poder traducirlos con `flutter symbolize`.
- **Revisión del APK** (`tools/apk-check.sh`): paquete, nombre, número, que no sea de depuración, firma y permisos. Los permisos permitidos son internet, ubicación, cámara y estado de la red (lo agrega el lector de QR de Google, sin aviso); uno nuevo hace fallar la automatización.

---

## 12. Entornos

| Entorno | Dónde vive | Para qué | Costo |
|---|---|---|---|
| Local | Contenedores Docker, en la nube del agente y en la automatización | Pruebas automáticas contra un servidor completo | Ninguno |
| Demo | Proyecto gratuito de Supabase, región São Paulo. Lo mantiene al día `.github/workflows/demo.yml`; guía en `docs/ENTORNO-DEMO.md` | Probar en teléfonos reales con pagos demo. El APK se descarga de la página de descargas del repositorio (publicación "Al Paso", `al-paso.apk`) | Ninguno |
| Producción | Proyecto de Supabase separado | Clientes reales | Plan Pro al lanzar |

Los cambios de base de datos son archivos versionados en `supabase/migrations/`. La automatización los aplica; no se pega SQL a mano.

---

## 13. Pruebas

| Nivel | Qué comprueba | Dónde corre |
|---|---|---|
| Reglas de la base | Precio calculado en servidor, sin doble reserva, permisos por rol, estados, retenciones | Nube del agente y automatización |
| Funciones | Pago demo, avisos repetidos del conector, reembolsos | Nube del agente y automatización |
| Unitarias | Lógica, validaciones, formatos | Nube del agente y automatización |
| Pantallas | Cada pantalla en sus estados: cargando, vacía, con error, con datos | Nube del agente y automatización |
| App con servidor | Que la app y el servidor se entienden, contra el servidor local | Nube del agente y automatización |
| Recorrido en navegador | Buscar, reservar, pagar en demo, ver código, ingresar en recepción | Nube del agente y automatización |
| Emulador Android | El mismo recorrido en un Android emulado; genera el APK | GitHub Actions |
| Simulador iPhone | Que iOS compila y el recorrido corre | GitHub Actions o Codemagic, a demanda |
| Manual | GPS real, cámara, fluidez, avisos | El dueño, con una lista corta por etapa |

El agente de la nube no puede correr emuladores ni tocar un teléfono real. Por eso los dos niveles de emulador viven en la automatización y la revisión manual es del dueño.

Una etapa se da por terminada cuando sus pruebas automáticas pasan, hay evidencia (resultados y capturas) y el dueño completó su lista manual.

---

## 14. Forma de trabajo

Decidido por el dueño el 14/11/2026: los dos agentes trabajan de forma autónoma, el trabajo se divide en partes cortas y cada parte termina con un prompt para el agente local.

- El **agente de la nube** escribe el código y las pruebas, las ejecuta y sube los cambios a GitHub.
- El **agente local**, en la laptop del dueño, trae los cambios, ejecuta las pruebas en la laptop y en el teléfono, y sube su reporte. No cambia código.
- Cada etapa se divide en **partes** (1A, 1B…). Cada parte se desarrolla en una rama y se integra a `main` cuando sus pruebas pasan.
- Al terminar una parte, el agente de la nube deja las instrucciones en `docs/pruebas-locales/` y entrega al dueño un prompt corto para su chat local.
- El agente local guarda su resultado en `reportes/`. El agente de la nube lo lee antes de empezar la parte siguiente.
- Ningún secreto ni dato personal se guarda en el repositorio.
- Idioma: documentación y textos de la app en español; código, tablas y carpetas en inglés.

El detalle del traspaso está en `AGENTS.md`.

---

## 15. Etapas

| # | Etapa | Entrega | Criterio de salida |
|---|---|---|---|
| 0 | Estructura | Este documento | Aprobado por el dueño |
| 1 | Cimientos | Proyecto Flutter con variantes demo y prod, sistema de diseño, navegación base, servidor local, cuentas, automatización | Pruebas en verde; APK demo que abre, registra e inicia sesión; iOS compila en la nube |
| 2 | Negocio publica | N1, N2, N3 y aprobación mínima de hostales | Un hostal de prueba queda publicado desde la app; permisos probados |
| 3 | Cliente descubre | C2, C3, C4 con disponibilidad real | La búsqueda solo devuelve cuartos reservables; probado con cruces y limpieza |
| 4 | Reserva y pago demo | C5, C6: cotización, retención, pago demo, código, cancelación y reembolso demo | Sin doble reserva ni precio manipulable; recorrido completo probado |
| 5 | Recepción | N4, N5, N6: ingreso con código, salida, limpieza, cliente directo, extras, avisos | Recorrido cliente más recepción probado; un código sirve una sola vez |
| 6 | Admin, dinero y legales | Panel web, N7, liquidaciones, eliminación de cuenta, páginas legales, soporte | Un administrador aprueba, reembolsa y liquida; la cuenta se elimina de verdad |
| 7 | Endurecimiento | Rendimiento, accesibilidad, revisión de seguridad, ícono, textos, capturas de tienda | Lista manual completa en Android e iPhone reales |
| 8 | Conexión de servicios reales | Pasarela, SMS, Apple, correo, servidor de producción | Cada conector probado en el modo de pruebas del proveedor y luego en real |
| 9 | Piloto y publicación | Prueba cerrada con hostales reales, envío a Google Play y App Store | Aprobación de ambas tiendas |

Las etapas 1 a 7 se completan sin gastar. La 8 empieza cuando el dueño adquiera cada servicio y puede hacerse por partes.

### Partes de la etapa 1

Cada etapa se divide en partes al empezarla. Estas son las de la etapa 1:

| Parte | Entrega | Cómo se comprueba | Estado |
|---|---|---|---|
| 1A | Esqueleto de la app: proyecto Flutter, configuración demo y prod, tema, navegación base, primeras pruebas y automatización | Análisis y pruebas en la nube; el agente local la compila y la abre en el teléfono | Implementada. Verificado en la nube: análisis, 24 pruebas y recorrido en navegador. Falta: compilación Android y teléfono real (agente local) |
| 1B | Servidor base: Supabase local, tablas de identidad (perfiles, administradores, configuración), permisos y sus pruebas | Pruebas de reglas y permisos en la nube y en GitHub | Implementada. Verificado en la nube: 41 pruebas de reglas, que fallan si se rompe una regla a propósito, y un registro real por el servicio de cuentas local |
| 1C | Cuentas en la app: registro, inicio de sesión, confirmación de mayoría de edad y perfil | Pruebas de la app contra el servidor local | Implementada. Verificado en la nube: análisis, 54 pruebas de pantalla, 10 pruebas de la app contra el servidor local, recorrido de cuentas en navegador (9 de 9) y las pruebas de reglas del servidor sin cambios. Verificado por el agente local (19/11): análisis, pruebas, APK y recorrido en el emulador Android 16; automatización de GitHub en verde. Falta: registro real en un dispositivo, que llega con el entorno demo (1D) |
| 1D | Entorno demo: proyecto demo de Supabase con las migraciones aplicadas, APK demo descargable y compilación de iOS en la nube | Registro real desde el teléfono contra el entorno demo; iOS compila | Implementada la automatización (`.github/workflows/demo.yml`) y la guía `docs/ENTORNO-DEMO.md`. Verificado en la nube: revisión de las automatizaciones y comprobación del servidor contra el local. Verificado en GitHub: la app compila para iPhone sin firmar. Falta: que el dueño cree el proyecto demo y cargue sus datos en GitHub, la primera corrida en GitHub y el registro desde el teléfono |

La parte 1B original incluía también las cuentas en la app. Se dividió en 1B y 1C para que cada parte sea corta.

### Partes de la etapa 2

| Parte | Entrega | Cómo se comprueba | Estado |
|---|---|---|---|
| 2A | Servidor de la oferta: distritos, hostales con ubicación, personal, tipos de cuarto, cuartos, tarifas, extras; registrar, enviar a revisión y publicar | Pruebas de reglas y permisos | Implementada. Verificado en la nube: 50 pruebas pgTAP nuevas (91 en total) |
| 2B | Modo negocio en la app: mis hostales, registrar con ubicación en el mapa, editar, estado de revisión y envío | Pruebas de pantalla y de la app contra el servidor local | Implementada. Verificado en la nube: 12 pruebas de pantalla y 7 contra el servidor local |
| 2C | Tipos de cuarto con tarifas y cuartos, y carta de extras, en la app | Ídem | Implementada. Verificado en la nube: `save_room_type` con 14 pruebas pgTAP (105 en total), 76 pruebas de pantalla en total y 24 de la app contra el servidor local |
| 2D | Fotos del hostal y de cada tipo de cuarto (habitación, baño, jacuzzi), exigidas para publicar | Ídem, con el almacenamiento de fotos local | Implementada. Verificado en la nube: 16 pruebas pgTAP nuevas (121 en total), 78 pruebas de pantalla y 28 de la app contra el servidor local con almacenamiento real |
| 2E | Recorrido completo: un hostal de prueba queda publicado desde la app | Recorrido en navegador contra el servidor local; agente local en el emulador | Implementada. Verificado en la nube: `e2e/business.cjs`, 11 de 11 pasos en tres corridas seguidas (registro, hostal, fotos reales, cuarto, envío, aprobación, publicado y visible sin sesión). Corre también en GitHub. Falta: emulador (agente local) |

Decisiones de la etapa 2 (implementadas en 2A y 2B):

- **El estado del hostal solo lo cambia el servidor:** `create_lodging` lo crea en borrador, `submit_lodging` lo pasa a revisión y `admin_review_lodging` lo publica o lo rechaza con motivo.
- **Para enviar a revisión** hacen falta: al menos una foto del hostal, al menos un tipo de cuarto activo con una tarifa y un cuarto activo, y en cada tipo de cuarto con precio una foto de la habitación y una del baño (y del jacuzzi si lo tiene). Si falta algo, el servidor dice qué, y la app lo muestra en una lista.
- **Fotos:** se guardan en el almacenamiento `lodging-photos`, en una carpeta por hostal. Solo el dueño sube o borra, y solo en la carpeta de su hostal. Una fila de foto solo puede apuntar a un archivo ya subido. La app reduce cada foto a 1600 px antes de subirla. La lectura es pública porque las fotos de un hostal publicado las ve cualquiera.
- **Una cuenta puede tener hasta 3 hostales sin publicar a la vez** (configuración `max_open_lodgings_per_account`). Para registrar un hostal hay que haber confirmado la mayoría de edad.
- **La ubicación debe caer en Lima Metropolitana o Callao.** Se marca moviendo el mapa de OpenStreetMap bajo un pin fijo.
- **Hasta que exista el panel de administración (etapa 6)**, los hostales se aprueban con `npm run admin:review`, que usa la llave de servidor.
- **Sin sesión** solo se ve lo publicado. Los números de cuarto y el personal nunca son públicos.
- **Un tipo de cuarto se guarda completo o no se guarda** (`save_room_type`): datos, precios por bloque y números de cuarto en una sola operación. Un número de cuarto no se repite en el mismo hostal.
- **Precios:** se escriben en soles en la app y viajan en céntimos. Cuarto: de S/ 1 a S/ 5,000 por bloque. Extra: de S/ 0.50 a S/ 1,000.
- **Formularios:** se construyen completos (no con listas que construyen solo lo visible), para que se validen todos sus campos en cualquier tamaño de pantalla.

---

### Partes de la etapa 3

| Parte | Entrega | Cómo se comprueba | Estado |
|---|---|---|---|
| 3A | Disponibilidad en el servidor: `room_occupancy` con restricción de exclusión, `search_lodgings` y `get_lodging_offer` | Pruebas de reglas con cruces, limpieza y retenciones | Implementada. Verificado en la nube: 28 pruebas pgTAP nuevas (149 en total); quitar la limpieza a propósito las hace fallar |
| 3B | Explorar en la app: lista y mapa con precios, duración, llegada, filtros y búsqueda por distrito, sin cuenta | Pruebas de pantalla y contra el servidor local | Implementada. Verificado en la nube: 12 pruebas de pantalla y 5 contra el servidor local |
| 3C | Ficha del hostal y del cuarto: fotos, servicios, ubicación y tipos de cuarto con precio y disponibilidad | Ídem | Implementada. Verificado en la nube, con las pruebas de 3B |
| 3D | Recorrido: lo publicado en la etapa 2 aparece en la búsqueda y desaparece cuando todo está ocupado | Recorrido en navegador contra el servidor local | Implementada. Verificado en la nube: `e2e/business.cjs`, 14 de 14 pasos. Falta: emulador y GPS real (agente local) |

Decisiones de la parte 3A (implementadas):

- **`room_occupancy` es la única fuente de verdad.** Una restricción de exclusión de la base impide que dos ocupaciones del mismo cuarto se crucen. Los rangos incluyen el inicio y no el fin, así que una ocupación puede empezar justo cuando termina otra.
- **Un cuarto está libre** si nada lo ocupa desde la llegada hasta la salida más el tiempo de limpieza del hostal. Una reserva guardará en su ocupación la estadía más la limpieza.
- **Las retenciones vencidas no ocupan.** La tarea que las borra llega con las reservas (etapa 4).
- **Explorar** se usa sin cuenta. Sin la ubicación del teléfono busca en toda Lima (30 km desde el centro); con "Cerca de mí", en 5 km. La llegada es "ahora", "más tarde hoy" u "otro día" hasta 7 días. Los filtros son distrito, precio máximo, jacuzzi y cochera.
- **Pruebas de base de datos:** cada una mira solo sus propios datos, para pasar también en una base con datos de otras pruebas.
- **Búsqueda:** hasta 7 días adelante (`max_advance_days`), radio de 5 km por omisión y 30 km como máximo, o por distrito. Devuelve el precio más bajo del bloque pedido entre los tipos de cuarto con uno libre. Nadie ve las ocupaciones salvo el personal del hostal.

### Partes de la etapa 4

| Parte | Entrega | Cómo se comprueba | Estado |
|---|---|---|---|
| 4A | Servidor de reservas y pago demo: cotización, reserva con retención, pasarela demo, avisos idempotentes, vencimiento, cancelación y reembolso | Pruebas de reglas | Implementada. Verificado en la nube: 52 pruebas pgTAP nuevas (201 en total) |
| 4B | Reservar en la app (C5): duración, llegada, extras, total del servidor, pago demo con rótulo y confirmación con código | Pruebas de pantalla y contra el servidor local | Implementada. Verificado en la nube: pruebas de pantalla y 6 contra el servidor local, incluida la concurrencia (dos clientes, un cuarto: uno lo obtiene) |
| 4C | Mis reservas (C6): reserva activa con código y QR, cómo llegar, tiempo restante, cancelación, historial | Ídem | Implementada. Verificado en la nube; el código se ve sin conexión (caché probada cortando la red) |
| 4D | Recorrido: buscar, reservar, pagar en demo, ver el código y cancelar con reembolso | Recorrido en navegador contra el servidor local | Implementada. Verificado en la nube: `e2e/business.cjs`, 18 de 18 pasos. Falta: emulador (agente local) |

Decisiones de la parte 4A (implementadas):

- **El precio lo calcula el servidor** (`get_quote` para mostrar, y de nuevo en `create_booking`). La reserva guarda una copia del precio del cuarto y de cada extra.
- **`create_booking`** exige sesión, mayoría de edad y una sola reserva sin pagar por cuenta. Asigna el primer cuarto libre del tipo, bloqueando el tipo de cuarto para que dos personas no se lleven el mismo cuarto, y lo retiene 10 minutos (`hold_minutes`). Reintentar con la misma clave devuelve la misma reserva.
- **Solo el aviso del conector confirma.** `private.apply_payment_event` registra cada aviso una sola vez por su identificador. Un pago que llega cuando la reserva ya venció o se canceló no la confirma y se reembolsa completo.
- **La pasarela demo** (`demo_gateway_complete`) solo funciona con `payments_provider = 'demo'`.
- **Cancelación:** sin pagar, se cancela libre. Pagada, con reembolso total hasta 1 hora antes de la llegada, o dentro de los 5 minutos desde el pago si se reservó para dentro de menos de 1 hora. Fuera de plazo no se cancela desde la app; queda la vía de soporte.
- **Vencimiento:** una tarea de `pg_cron` vence cada minuto las retenciones sin pagar. Reservar y pagar también las vencen antes de actuar.
- **Permisos:** el cliente ve sus reservas y pagos; el personal del hostal ve las reservas de su hostal pero no los cobros. Nadie escribe estas tablas directamente.
- **Parte R1, correcciones de los reportes locales de las etapas 2 a 6 (implementada y verificada en la nube):**
  - Horas de Lima en toda la app, sin importar la zona horaria del teléfono (`lib/core/time/lima_time.dart`: UTC−5 fijo, Perú no usa horario de verano). El panel también muestra las horas de Lima.
  - El detalle de una reserva, con su código y QR, abre sin conexión desde la copia guardada, con un aviso; sin conexión no se ofrece cancelar.
  - Explorar vuelve a buscar al deslizar hacia abajo (también sin resultados), al volver a la pestaña y al volver a la app. Reservas también se actualiza al volver a su pestaña.
  - "Cerca de mí" usa en Android el servicio de ubicación del sistema, no el de Google (no aparece el aviso "Location Accuracy"); si no obtiene la ubicación dice por qué (apagada, sin permiso, permiso bloqueado con botón a Ajustes, o sin respuesta a tiempo) y usa la última posición si tiene menos de 10 minutos.
  - El botón de borrar un tipo de cuarto o un extra dice "Eliminar"; Wifi y cochera tienen cada uno su ícono; el panel muestra los estados de las reservas en español.
  - Sin franja "DEMO" encima de las pantallas (pedido del dueño).
  - En GitHub, cada commit de `main` tiene su propia corrida de CI: ya no se descarta la anterior.
- **Verificación de celular (C1), implementada después de la etapa 6:** antes de la primera reserva se verifica un celular peruano (`request_phone_code` y `verify_phone_code`). Con el conector demo (`otp_provider = 'demo'`) el código es siempre 123456 y la app lo muestra en pantalla (desde la 9I, sin la palabra "demo"). Con un proveedor real todavía sin conectar, pedir un código falla en vez de fingir el envío. Un celular verificado no se repite entre cuentas; 5 intentos fallidos agotan el código; no se pide otro antes de un minuto. Lo controla `require_phone_verification`. Verificado: 13 pruebas pgTAP, pruebas de pantalla, 1 contra el servidor y el recorrido en navegador (23 de 23).
- **App (4B y 4C):** reservar pide sesión; los extras se eligen con cantidades y el total se pide al servidor en cada cambio. La pasarela simulada dice "No se cobra dinero real" (hasta la 9I decía "PASARELA DEMO · No se cobra dinero real"). Tras un rechazo se reintenta con un cobro nuevo. "Mis reservas" guarda la última lista en el teléfono para mostrar el código sin conexión. El QR contiene `ALPASO:<código>`.

### Partes de la etapa 5

| Parte | Entrega | Cómo se comprueba | Estado |
|---|---|---|---|
| 5A | Servidor de recepción: tablero del día, ingreso con código, salida, limpieza, cliente directo, extras, cancelación del hostal, personal con invitaciones y tareas automáticas | Pruebas de reglas | Implementada. Verificado en la nube: 48 pruebas pgTAP nuevas (249 en total), con la corrección de la salida antes de la hora reservada |
| 5B | Recepción en la app (N4 a N6): tablero Hoy, ingreso con código, salida, limpieza, cliente directo, extras; reservas del hostal; personal | Pruebas de pantalla y contra el servidor local | Implementada. Verificado en la nube: 8 pruebas de pantalla y 9 contra el servidor local. El ingreso es escribiendo el código; leer el QR con la cámara queda pendiente |
| 5C | Recorrido: cliente reserva, recepción lo hace ingresar con el código (una sola vez), marca la salida y la limpieza | Recorrido en navegador contra el servidor local | Implementada. Verificado en la nube: `e2e/business.cjs`, 22 de 22 pasos. Falta: emulador (agente local) |

Decisiones de la parte 5A (implementadas):

- **Ingreso:** `host_check_in` acepta el código o el contenido del QR (`ALPASO:<código>`), sin importar mayúsculas ni espacios. Sirve solo en su hostal, desde 15 minutos antes de la llegada (`check_in_early_minutes`) hasta la hora de salida, y una sola vez. Un código de otro hostal responde igual que uno inexistente.
- **Salida y limpieza:** la salida cierra la estadía y abre la limpieza del hostal; marcar limpio libera el cuarto desde ya. Sin salida manual, la estadía se cierra sola al terminar el tiempo y la limpieza ya estaba incluida.
- **No llegó:** a los 30 minutos de la hora reservada (`no_show_minutes`) la reserva pasa a "no llegó", sin reembolso, y el cuarto se libera. Las dos transiciones las hace `pg_cron` cada minuto.
- **Cliente directo y fuera de servicio:** `host_block_room` nunca pisa una reserva de la app (lo impide la restricción de exclusión) y la app se entera al instante porque escribe en `room_occupancy`.
- **Extras:** un extra marcado "no disponible" se reembolsa. Los reembolsos de un cobro pueden ser varios pero nunca suman más que lo cobrado (lo vigila la base).
- **Cancelación del hostal:** solo el dueño (o un administrador), con motivo, y con reembolso total.
- **Salida antes de la hora reservada:** la limpieza empieza siempre en el momento de la salida (corrección en `20261119150000_fix_early_check_out.sql`).
- **App de recepción:** el recepcionista entra directo a "Recepción" desde el modo negocio; el dueño la abre desde la ficha de un hostal publicado, junto a "Reservas" y "Personal". Se une con "Unirme a un hostal" y el código del dueño. Leer el QR con la cámara (`mobile_scanner`) queda pendiente; mientras tanto se escribe el código. Los avisos push quedan para la conexión de Firebase.
- **Personal:** el dueño genera un código de 8 caracteres que vale 48 horas y una sola vez; quien lo usa queda como recepcionista. El dueño ve a su personal y puede retirar recepcionistas, nunca al dueño. El recepcionista ve del cliente solo el nombre y el código.

### Partes de la etapa 6

| Parte | Entrega | Cómo se comprueba | Estado |
|---|---|---|---|
| 6A | Servidor: eliminar cuenta, soporte, ingresos con comisión, cuenta de destino, liquidaciones, acciones del admin con registro | Pruebas de reglas | Implementada. Verificado en la nube: 35 pruebas pgTAP nuevas (284 en total) |
| 6B | App: eliminar cuenta y ayuda (C7), ingresos y cuenta de destino (N7) | Pruebas de pantalla y contra el servidor local | Implementada. Verificado en la nube: 4 pruebas de pantalla y 2 contra el servidor local (tras eliminarla, la cuenta no entra y el correo se puede volver a usar) |
| 6C | Panel de administración web (A1 a A6) | Pruebas y recorrido en navegador | Implementada en `apps/admin`. Verificado en la nube: 7 pruebas de pantalla, 8 pgTAP de sus consultas (301 en total) y `e2e/admin.cjs` 7 de 7 contra el servidor local. A6 es de solo lectura: la configuración se cambia con migraciones |
| 6D | Páginas legales: términos, privacidad, eliminación de cuenta y libro de reclamaciones | Revisión; validación legal del dueño | Implementada en `apps/site`. Verificado en la nube: `e2e/site.cjs` 10 de 10 y 9 pruebas pgTAP del Libro de Reclamaciones (293 en total). Falta: revisión de un abogado, datos de la empresa y publicar en un dominio |

Decisiones de la parte 6A (implementadas):

- **Eliminar la cuenta** (`delete_my_account`): borra el nombre, reemplaza el correo, quita la contraseña y las identidades de acceso, cierra las sesiones y bloquea la cuenta. Las reservas pagadas quedan como registro de dinero, sin datos personales. Antes hay que terminar o cancelar las reservas activas, y quien es dueño de un hostal lo resuelve con soporte. **Por verificar en el entorno demo:** que el proyecto de Supabase en la nube permita a la función escribir en `auth.users`; si no, se hará con una función del servidor con la llave de servicio. El bloqueo usa una fecha lejana y no `infinity`, que el servicio de cuentas no sabe leer (corrección en `20261119170000_fix_deleted_account_ban.sql`). Tras eliminar, la app cierra la sesión solo en el teléfono.
- **Comisión:** 10 % por omisión (`commission_percent`, no pública). Es una decisión abierta de la sección 17.
- **Ventas y liquidaciones:** una reserva cuenta para el hostal cuando ya no se cancela con reembolso (en curso, terminada o "no llegó"). La venta es lo cobrado menos lo reembolsado. `admin_create_payout` toma todas las reservas sin liquidar, descuenta la comisión, y cada reserva entra a una sola liquidación. `admin_mark_payout_paid` exige la referencia de la transferencia.
- **Cuenta de destino:** titular, banco y CCI de 20 dígitos. Solo la ven el dueño y el admin.
- **Admin:** bloquear o desbloquear cuentas (nunca a un admin), reembolsar por soporte (con motivo, nunca más que lo cobrado, no si ya se liquidó al hostal), suspender o reponer hostales, y resolver incidencias. Todo queda en `private.audit_log`, igual que aprobar o rechazar hostales.
- **Libro de Reclamaciones (6D):** `submit_complaint` registra reclamos y quejas con o sin cuenta, con número correlativo por año (2026-000001). Los datos del consumidor viven en `private.complaints`; solo el admin los lee y responde, con registro.
- **Páginas públicas (6D):** `apps/site`, HTML estático sin compilar. Términos y privacidad son **borradores rotulados** para revisión legal.
- **Soporte:** cualquier cuenta abre incidencias (hasta 5 por hora), opcionalmente sobre una reserva suya; solo ella y el admin las ven.

### Partes de la etapa 7

| Parte | Entrega | Cómo se comprueba | Estado |
|---|---|---|---|
| 7A | Leer el QR de la reserva con la cámara en Recepción (`mobile_scanner`); Explorar se actualiza al volver del modo negocio; los avisos no pasan de un modo al otro; mapa del dueño con "Mi ubicación", que se mueve al distrito elegido y avisa si el pin queda lejos | Pruebas de pantalla, pgTAP y contra el servidor; prueba en el emulador | Implementada. Verificado en la nube: 10 pruebas de pantalla nuevas, 5 pgTAP (319 en total) y 1 contra el servidor. Verificado en el emulador (reporte 7A-7B): compila con la cámara, permiso de cámara y volver del modo negocio. Falta: el mapa del dueño en el emulador (7A2) y leer un QR real con la cámara (la del emulador no apunta al QR) |
| 7B | Accesibilidad: pautas de Android e iOS (botones de 48 × 48 y 44 × 44 con nombre, contraste de texto) en 16 pantallas, y las mismas pantallas en un teléfono chico con letra al 200 % | `test/a11y/accessibility_test.dart` (32 pruebas) | Implementada. Corregido: filas con botón o precio a la derecha (ficha del hostal, Recepción, extras de Reservar, Mis reservas, lista del modo negocio), filas de montos (Reservar, Ingresos) y "Llegada" en Explorar. La prueba revisa también que, con letra grande, ninguna fila deje texto a la derecha. Verificado en el emulador con letra al 200 % (reporte 7A-7B; lo que falló se corrigió en 7A2). Falta: TalkBack y VoiceOver |
| 7C | Revisión de seguridad: permisos de la base, límites de uso, datos personales, llaves | Revisión y pruebas | Implementada y comprobada en el emulador (reporte 7C), salvo el borrado de la copia de reservas al cerrar sesión, que no funcionaba y se corrigió en 7D. Resultado en `docs/SEGURIDAD.md`. Corregido: el límite de 5 intentos del código del celular no funcionaba (`20261128100000_fix_phone_code_attempts.sql`). Nuevo: auditoría automática `15_security_audit_test.sql`; sin respaldo de Android; se borra la copia de las reservas al cerrar sesión; la app de tiendas no muestra la pasarela ni el código demo. Verificado en la nube: 327 pgTAP, 167 de pantalla, 52 contra el servidor. Falta: compilar en el emulador (cambió el manifiesto de Android) |
| 7D | Ícono, nombre y pantalla de arranque | Revisión en el emulador | Implementada y comprobada en el emulador (reporte 7D). Ícono elegido por el dueño: una cama de líneas doradas sobre carbón, sin marco. Dibujo en `docs/marca/`; `npm run app:icons` genera Android (con ícono adaptable), iPhone (sin canal alfa), web y los de las tiendas (512 y 1024). Arranque en carbón con el ícono al centro, también en Android 12 o más nuevo. Verificado en la nube: `test/branding/app_icon_test.dart` (3 pruebas). Falta: verlo en el emulador |
| 7E | Rendimiento: consultas e índices con muchos hostales y reservas, tamaño del APK | Mediciones | Implementada. `npm run db:perf` (`tools/perf.sql`) llena la base con 3 000 hostales, 36 000 cuartos, ~720 000 ocupaciones y 200 000 reservas, mide 10 consultas y lo deshace; corre en cada cambio en GitHub. Buscar: ~20 ms; ficha, cotizar, Mis reservas, recepción e ingresos: menos de 2 ms. Corregido: faltaba un índice de devoluciones por reserva y las liquidaciones pendientes tardaban 0,65 s (ahora ~0,1 s; `20261128110000_performance.sql`). En la app, las fotos se cargan en memoria al tamaño en que se muestran. Falta: medir el tamaño del APK de publicación en la laptop |
| 7F | Textos finales y capturas para las tiendas | Revisión del dueño | Implementada como borrador. `docs/tiendas/FICHA-TIENDAS.md`: textos de Google Play y App Store (comprobados con `npm run store:check`, también en GitHub), clasificación por edad (18+), privacidad y lista antes de enviar. `npm run store:screenshots` arma las capturas con título. Revisión de textos de la app con una prueba (sin "demo" en textos de clientes reales, signos de apertura). Falta: capturas nuevas del emulador y, para las finales, fotos reales de un hostal del piloto con su permiso [dueño] |

Decisiones de la etapa 7 (implementadas):

- **QR en recepción:** solo se aceptan QR con el formato `ALPASO:<código>`; cualquier otro se rechaza en la app sin consultar al servidor. El servidor decide igual que con el código escrito: una sola vez y en su horario. El botón de la cámara solo aparece en Android e iPhone; el código escrito sigue disponible siempre.
- **Centros de distrito:** `districts` guarda un centro y un radio aproximados (`20261128090000_district_centers.sql`). Al elegir el distrito, el mapa del dueño va a su centro; si el pin queda más lejos que el radio, la app avisa con los km, pero no impide guardar. No son límites oficiales: el administrador revisa la ubicación.
- **Ícono y arranque (7D):** el dueño descartó cuatro propuestas (llave-reloj, pin con reloj, monograma) y una cama rellena dentro de un marco ("parece un auto"), y eligió una cama de líneas doradas, a partir de una imagen suya. Se dibujó propia, en vector, con el oro de la marca. La app es siempre oscura: el arranque y el fondo detrás de la app son carbón, con o sin modo oscuro del teléfono.
- **Letra grande:** desde 130 % de tamaño de letra, lo que va a la derecha de una fila (botón o precio) pasa debajo del texto (`AdaptiveListTile`).

### Partes de la etapa 8

La etapa 8 conecta los servicios reales. Las partes que necesitan una cuenta o un trámite del dueño (pasarela, SMS, correo, Firebase, servidor de producción) esperan; mientras tanto se hace lo que no depende de ellas.

| Parte | Entrega | Cómo se comprueba | Estado |
|---|---|---|---|
| 8A | Avisos dentro de la app: campana con el número de avisos sin leer en Explorar, Reservas y el modo negocio; pantalla de avisos. Cliente: reserva confirmada, cancelada, vencida, "no llegó", reembolso y recordatorio 30 minutos antes. Hostal (dueño y recepcionistas): reserva nueva y cancelada | pgTAP, pantalla, contra el servidor y recorridos | Implementada. Verificado en la nube: 17 pgTAP nuevas, 7 de pantalla, 1 contra el servidor; recorridos 9/9 y 23/23. Falta: el emulador |
| 8B | El servidor de producción no acepta conectores demo: ajuste `environment` (demo o production); con production, `payments_provider` y `otp_provider` no pueden ser demo, y esos ajustes no se borran. El panel dice en Configuración si el servidor mueve dinero real. Guía del servidor de producción en `docs/PRODUCCION.md` | pgTAP y pantalla del panel | Implementada. Verificado en la nube: 10 pgTAP nuevas y 1 del panel. Falta: el panel en la laptop |
| 8C | Documentos legales en la app (C7): Términos, Privacidad y Libro de Reclamaciones en Perfil, con o sin sesión, y el Libro desde Ayuda. Abren las páginas de `apps/site` en el navegador. Nuevo ajuste `SITE_URL`, obligatorio y con https en la versión de tiendas | Pantalla y configuración | Implementada. Verificado en la nube: 7 pruebas nuevas (4 de pantalla, 3 de configuración) y accesibilidad; recorridos 9/9 y 23/23. Falta: el emulador |
| 8D | Foto de cada extra de la carta (N3): el dueño la pone, la cambia o la quita en el formulario del extra; el cliente la ve al elegir extras en Reservar. Va en la carpeta del hostal, con las mismas reglas que las demás fotos | pgTAP, pantalla y contra el servidor | Implementada. Verificado en la nube: 6 pgTAP nuevas, 4 de pantalla y 1 contra el servidor con una subida real. Falta: el emulador |
| 8E | Reglas del hostal (C3): el dueño las escribe en el formulario del hostal (hasta 600 caracteres) y el cliente las ve en la ficha. Filtro de Wifi en Explorar (C2: "cochera y otros servicios"), en el servidor | pgTAP, pantalla, contra el servidor y recorrido | Implementada. Verificado en la nube: 6 pgTAP nuevas, 4 de pantalla y 1 contra el servidor; recorrido de negocio 23/23; rendimiento dentro del límite. Falta: el emulador |
| 8F | Bienvenida (C1): la primera vez que se abre la app en un teléfono, qué es Al Paso en tres líneas y la confirmación de tener 18 años o más. Sin confirmarla no se entra a ninguna pantalla; quien dice ser menor de edad no puede seguir. Se recuerda en el teléfono | Pantalla, recorrido en navegador y en el emulador | Implementada. Verificado en la nube: 5 pruebas de pantalla y accesibilidad; recorridos 10/10 (con la bienvenida) y 23/23. Falta: el emulador |
| 8G | Explorar con el mapa primero, como las apps de taxi (pedido del dueño): al abrir, el mapa de la zona donde está el teléfono, con un punto azul y los hostales con cuarto libre marcados con su precio; abajo, un panel deslizable con la lista. "Buscar en esta zona" al mover el mapa; botón para volver a tu ubicación; sin permiso, el mapa muestra los hostales encontrados y ofrece "Usar mi ubicación". La vista de solo lista sigue disponible. Mapa oscuro (las calles de OpenStreetMap con los colores invertidos, sin otro proveedor) y cada hostal con un ícono de cama y su precio (pedido del dueño) | Pantalla, accesibilidad y recorridos | Implementada. Verificado en la nube: 7 pruebas nuevas, accesibilidad y recorridos 10/10 y 23/23. Corregido: en el navegador, "Cerca de mí" se quedaba cargando. Falta: el emulador, con mapa real |
| 8H | Revisión completa de la app (pedido del dueño): todas las pruebas automáticas y un recorrido de todas las pantallas como cliente, como dueño y en un teléfono chico. Correcciones: la campana muestra el aviso al pagar o cancelar sin esperar; con tu ubicación, el mapa encuadra el punto azul y los 3 hostales más cercanos; sin ubicación, la tarjeta no muestra una distancia medida desde el centro de Lima; "Usar mi ubicación" no tapa ningún ícono, también en un teléfono chico; la tarjeta dice Wifi | Pantalla y recorrido completo | Implementada. Verificado en la nube: 2 pruebas nuevas que fallan sin la corrección; recorrido completo 26/26. Falta: el emulador |

Decisiones de la parte 8A (implementadas):

- **Los avisos los escribe solo el servidor** (`public.notifications`), a partir del historial de cada reserva y de los reembolsos (`20261129090000_notifications.sql`). La app los lee y los marca como leídos; no puede escribirlos. Cuando exista el push (Firebase), se enviará desde esta misma tabla.
- **A quién:** en una cancelación se avisa a la otra parte (si cancela el cliente, al hostal; si cancela el hostal, al cliente, con el motivo). Al hostal solo le llegan reservas ya pagadas.
- **Recordatorio:** 30 minutos antes de la llegada, una sola vez, y solo si se pagó con más de 45 minutos de anticipación (para una reserva "ahora" sería ruido).
- **Bienvenida (8F):** la confirmación de edad en el teléfono no reemplaza la de la cuenta: para reservar sigue haciendo falta confirmar la mayoría de edad en el perfil, que queda registrada en el servidor.
- **Sin push todavía:** con la app abierta, la campana revisa cada minuto y al volver a la app. Los avisos de más de 60 días se borran.

### Partes de la etapa 9

La etapa 9 prepara la publicación. Mientras no haya hostales piloto ni cuentas de tienda, se pule lo que verán los clientes.

Lo que falta para un APK útil y el orden propuesto de las partes 9B a 9H están en `docs/ANTES-DEL-APK.md` (propuesto, 9 de diciembre de 2026).

| Parte | Entrega | Cómo se comprueba | Estado |
|---|---|---|---|
| 9A | Diseño visual nuevo (pedido del dueño: "mejora el aspecto visual, tipo de letra, diseño y movimientos, que se vea novedoso"). Letras Bricolage Grotesque y Plus Jakarta Sans. Tema completo: botones con degradado dorado, tarjetas con borde fino, campos, chips, hojas, diálogos y barra inferior. Movimiento: transición entre páginas, tarjetas que entran escalonadas, efecto al presionar, esqueletos de carga en vez de círculos girando, pines que caen con rebote, punto azul con ondas (3 veces), contador del panel que se desliza. Novedades: el ícono de la cama se dibuja solo en la bienvenida; la reserva es un pase con troquel, QR que aparece como un sello y código cuyas letras se juntan; tarjeta de pago; cabecera del perfil con iniciales; estados con color (dorado, verde, gris, rojo). Todo se apaga con "reducir movimiento" del teléfono | Pantalla, accesibilidad (contraste y letra al 200 %) y recorridos | Implementada. Verificado en la nube: 9 pruebas nuevas del sistema de diseño; 223 de pantalla, 55 contra el servidor; recorridos y recorrido completo 26/26. Falta: verlo en el emulador |
| 9B | Recuperar y cambiar la contraseña (C1 y C7; `docs/ANTES-DEL-APK.md`, F1). "¿Olvidaste tu contraseña?": el servidor envía al correo un código de 6 dígitos, sin enlaces y con texto neutro (`supabase/templates/recovery.html`); con el código y la contraseña nueva la persona entra a su cuenta. El servidor responde igual si el correo no tiene cuenta. "Cambiar contraseña" en el perfil: el servidor exige la actual (`require_current_password`). El servidor local incluye el buzón de prueba (mailpit) | Pantalla, accesibilidad, contra el servidor (con el correo real del buzón) y recorrido | Implementada. Verificado en la nube: 7 de pantalla, 4 de accesibilidad, 4 contra el servidor; recorrido de cuentas 13/13. Falta: el emulador |
| 9C | Pausar reservas y teléfono de recepción (N1, N4, C3 y C6; `docs/ANTES-DEL-APK.md`, F2 y F3). El dueño o un recepcionista pausa las reservas por 1 h, 3 h o hasta volver a abrir, desde la ficha del hostal o desde Hoy. En pausa, el hostal sale de la búsqueda y el servidor no deja cotizar ni reservar; las reservas pagadas no cambian y la pausa con hora termina sola. El dueño puede poner un teléfono de recepción (celular o fijo de Lima); el cliente lo ve con los botones "Llamar a recepción" y WhatsApp solo mientras su reserva está pagada o en curso | Base de datos (23), pantalla, accesibilidad, contra el servidor y recorridos | Implementada. Verificado en la nube: 23 de base de datos, 18 de pantalla, 4 contra el servidor; recorridos de negocio 23/23, cuentas 13/13, sitio 10/10 y panel 7/7. Falta: el emulador |
| 9D | Agregar horas a la estadía (C6; `docs/ANTES-DEL-APK.md`, F6). Durante la estadía, el cliente pasa a un bloque más largo de su tipo de cuarto en el mismo cuarto y paga solo la diferencia con la tarifa vigente. El servidor revisa que el cuarto siga libre después de la salida con su limpieza, retiene ese tiempo mientras se paga y, al pagarse, cambia el bloque, la salida y el total de la reserva; el cobro entra en ventas y liquidación. Pago tardío: reembolso completo. La salida automática espera si hay horas por pagar. No se agregan horas con el hostal en pausa. Avisos al cliente y al hostal. Incluye correcciones de letra grande en el detalle de la reserva y en la hoja de pausa | Base de datos (38), pantalla, accesibilidad, contra el servidor y recorridos | Implementada. Verificado en la nube: 38 de base de datos (427 en total), 8 de pantalla, 6 contra el servidor; recorridos de negocio 23/23, cuentas 13/13, sitio 10/10 y panel 7/7. Falta: el emulador |
| 9E | Versión mínima, pantalla sin conexión y registro de errores (`docs/ANTES-DEL-APK.md`, F5, F9 y T1). **Versión mínima:** el servidor guarda `min_app_build` y `update_url` (públicos, se cambian con una migración); una app con un número de compilación menor muestra "Actualiza Al Paso" encima de todo y no deja seguir; se vuelve a consultar al volver al frente; si no hay respuesta, no se bloquea. **Sin conexión:** una pantalla común para lo que no se pudo cargar (Explorar, ficha, reservas, negocio, Hoy, personal, ingresos, avisos y perfil). Distingue la falta de conexión de los demás errores y, cuando falta, pregunta al servidor a los 2, 4, 8, 16 y luego cada 30 segundos, y recarga sola al volver. **Registro de errores propio:** la app envía sus errores inesperados al servidor sin datos personales (quita correos, sesiones, identificadores, teléfonos y códigos de reserva; 20 por sesión); el panel los lista en "Errores de la app" (A7). No hace falta una cuenta externa | Base de datos (17), pantalla, accesibilidad, contra el servidor, panel y recorridos | Implementada. Verificado en la nube: 17 de base de datos (444 en total), 21 de pantalla (4 de accesibilidad), 3 contra el servidor, 1 del panel; recorridos de negocio 23/23, cuentas 13/13, sitio 10/10 y panel 8/8. Falta: el emulador |
| 9G | Calificaciones y respuestas de Ayuda (`docs/ANTES-DEL-APK.md`, F7 y F8). **Calificaciones:** al terminar la estadía, el cliente recibe el aviso "¿Qué tal tu estadía?" y califica desde su reserva, de 1 a 5 con un comentario opcional, hasta 14 días después de la salida; "Mis reservas" lo invita mientras puede. Son anónimas. El promedio, con un decimal, aparece desde 3 calificaciones visibles en la tarjeta del hostal, en su ficha y en la ficha del dueño, con los comentarios y el mes. El admin oculta los comentarios ofensivos o con datos personales (A8). Al eliminar la cuenta, sus comentarios se borran. **Respuestas de Ayuda:** "Mis consultas" muestra lo que la cuenta escribió y la respuesta; al resolverse llega el aviso "Respondimos tu consulta" | Base de datos (41), pantalla, accesibilidad, contra el servidor, panel y recorridos | Implementada. Verificado en la nube: 41 de base de datos (485 en total), 21 de pantalla (6 de accesibilidad, en 3 pantallas nuevas), 8 contra el servidor, 1 del panel; recorridos de negocio 23/23, cuentas 13/13, sitio 10/10 y panel 9/9. Falta: el emulador |
| 9H | Preparación del APK (`docs/ANTES-DEL-APK.md`, B3, B4, T2, T3 y T4; guía `docs/FIRMA-ANDROID.md`). **Variante demo:** en Android, toda compilación que no sea `APP_ENV=prod` se instalaba como "Al Paso DEMO" (`pe.alpaso.app.demo`) con ícono propio; se quitó en la 9I por pedido del dueño. **Firma propia** desde `android/key.properties` o 4 secretos de GitHub; la versión de tiendas no compila sin ella. **Número de compilación:** la cantidad de commits, igual para todos los procesadores, y Perfil muestra la versión. **APK:** uno solo para 32 y 64 bits, con librerías comprimidas y código ofuscado, y símbolos guardados 90 días. El registro de errores deja solo lo estable de una pila ofuscada, para juntar los iguales y traducirlos. **Revisión automática** del APK: paquete, nombre, número, firma y permisos (internet, ubicación, cámara y estado de la red). Ficha de "Seguridad de los datos" al día | Pantalla (perfil y registro de errores), automatización con un APK firmado de verdad y prueba de que la versión de tiendas no compila sin firma | Implementada. Verificado en la nube: 5 de pantalla; APK firmado con una llave de prueba en la automatización y revisado (paquete, nombre, número, firma, permisos, 25 MB); la versión de tiendas no compila sin firma; la pila ofuscada se tradujo con `flutter symbolize`; recorridos de cuentas 13/13, negocio 23/23, sitio 10/10 y panel 9/9. Falta: el emulador y la llave del dueño |

## 16. Lo que depende del dueño

| Qué | Cuándo | Costo |
|---|---|---|
| Aprobar este documento y resolver la sección 17 | Ahora | Ninguno |
| Crear el proyecto demo en Supabase y entregar sus llaves como secretos | Etapa 1 | Ninguno |
| Crear el proyecto de Firebase y el acceso con Google | Etapas 1 y 5 | Ninguno |
| Probar en su Android y en su iPhone con la lista de cada etapa | Cada etapa. Por ahora, solo en el emulador de la laptop (decisión del 28/11/2026) | Ninguno |
| Dar al agente local los permisos de `docs/pruebas-locales/PERMISOS-AGENTE-LOCAL.md` | Ahora | Ninguno |
| Conseguir de 3 a 5 hostales para el piloto, con fotos reales | Antes de la etapa 9 | Ninguno |
| Sacar RUC y abrir cuenta en una pasarela | Antes de la etapa 8 | Comisión por venta |
| Definir con un contador cómo se emiten los comprobantes | Antes de cobrar dinero real | Por definir |
| Cuenta de Google Play | Antes de la etapa 9 | US$ 25, una vez |
| Cuenta de desarrollador de Apple | Antes de la etapa 8 | US$ 99 al año |

La Mac del instituto sirve para ver la versión de iPhone en el simulador o en el iPhone del dueño. Ninguna etapa depende de ella: iOS se compila en la nube.

---

## 17. Decisiones abiertas

| # | Decisión | Propuesta de partida |
|---|---|---|
| 1 | ¿"Noche" son 12 horas desde la llegada o un horario fijo? | 12 horas desde la llegada |
| 2 | ¿Se agrega un bloque de 3 horas? | No al inicio; queda configurable |
| 3 | ¿Con cuánta anticipación se puede reservar? | Hasta 7 días |
| 4 | ¿Cuánto se espera al cliente antes de marcar "no llegó"? | 30 minutos, sin reembolso |
| 5 | ¿Desde cuándo corre el tiempo de la estadía? | Desde la hora reservada, no desde la llegada |
| 6 | ¿Hasta cuándo se cancela con reembolso? | Hasta 1 hora antes; 5 minutos de gracia en reservas inmediatas |
| 7 | ¿Cuánto cobra la plataforma y a quién? | Porcentaje descontado al hostal en la liquidación; monto por definir |
| 8 | ¿Cada cuánto se liquida a los hostales? | Semanal, por transferencia registrada en el panel |
| 9 | ¿Se venden licores desde el inicio? | Apagado hasta validar reglas de tiendas y locales |
| 10 | Nombre e identificador de la app (no se cambia tras publicar) | "Al Paso", `pe.alpaso.app`, en todas las versiones. La variante "Al Paso DEMO" de la 9H se quitó por pedido del dueño (9 de diciembre de 2026) |
| 11 | ¿El repositorio queda público o privado? | Privado. Público da automatización gratuita sin límite, pero expone el código |

---

## 18. Requisitos de tiendas y legales

Lista de control para las etapas 6 a 9. Hay que verificar cada punto en su fuente oficial al llegar ese momento y validar lo legal con asesoría.

- Eliminación de cuenta desde la app y desde una página web (lo exigen ambas tiendas).
- Si se ofrece inicio de sesión con Google en iPhone, Apple exige ofrecer también "Iniciar con Apple".
- El pago de servicios físicos como un hospedaje va por pasarela propia, no por el sistema de compras de las tiendas.
- Política de privacidad y términos publicados en una dirección web.
- Clasificación de edad para adultos en ambas tiendas.
- Google Play pide a las cuentas personales nuevas una prueba cerrada con varios participantes durante dos semanas antes de publicar.
- Ley de protección de datos personales del Perú (Ley 29733): aviso de privacidad y tratamiento de datos de ubicación y estadías.
- Libro de reclamaciones virtual, por el Código de Protección y Defensa del Consumidor.
- El registro del huésped y la verificación de su documento al ingresar son responsabilidad del hostal. La app avisa al cliente que lleve su DNI.
- Venta de licores: reglas de edad de las tiendas y normas locales, antes de activarla.
