# Al Paso — Ficha para Google Play y App Store (parte 7F)

**Estado:** borrador para revisión del dueño. Los textos están listos para copiar. Los datos marcados con **[dueño]** dependen de decisiones o trámites suyos.
**Límites:** cada texto está contado y dentro del límite de su tienda. `tools/store-texts.cjs` lo comprueba (`npm run store:check`).

---

## 1. Datos básicos

| Campo | Google Play | App Store |
|---|---|---|
| Nombre | Al Paso | Al Paso |
| Identificador | `pe.alpaso.app` | `pe.alpaso.app` |
| Categoría | Viajes y guías locales | Viajes |
| Idioma | Español (Latinoamérica) | Español (México), el más cercano a Perú que ofrece Apple |
| País | Perú | Perú |
| Precio | Gratis | Gratis |
| Correo de soporte | **[dueño]** un correo de la empresa, no personal | igual |
| Política de privacidad | **[dueño]** dirección web donde se publique `apps/site/privacidad.html` | igual |
| Eliminar cuenta (web) | **[dueño]** dirección web de `apps/site/eliminar-cuenta.html` | — |

## 2. Textos

### Google Play

**Descripción corta** (75 de 80):

> Cuartos por horas en hostales de Lima. Reserva, paga y entra con tu código.

**Descripción completa** (de 4000):

> Al Paso te muestra los hostales y hospedajes de Lima y Callao que tienen un cuarto libre ahora, con su precio y sus fotos.
>
> SIN IR DE PUERTA EN PUERTA
> • Mira en el mapa o en una lista los hostales con cuarto disponible cerca de ti o en el distrito que elijas.
> • Elige cuántas horas: 4, 6, 8, 12 o 24.
> • Filtra por precio, jacuzzi o cochera.
>
> MIRA EL CUARTO ANTES DE IR
> • Fotos de la habitación, del baño y del jacuzzi.
> • El precio que ves es el que pagas: lo calcula el sistema, no el hostal en la puerta.
>
> RESERVA Y ENTRA CON TU CÓDIGO
> • Paga en la app y recibe un código y un QR.
> • Muéstralo en recepción: el cuarto ya está separado para ti.
> • Pide extras, como bebidas o snacks, y encuéntralos en el cuarto.
> • Ves tu código aunque te quedes sin señal.
> • Cancela a tiempo y te devolvemos el dinero.
>
> PARA HOSTALES
> • Registra tu hostal con fotos, tipos de cuarto, precios por horas y tu carta de extras.
> • Recepción en el celular: ingreso con código o QR, salida, limpieza y clientes que llegan sin reserva.
> • Invita a tus recepcionistas y revisa tus ingresos.
>
> Solo para mayores de 18 años. El hostal puede pedirte tu DNI al ingresar.

### App Store

**Subtítulo** (25 de 30): Cuartos por horas en Lima

**Texto promocional** (129 de 170): Encuentra un cuarto libre cerca, míralo por dentro antes de reservar y entra con tu código. Sin llamar ni ir de puerta en puerta.

**Descripción:** la misma de Google Play.

**Palabras clave** (91 de 100): `hostal,hospedaje,cuarto,por horas,reservar,lima,callao,miraflores,descanso,hotel,habitación`

**Novedades de la primera versión:** Primera versión de Al Paso.

### Por qué estos textos

- **No mencionan preservativos ni licores**, aunque la app los permite como extras. Las dos tiendas revisan con más cuidado las apps que destacan productos para adultos, y eso puede demorar o complicar la aprobación. En la app siguen disponibles, con las reglas de edad de siempre.
- **No dicen "motel"** ni nada que la tienda pueda leer como contenido sexual. Al Paso es una app de hospedaje.
- **Dicen "Solo para mayores de 18 años"**, que es la regla de la app.

## 3. Clasificación por edad

| Tienda | Qué responder | Resultado esperado |
|---|---|---|
| Google Play (cuestionario IARC) | Sin violencia, sin contenido sexual, sin lenguaje fuerte. Sí: "la app permite comprar productos físicos" (extras). Sí: "comparte la ubicación del usuario" (solo para buscar cerca). Público objetivo: **18 años o más** | Clasificación baja por contenido; la app se declara solo para adultos en "Público objetivo" |
| App Store | Ningún contenido de las categorías sensibles. En "Restricción de edad" o "Contenido para adultos": **18+**, porque la app exige confirmar la mayoría de edad | 18+ |

**[dueño]** Si la app activa la venta de licores (sección 17, decisión 9), hay que marcarlo en los dos cuestionarios.

## 4. Privacidad: qué datos usa la app

Es la respuesta para "Seguridad de los datos" en Google Play y para "Privacidad de la app" en App Store. Sale de lo que hace el código hoy (`docs/SEGURIDAD.md`).

