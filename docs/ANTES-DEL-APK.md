# Al Paso — Qué falta antes de sacar el APK

**Estado:** propuesto (9 de diciembre de 2026). Implementadas en la nube: 9B (F1), 9C (F2 y F3), 9D (F6), 9E (F5, F9 y T1), 9G (F7 y F8) y 9H (B3, B4, T2, T3 y T4), con su detalle en la sección 15 de `docs/ESTRUCTURA.md`. El resto sigue propuesto.

Este estudio compara lo que ya tiene la app con lo que una app de reservas por horas necesita para que un cliente y un hostal la usen de verdad. Se revisó el código de la app, el servidor, la configuración de Android, la automatización y los reportes del agente local.

---

## 1. Lo que ya está completo

| Área | Qué hay |
|---|---|
| Cliente | Bienvenida y mayoría de edad, registro e ingreso con correo, verificación de celular (demo), mapa con hostales y precio, lista, filtros, ficha del hostal y del cuarto con fotos, reserva con extras, pago demo, código y QR (también sin conexión), cómo llegar, cancelación con reembolso, avisos dentro de la app, ayuda, documentos legales, eliminar cuenta |
| Negocio | Registro del hostal con mapa y fotos, tipos de cuarto, unidades, tarifas, carta de extras con foto, tablero "Hoy" (ingreso con QR o código, salida, limpieza, cliente directo, extras), reservas, personal, ingresos |
| Panel admin | Aprobar hostales, cuentas, reservas y reembolsos, liquidaciones, incidencias, configuración |
| Servidor | Precio y disponibilidad en la base, sin doble reserva, estados, retenciones, tareas automáticas, producción que no acepta conectores demo |
| Calidad | 223 pruebas de pantalla, 55 contra el servidor, 366 de base de datos, recorridos en navegador, accesibilidad y diseño nuevo (9A) |

---

## 2. Lo que bloquea un APK útil

Sin estos puntos, un APK solo funcionaría en el emulador de la laptop.

| # | Qué falta | Por qué bloquea | Quién |
|---|---|---|---|
| B1 | **Servidor demo en la nube** (`docs/ENTORNO-DEMO.md`, unos 15 minutos, gratis) | El APK necesita un servidor al que llegar desde un teléfono real. Hoy la automatización salta "Servidor demo" y "APK demo" porque falta esta configuración | Dueño |
| B2 | **Comprobar en el emulador las partes 7E a 9A** | El último reporte local es del 28 de noviembre. Hay 11 partes implementadas que nadie ha visto en un Android: 7E, 7F, 8A a 8H y 9A | Agente local |
| B3 | **Firma propia del APK** | La versión "release" se firmaba con la llave de depuración. Con esa firma, cada APK nuevo obliga a desinstalar el anterior y Google Play no la acepta. **9H (implementada):** la app y la automatización usan la llave del proyecto si existe, y la versión de tiendas no compila sin ella. Guía para crear la llave: `docs/FIRMA-ANDROID.md` | Dueño: crear la llave y sus 4 secretos |
| B4 | **Número de versión automático** | La app decía `0.1.0+1` desde el inicio. Android no instala encima un APK con el mismo número. **9H (implementada):** el número de compilación es la cantidad de commits de `main`, y Perfil muestra la versión | Nube |

---

## 3. Funciones que le faltan a la app

Ordenadas por importancia para un piloto con hostales reales.

### Imprescindibles

| # | Función | Por qué | Parte propuesta |
|---|---|---|---|
| F1 | **Recuperar contraseña** ("¿Olvidaste tu contraseña?") y cambiarla desde el perfil | Hoy quien olvida su contraseña pierde la cuenta. Es lo primero que pide cualquier usuario real | 9B (implementada) |
| F2 | **Pausar el hostal** ("No recibo reservas ahora") desde el modo negocio, y volver a abrir | Si el hostal se llena con clientes que llegan caminando, cierra por un problema o el recepcionista no está, necesita dejar de aparecer en un segundo. Hoy solo puede bloquear cuarto por cuarto | 9C (implementada) |
| F3 | **Teléfono de recepción** del hostal y botón "Llamar" en la reserva confirmada | El cliente que no encuentra la entrada o llega tarde no tiene cómo avisar. Solo se muestra a quien tiene una reserva pagada, por discreción | 9C (implementada) |
| F4 | **Aviso al hostal con la app cerrada** (push en Android con Firebase, gratis) | Hoy el hostal solo se entera de una reserva nueva si tiene la app abierta. Para operar de verdad es lo más importante del modo negocio | 9F, cuando el dueño cree el proyecto de Firebase |
| F5 | **Aviso de versión nueva obligatoria** | Con APK sueltos, un probador puede quedarse con una versión vieja que ya no entiende al servidor. El servidor guarda la versión mínima y la app pide actualizar | 9E (implementada) |

### Muy recomendables

