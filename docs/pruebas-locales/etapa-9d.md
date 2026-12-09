# Pruebas locales — Parte 9D: agregar horas a la estadía

**Para:** el agente que trabaja en la laptop del dueño.
**De:** el agente de la nube.

Solo emulador. Antes de esta parte, un cliente que quería quedarse más tiempo tenía que arreglarlo en recepción, sin pasar por la app. Ahora, durante la estadía, pide más horas desde su reserva y paga solo la diferencia.

## Qué trae esta parte

1. **"Agregar horas"** aparece en el detalle de la reserva solo mientras el cliente está en el cuarto (después del ingreso con el código y antes de la hora de salida).
   - Abre una hoja con los bloques más largos que vende su tipo de cuarto. Por ejemplo, con una reserva de 4 horas: "+2 horas · sales a las HH:MM" y "+8 horas · sales a las HH:MM".
   - El precio de cada opción es la **diferencia** entre la tarifa del bloque nuevo y lo que ya pagó por el cuarto. Ejemplo: 4 h a S/ 40.00 y 6 h a S/ 55.00 dan "+S/ 15.00".
   - Si el mismo cuarto ya está reservado después, la opción sale apagada con "El cuarto ya está reservado en ese horario".
2. **El pago** usa la pasarela demo, con el título "Pagar horas extra". Mientras se paga, el tiempo extra queda apartado unos minutos, igual que una reserva nueva.
3. **Al pagar:**
   - La reserva cambia su bloque, su hora de salida y su total, y muestra la línea "Horas agregadas: de 4 h a 6 h".
   - El cliente recibe el aviso "Agregaste horas" y el hostal "Horas agregadas".
   - El cobro entra en los ingresos del hostal y en su liquidación.
4. **Lo decide el servidor, no la app:** el precio, si el cuarto está libre, si la estadía sigue en curso y si el hostal está en pausa. Si el pago llega tarde, se devuelve completo.
5. **La salida automática** espera mientras haya un pago de horas en curso. Si recepción marca la salida, el pedido de horas pendiente se cancela.
6. **Letra grande:** se corrigieron tres desbordes que aparecían con la letra al 200 %:
   - El detalle de la reserva: el total del pase y las líneas con monto (extras, total, reembolso), que ahora bajan el monto a la línea siguiente.
   - La hoja de pausa de la parte 9C.
   - La hoja nueva de horas.

## Qué ya comprobó el agente de la nube

| Comprobación | Resultado |
|---|---|
| Base de datos | 21 archivos de pgTAP con 427 pruebas, todas aprobadas. El nuevo, `21_extend_stay_test.sql`, tiene 38: opciones y precios, errores, retención del tiempo, pedido repetido, pago, cambio de la reserva, avisos, ventas, pago tardío con reembolso, salida automática y salida en recepción. `db:lint` sin errores |
| `flutter analyze` | Sin problemas |
| `flutter test` | `+262 ~69`, todas aprobadas. 8 nuevas: el flujo completo (+2 h, S/ 12.00, total S/ 57.00), sin botón antes del ingreso y sin conexión, sin bloques más largos, hostal en pausa, horario ocupado, pago vencido y la hoja de pausa con letra grande. La accesibilidad ahora revisa la hoja de horas |
| Contra el servidor local | `+69`. 6 nuevas: antes del ingreso no hay opciones, otra cuenta no las ve, pagar solo la diferencia y mover la salida, ventas del hostal con las horas, horario ocupado por otra reserva y después de la salida |
| Recorridos en navegador | Negocio 23/23, cuentas 13/13, sitio 10/10 y panel 7/7 |

## Pasos

1. Trae los cambios y aplica la migración nueva (`20261209100000_extend_stay.sql`):

   ```
   npx supabase migration up --local
   ```

   Esperado: aplica una migración sin errores. Si prefieres empezar de cero, usa `npx supabase db reset`.

2. Compila e instala la app contra `10.0.2.2`. Necesitas una cuenta dueña con un hostal publicado y dos cuentas cliente (Ana y Beto), como en partes anteriores.

3. **Precios:** con la cuenta dueña, en modo negocio, edita un tipo de cuarto que tenga **un solo cuarto** y ponle tarifas de **4 h a S/ 40**, **6 h a S/ 55** y **12 h a S/ 90**. Guarda.

4. **Reserva e ingreso:** con la cuenta de Ana, reserva ese tipo de cuarto por **4 horas** con la llegada más próxima y paga en la pasarela demo. Con la cuenta dueña, en **Hoy**, haz el ingreso con el código de Ana.

5. **Ver las opciones:** con la cuenta de Ana, abre la reserva.
   - Esperado: el botón **"Agregar horas"**.
   - Tócalo. Esperado: la hoja "Agregar horas" con "+2 horas · sales a las HH:MM" y "+S/ 15.00", y "+8 horas · sales a las HH:MM" y "+S/ 50.00". La hora de salida de cada opción es la llegada más 6 y más 12 horas.
   - Captura `reportes/etapa-9d/01-opciones.png`.

6. **Pagar las horas:** toca "+2 horas".
   - Esperado: la pasarela demo con el título "Pagar horas extra" y S/ 15.00. Aprueba el pago.
   - Al volver a la reserva, esperado:
     - La nueva hora de salida.
     - La línea "Horas agregadas: de 4 h a 6 h".
     - El total en S/ 55.00.
   - Captura `02-pagado.png`.

7. **Avisos:** con la cuenta de Ana, abre la campana. Esperado: "Agregaste horas". Con la cuenta dueña, esperado: "Horas agregadas", con el nombre del cuarto. Captura `03-avisos.png`.

8. **Ingresos:** con la cuenta dueña, abre los ingresos del hostal. Esperado: la reserva de Ana suma S/ 55.00 en ventas por liquidar.

9. **Horario ocupado:** con la cuenta de Beto, reserva el mismo tipo de cuarto por 4 horas con la llegada **una hora después** de la nueva salida de Ana, y paga.
   - Con la cuenta de Ana, toca otra vez "Agregar horas". Esperado: "+6 horas" sale apagada con "El cuarto ya está reservado en ese horario" y no se puede tocar.
   - Captura `04-ocupado.png`.

10. **Hostal en pausa:** con la cuenta dueña, en **Hoy**, pausa las reservas por 1 hora.
    - Con la cuenta de Ana, toca "Agregar horas". Esperado: "El hostal no está recibiendo reservas ahora. Consulta en recepción."
    - Vuelve a abrir las reservas.

11. **Salida:** con la cuenta dueña, marca la salida de Ana en **Hoy**. Con la cuenta de Ana, vuelve a abrir la reserva. Esperado: ya no aparece "Agregar horas".

12. **Letra grande:** con la letra del sistema al máximo, repite el paso 5 hasta abrir la hoja de horas. Revisa también el detalle de la reserva y la hoja de pausa de **Hoy**. Anota cualquier texto cortado o encimado.

## Reporte

`reportes/etapa-9d.md`, con una tabla de los pasos y las capturas en `reportes/etapa-9d/`. Súbelo como siempre.