| Dato | ¿Se recoge? | Para qué | ¿Se comparte? | Obligatorio |
|---|---|---|---|---|
| Nombre | Sí | Cuenta; el hostal lo ve en su reserva | Con el hostal de la reserva | Sí |
| Correo | Sí | Cuenta e inicio de sesión | No | Sí |
| Celular | Sí | Verificar la cuenta antes de la primera reserva | Con el proveedor de mensajes, cuando exista (etapa 8) | Sí, para reservar |
| Ubicación precisa y aproximada | Se usa, **no se guarda** | Buscar hostales cerca. Se envía al servidor solo para esa búsqueda | No | No (se puede elegir un distrito) |
| Historial de compras (reservas y extras) | Sí | Mostrar tus reservas, recepción, devoluciones | Con el hostal de la reserva | Sí, para reservar |
| Datos de pago (tarjeta) | **No** los recoge la app | Los maneja la pasarela de pagos | Con la pasarela, cuando exista (etapa 8) | — |
| Fotos | Solo las del hostal, que sube su dueño | Mostrar el hostal | Públicas en la app | Solo para hostales |
| Identificador de la cuenta | Sí | Funcionamiento de la app | No | Sí |
| Calificaciones y comentarios de la estadía | Sí (parte 9G) | Ayudar a elegir hostal. Se publican sin nombre: la nota, el comentario y el mes | Públicos en la ficha del hostal, **sin nombre** | No |
| Mensajes a Ayuda | Sí | Responder la consulta ("Mis consultas") | No | No |
| Registros de fallos | Sí (parte 9E): el mensaje del error, dónde pasó, el sistema y el número de compilación. La app quita antes correos, sesiones, identificadores, teléfonos y códigos de reserva | Corregir errores | No | Sí (automático) |
| Analítica de uso | **No** | — | — | — |
| Publicidad o rastreo entre apps | **No** | — | — | — |

**Lector de QR:** la recepción lee el QR con ML Kit de Google, que funciona dentro del teléfono. Según Google, ML Kit envía a Google métricas de uso y rendimiento del lector. Antes de llenar el formulario, revisa la guía de Google "ML Kit: Data disclosure for Google Play's Data safety section" y suma lo que diga.

En el formulario de Google Play, las calificaciones van como "Otro contenido generado por el usuario", los mensajes a Ayuda como "Otros mensajes en la app" y los registros de fallos como "Información y rendimiento de la app → Registros de fallos".

Además:

- **Cifrado en tránsito:** sí (https). La app de tiendas no arranca sin https.
- **Eliminar la cuenta:** desde la app (Perfil → Eliminar mi cuenta) y desde la página web. Las reservas pagadas quedan como registro contable, sin datos personales.
- **Respaldo:** la app no se copia al respaldo de Google ni a otro teléfono.

### Permisos de Android

Revisados en la parte 9H. La automatización (`tools/apk-check.sh`) falla si el APK pide otro permiso.

| Permiso | Para qué | Cuándo se pide |
|---|---|---|
| Internet | Hablar con el servidor | No se pide: Android lo da |
| Ubicación aproximada y precisa | Centrar el mapa en tu zona y "Cerca de mí" en Explorar | La primera vez que se abre la app. **Solo con la app abierta**, nunca en segundo plano. Si se niega, el mapa muestra Lima y se puede elegir un distrito; "Usar mi ubicación" lo vuelve a pedir |
| Cámara | Fotos del hostal y de los cuartos (dueños), y leer el QR de la reserva en recepción | Al usar la cámara por primera vez. Los clientes no la necesitan |
| Estado de la red | Lo agrega el lector de QR (ML Kit de Google) para saber si hay conexión | No se pide: Android lo da sin aviso |

En iPhone, los mismos usos se explican en `ios/Runner/Info.plist`, con textos en español para la ubicación, la cámara y las fotos.

## 5. Capturas de pantalla

| Tienda | Tamaño | Cantidad |
|---|---|---|
| Google Play | 1080 × 1920 (vertical) | de 2 a 8; se proponen 6 |
| App Store | 1290 × 2796 (iPhone de 6,7 pulgadas) | de 1 a 10; se proponen 6 |

Las 6 propuestas y su texto (`docs/tiendas/capturas/`):

1. **Explorar con mapa:** "Hostales con cuarto libre, cerca de ti"
2. **Ficha del cuarto con fotos:** "Mira el cuarto antes de ir"
3. **Reservar con extras y total:** "Elige tus horas y tus extras"
4. **Código y QR:** "Entra con tu código, aunque no tengas señal"
5. **Recepción del hostal:** "Para hostales: la recepción en tu celular"
6. **Mis reservas:** "Cancela a tiempo y te devolvemos todo"

**Falta para las capturas finales:**
- **Fotos reales de un hostal del piloto, con su permiso [dueño].** Las capturas no pueden usar fotos de internet ni presentar como real un hostal inventado.
- Tomarlas en el emulador, que muestra el mapa. Desde la nube el mapa no carga.
- La pasarela de pago simulada no sale en ninguna captura: dice "No se cobra dinero real".

## 6. Lista antes de enviar (etapa 9)

- [ ] Cuenta de Google Play (US$ 25) y de Apple Developer (US$ 99 al año) **[dueño]**
- [ ] Dominio con las páginas legales publicadas y revisadas por un abogado **[dueño]**
- [ ] Correo de soporte de la empresa **[dueño]**
- [ ] Conectores reales de pago y SMS (etapa 8). La versión de tiendas no muestra la pasarela simulada
- [ ] Fotos reales del piloto para las capturas **[dueño]**
- [ ] Prueba cerrada de Google Play: 12 o más personas durante 14 días, si la cuenta es personal y nueva (verificar la regla vigente)
- [ ] Ícono de 512 (Google Play) y de 1024 (App Store): ya están en `docs/marca/`