| # | Función | Por qué | Parte propuesta |
|---|---|---|---|
| F6 | **Agregar horas** a una estadía en curso | Es propio del negocio por horas: el cliente quiere quedarse 2 horas más sin salir. El servidor revisa que el cuarto siga libre y cobra la diferencia por el conector (demo por ahora) | 9D (implementada) |
| F7 | **Calificación después de la estadía** (1 a 5 y comentario opcional) y promedio en la tarjeta del hostal | Da confianza para elegir y premia a los hostales limpios. Solo puede calificar quien completó una estadía; el admin puede ocultar comentarios ofensivos | 9G (implementada) |
| F8 | **Respuestas de Ayuda dentro de la app** | Hoy el cliente envía su mensaje y el admin escribe la solución en el panel, pero el cliente nunca la ve ni recibe aviso. Con "Mis consultas" y un aviso al resolverse, todo queda en la app | 9G (implementada) |
| F9 | **Pantalla "Sin conexión"** común y reintento automático | Hoy cada pantalla muestra su propio error. En Lima los datos móviles se cortan a menudo | 9E (implementada) |

### Para después del piloto

| # | Función | Nota |
|---|---|---|
| F10 | Guardar hostales favoritos | Útil, no urgente |
| F11 | Inicio de sesión con Google | Lo pide la sección 5 (C1). Necesita el proyecto de Firebase o de Google Cloud del dueño. En iPhone obliga a ofrecer también "Iniciar con Apple" |
| F12 | Comprobante de pago (boleta) | Requiere RUC y definir con un contador cómo se emite. Mientras tanto, la reserva muestra el detalle de lo pagado |
| F13 | Reportes de ingresos por semana o por mes para el dueño | La pantalla de ingresos actual alcanza para el piloto |

---

## 4. Calidad y preparación técnica

| # | Qué | Parte propuesta |
|---|---|---|
| T1 | Registro de errores. Sin él, un error en el teléfono de un probador no llega a nadie. Se hizo un registro propio en el servidor, sin cuenta externa: los errores llegan sin datos personales al panel ("Errores de la app"). Sentry queda como opción si hace falta más detalle | 9E (implementada) |
| T2 | Variante "Al Paso DEMO" con nombre e ícono propios, para que conviva en el teléfono con la versión de tiendas: `pe.alpaso.app.demo`, con rótulo naranja "DEMO" en el ícono. En Android se elige sola según `APP_ENV`; en iPhone falta, y necesita una Mac | 9H (implementada en Android) |
| T3 | APK más liviano y código ofuscado. Se decidió **un solo APK** para 32 y 64 bits, sin la variante de emuladores, con librerías comprimidas y código ofuscado. Así nadie tiene que elegir qué archivo bajar. Google Play arma después un paquete por teléfono. El registro de errores (9E) quita de la pila lo que cambia en cada apertura, para que se pueda traducir con los símbolos de esa compilación | 9H (implementada) |
| T4 | Revisar los permisos y la ficha de "Seguridad de los datos" de Google Play. La automatización falla si el APK pide un permiso fuera de la lista (internet, ubicación, cámara y estado de la red). La ficha incluye el registro de errores, las calificaciones, las consultas de Ayuda y las métricas que el lector de QR de Google envía a Google | 9H (implementada) |
| T5 | Probar en un teléfono chico y uno grande de verdad, con datos móviles lentos | Agente local |

---

## 5. Lo que depende del dueño

| Qué | Para qué | Costo |
|---|---|---|
| Configurar el servidor demo (`docs/ENTORNO-DEMO.md`) | B1: que el APK funcione fuera de la laptop | Ninguno |
| Ponerse al día con el agente local: enviarle `TRASPASO.md` y "trae los cambios" | B2 | Ninguno |
| Crear la llave de firma con `docs/FIRMA-ANDROID.md` (unos 10 minutos) | B3 | Ninguno |
| Crear el proyecto de Firebase, con dos apps de Android: `pe.alpaso.app` (tiendas) y `pe.alpaso.app.demo` (demo, desde la parte 9H) | F4 (push) y F11 (Google) | Ninguno |
| Cuenta gratuita de Sentry (opcional: la 9E ya trae un registro propio) | T1 | Ninguno |
| De 3 a 5 hostales piloto con fotos reales | Probar con clientes reales | Ninguno |
| Revisión legal de los borradores de términos, privacidad y reclamaciones | Antes de cualquier cliente real | Por definir |
| RUC, pasarela y contador | Cobrar dinero real y emitir comprobantes | Comisión por venta |

---

## 6. Orden propuesto

1. **9B** Recuperar y cambiar contraseña.
2. **9C** Pausar el hostal y teléfono de recepción con "Llamar".
3. **9D** Agregar horas a la estadía.
4. **9E** Versión mínima, pantalla sin conexión y conector de errores.
5. **9G** Calificaciones y respuestas de Ayuda.
6. **9H** Preparación del APK: firma, versión, variante DEMO, tamaño y permisos.
7. **9F** Push en Android, en cuanto exista el proyecto de Firebase.

Las partes 9B a 9H ya están implementadas en la nube. Cuando el dueño resuelva B1 (servidor demo) y B3 (crear la llave), y el agente local termine B2 (pruebas en el emulador), el APK sirve para una prueba cerrada con hostales y clientes reales, todavía con pagos demo.
