# Pruebas locales — Parte 9A: diseño visual nuevo

**Para:** el agente que trabaja en la laptop del dueño.
**De:** el agente de la nube.

Solo emulador. Pedido del dueño: "mejora el aspecto visual, un tipo de letra adecuado, el diseño, los movimientos y todo completo, que se vea algo novedoso".

## Qué trae esta parte

**Letras.** Dos letras nuevas, dentro de la app (no se descargan):

- **Bricolage Grotesque** en títulos, precios y códigos: tiene carácter y se reconoce de lejos.
- **Plus Jakarta Sans** en el resto: muy legible en tamaños chicos, con todos los acentos y la ñ.

Las dos tienen licencia libre; se ven en Perfil → **Licencias de código abierto**.

**Diseño.**

- Botones principales con **degradado dorado**.
- Tarjetas con esquinas más redondas y borde fino.
- Campos de texto rellenos con borde dorado al escribir.
- Chips de horas en forma de píldora: la elegida va en oro.
- Barra inferior más alta.
- Hojas y diálogos redondeados.
- Los estados de una reserva con color:
  - dorado: confirmada;
  - verde: en curso;
  - gris: terminada;
  - rojo: cancelada, vencida o no llegó.

**Movimiento.** Todo es corto y termina solo. Con "Quitar animaciones" de Android, nada se mueve.

- Las páginas entran deslizándose (como Android 15).
- Las tarjetas de las listas aparecen una tras otra.
- Los botones y tarjetas se hunden un poco al tocarlos.
- Mientras algo carga se ven **tarjetas vacías con brillo**, no un círculo girando.
- En el mapa:
  - los **pines caen con un rebote** y el elegido crece;
  - el **punto azul suelta ondas** 3 veces y se queda quieto;
  - el número de hostales del panel cambia deslizándose.

**Lo novedoso.**

- **Bienvenida:** la cama dorada del ícono **se dibuja sola**, trazo a trazo, como un letrero de neón.
- **Tu reserva es un pase:**
  - arriba, el hostal y su estado;
  - una línea troquelada con dos muescas;
  - abajo, el QR, que aparece como un sello, y el código, cuyas letras llegan separadas y se juntan.
- **Mis reservas:** cada reserva es un pase. La confirmada lleva borde dorado.
- **Pago:** el monto en una tarjeta oscura con brillo dorado. El rótulo "PASARELA DEMO" sigue igual.
- **Perfil:** cabecera con tus iniciales en un círculo dorado, tu nombre y tu correo.
- **Ficha del hostal:** las fotos se funden con el fondo, con puntos que indican cuál ves, y el título es más grande.
- **Ficha del cuarto:** la tarifa de tu búsqueda se resalta en oro.

**Otros cambios.**

- Los avisos (la franja de abajo) se cierran al cambiar de pestaña.
- En Recepción queda espacio abajo para que el aviso no tape el último cuarto.

## Qué ya comprobó el agente de la nube

| Comprobación | Resultado |
|---|---|
| `flutter analyze` | Sin problemas |
| `flutter test` | `+223 ~55`, todas aprobadas. Hay 9 nuevas del sistema de diseño: letras, licencias, que nada quede animándose para siempre y "reducir movimiento" |
| Accesibilidad | Contraste y letra al 200 % en las 16 pantallas, aprobado |
| Contra el servidor local | `+55` |
| Recorridos en navegador | Cuentas 10/10, negocio 23/23, sitio 10/10, panel 7/7 |
| Recorrido completo de la app | 26 de 26 pasos |

En la nube el navegador no muestra la velocidad real de las animaciones. **Lo importante es cómo se siente en el emulador.**

## Pasos

Compila e instala la app contra `10.0.2.2`, con un hostal publicado con cuartos libres.

1. **Bienvenida:** borra los datos de la app (`adb shell pm clear pe.alpaso.app.demo`) y ábrela. Esperado: la cama dorada se dibuja sola, aparecen el título "Al Paso" y los 3 puntos uno tras otro. Captura `reportes/etapa-9a/01-bienvenida.png`. Anota si la animación se ve fluida.
2. **Letras:** en Explorar y en la ficha de un hostal, anota si los títulos, precios y textos se leen bien, y si alguno se corta.
3. **Mapa:** al abrir, los pines caen con un rebote y el punto azul suelta ondas 3 veces. Toca un pin: crece y sube la tarjeta del hostal. Captura `02-mapa.png`.
4. **Lista:** con el ícono de lista, las tarjetas entran una tras otra. Cada una tiene foto o cama, nombre, precio en oro y etiquetas (Jacuzzi, Cochera, Wifi). Captura `03-lista.png`.
5. **Reservar y pagar:** reserva un cuarto con un extra y aprueba el pago demo. Esperado: el total en oro grande; el pago en una tarjeta oscura con borde dorado; al confirmar, **el pase** con el QR que aparece como un sello y el código que se junta. Capturas `04-pago.png` y `05-pase.png`.
6. **Mis reservas:** la reserva aparece como un pase con borde dorado y su estado en dorado. Captura `06-mis-reservas.png`.
7. **Perfil:** con sesión, cabecera con tus iniciales. Toca "Licencias de código abierto": aparecen Bricolage Grotesque y Plus Jakarta Sans. Captura `07-perfil.png`.
8. **Cargas:** con la red del emulador lenta (o al abrir Explorar), anota si ves las tarjetas vacías con brillo.
9. **Reducir movimiento:** en el emulador, Ajustes → Accesibilidad → **Quitar animaciones**. Abre la app: todo aparece sin moverse, y todo funciona igual. Al terminar, vuelve a activarlas.
10. **Letra grande:** con la letra del sistema al máximo, revisa Explorar, el pase y el pago. Anota cualquier texto cortado o encimado.
11. **Fluidez:** anota si algo se traba al desplazar las listas o el mapa.

## Reporte

`reportes/etapa-9a.md`, con una tabla de los pasos y las capturas en `reportes/etapa-9a/`. Agrega tu opinión sobre cómo se ve: el dueño la va a leer. Súbelo como siempre.
