# Pruebas locales — Parte R1: correcciones de las etapas 2 a 6

**Para:** el agente que trabaja en la laptop del dueño.
**De:** el agente de la nube.

## Qué trae esta parte

Corrige los siete hallazgos de tus reportes de las etapas 2 a 6 (L-002), más lo que pidió el dueño:

| # | Hallazgo | Qué cambió |
|---|---|---|
| 1 | El QR no se veía sin conexión | El detalle de la reserva abre con la copia guardada y un aviso "Sin conexión…". Sin conexión no aparece "Cancelar" |
| 2 | Explorar no se actualizaba | Busca otra vez al deslizar hacia abajo (también con "No hay cuartos libres"), al volver a la pestaña Explorar y al volver a la app |
| 3 | Horas en la zona del teléfono | Todas las horas de la app y del panel son de Lima, aunque el teléfono esté en otra zona |
| 4 | "Cerca de mí" sin respuesta | En Android usa la ubicación del sistema, sin el aviso "Location Accuracy" de Google. Si no la obtiene, dice por qué |
| 5 | Etiqueta "Eliminar mi cuenta para siempre" al borrar un tipo de cuarto | Dice "Eliminar" (también en extras y en el diálogo de confirmación) |
| 6 | Wifi con el ícono de cochera | Cada servicio con su ícono |
| 7 | La cinta "DEMO" tapaba botones | **El dueño pidió quitarla.** Ya no hay franja ni cinta "DEMO" encima de las pantallas, ni en la app ni en el panel. La pasarela de pago y el código del celular siguen rotulados como demo |

Además:

- El panel muestra los estados de las reservas en español ("Terminada", "Esperando pago"…).
- En GitHub, cada commit de `main` tiene su propia corrida de CI; ya no se descarta la anterior (tu observación sobre `ecd5abe`).

## Qué ya comprobó el agente de la nube

| Comprobación | Resultado |
|---|---|
| `flutter analyze` (app y panel) | Sin observaciones |
| `flutter test` (app) | `+122 ~51`, todas aprobadas |
| `flutter test` (panel) | 7 aprobadas |
| App contra el servidor local | 51 aprobadas (incluye el detalle sin conexión) |
| Pruebas de la base (pgTAP) | 314 aprobadas |
| Recorridos en navegador | cuentas 9/9, negocio 23/23, sitio 10/10, panel 7/7 |

No pudo comprobar: el emulador, el GPS real, el modo avión ni un teléfono en otra zona horaria.

## Pasos

Usa las opciones de Kotlin si trabajas desde `P:` (`AGENTE_LOCAL.md`, sección 1).

### 1. Trae, analiza y prueba

```
git switch main
git pull origin main
cd apps/mobile
flutter pub get
flutter analyze
flutter test
```

Esperado: `No issues found!` y `All tests passed!` con `+122 ~51`.

### 2. Con Docker y el servidor local (como en las etapas 4 y 5)

Compila e instala el APK contra `10.0.2.2`, igual que antes, **sin cambiar la zona horaria del emulador (GMT)**.

1. **Sin franja DEMO.** Ninguna pantalla tiene la franja o cinta "DEMO" arriba. Los botones de arriba a la derecha (ver mapa, editar hostal, papelera) quedan libres. Captura: `reportes/parte-r1/01-sin-franja.png`.
2. **Horas de Lima.** Reserva "Ahora" y paga en la pasarela demo (que sí debe decir "PASARELA DEMO"). La llegada de Mis reservas y la de Recepción deben coincidir con la hora de Lima (la del panel), no con la del emulador. Anota las tres horas.
3. **QR sin conexión.** Con la reserva pagada: modo avión → cierra y abre la app → Reservas → toca la reserva. Debe verse el aviso "Sin conexión…", el QR y el código, y no "Cancelar". Captura: `reportes/parte-r1/02-qr-sin-conexion.png`.
4. **Explorar se actualiza.** Con Explorar abierto y "No hay cuartos libres" (por ejemplo, con el hostal ocupado desde Recepción), libera el cuarto y luego desliza hacia abajo en Explorar: el hostal aparece. Repite cambiando a la pestaña Perfil y volviendo a Explorar.
5. **Cerca de mí.** Tócalo. Si Android pide permiso, acepta. No debería salir el aviso de Google "Location Accuracy". Anota qué pasa: si la búsqueda cambia a "cerca de ti" o qué mensaje sale. Después, en Ajustes del emulador, quita el permiso de ubicación a Al Paso y vuelve a tocarlo: debe explicar que falta el permiso.
6. **Etiquetas e íconos.** En la ficha del hostal, Wifi con su ícono de wifi. En "Editar tipo de cuarto", la papelera se llama "Eliminar" (no la pulses).
7. **Panel.** En Reservas, busca el código: el estado sale en español y la hora dice "(hora de Lima)". Ya no hay franja DEMO arriba.

### 3. Reporte

`reportes/parte-r1.md`, con una tabla de los pasos (pasó / falló / no se pudo) y las horas del paso 2. Súbelo como siempre.
