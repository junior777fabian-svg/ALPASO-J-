# Pruebas locales — Parte 9C: pausar reservas y teléfono de recepción

**Para:** el agente que trabaja en la laptop del dueño.
**De:** el agente de la nube.

Solo emulador. Antes de esta parte, un hostal lleno o cerrado solo podía bloquear cuarto por cuarto, y el cliente que no encontraba la entrada no tenía cómo avisar. Ahora el hostal pausa las reservas con un toque, y el cliente con una reserva pagada puede llamar a recepción.

## Qué trae esta parte

1. **Pausar reservas.** Hay una tarjeta nueva en la ficha del hostal publicado (modo negocio) y en **Hoy** (Recepción). La pueden usar el dueño y los recepcionistas.
   - "Pausar reservas" ofrece tres opciones: por 1 hora, por 3 horas o hasta volver a abrir.
   - Durante la pausa, el hostal no aparece en la búsqueda, su ficha sale sin cuartos libres y **el servidor rechaza cotizar o reservar**, aunque alguien llegue con un enlace.
   - Las reservas ya pagadas no cambian.
   - Una pausa con hora termina sola. "Volver a recibir reservas" la termina antes.
   - La ficha pública de un hostal en pausa muestra el aviso "Este hostal no recibe reservas por ahora".
2. **Teléfono de recepción.** Es un campo opcional en "Editar datos" del hostal, y solo el dueño puede cambiarlo.
   - Acepta un celular de 9 dígitos o un fijo de Lima, por ejemplo `(01) 234 5678`, y el servidor lo guarda como `+51…`.
   - Si se deja en blanco, se quita.
3. **"Llamar a recepción"** aparece en el detalle de la reserva, solo mientras está pagada o en curso. Si el número es un celular, también aparece **WhatsApp**.
   - Quien no tiene una reserva pagada en ese hostal no puede leer el número: lo impide la base de datos, no la app. Los números están en una tabla aparte (`lodging_contacts`), porque la de hostales la puede leer cualquiera.

## Qué ya comprobó el agente de la nube

| Comprobación | Resultado |
|---|---|
| Base de datos | 20 archivos de pgTAP, todos aprobados. El nuevo, `20_pause_phone_test.sql`, tiene 23 pruebas: la pausa saca al hostal de la búsqueda y de la oferta, bloquea cotizar y reservar, la pausa vencida no cuenta, quién puede pausar, formatos de teléfono y quién puede leerlo |
| `flutter analyze` | Sin problemas |
| `flutter test` | `+252 ~63`, todas aprobadas. 18 nuevas: reglas del teléfono, pausar y volver a abrir desde la ficha y desde Hoy, error del servidor, guardar el teléfono, número inválido, botones de llamar y WhatsApp, aviso en la ficha pública y mensaje al reservar en un hostal en pausa. La accesibilidad ahora revisa la tarjeta de pausa y el botón de llamar |
| Contra el servidor local | `+63`. 4 nuevas: en pausa no aparece, no cotiza y no se reserva; pausa sin hora; minutos fuera de rango y cuenta ajena; el teléfono solo lo ve quien pagó y deja de verlo al cancelar |
| Recorridos en navegador | Negocio 23/23, cuentas 13/13, sitio 10/10 y panel 7/7 |

## Pasos

1. Trae los cambios y aplica la migración nueva (`20261209090000_pause_and_phone.sql`):

   ```
   npx supabase migration up --local
   ```

   Esperado: aplica una migración sin errores. Si prefieres empezar de cero, usa `npx supabase db reset`.

2. Compila e instala la app contra `10.0.2.2`. Usa una cuenta dueña con un hostal publicado (apruébalo con `npm run admin:review -- aprobar <id>` o desde el panel, como en partes anteriores) y otra cuenta cliente.

3. **Teléfono:** en modo negocio abre el hostal, toca "Editar datos" y escribe `12345` en "Teléfono de recepción". Toca guardar.
   - Esperado: "Escribe un celular de 9 dígitos o un fijo de Lima." y no se guarda.
   - Cambia a `987654321` y guarda. Esperado: la ficha muestra "987 654 321" con el rótulo "Teléfono de recepción".
   - Captura `reportes/etapa-9c/01-telefono.png`.

4. **Pausar desde la ficha:** en la misma ficha aparece la tarjeta "Recibiendo reservas". Toca "Pausar reservas" y luego "Por 1 hora".
   - Esperado: "Reservas en pausa hasta las HH:MM", una hora después de ahora.
   - Captura `02-pausa.png`.

5. **El cliente no lo encuentra:** con la cuenta cliente, en modo cliente, busca cerca del hostal. Esperado: no aparece en el mapa ni en la lista.
   - Si tienes el enlace o la ficha abierta, esperado: el aviso "Este hostal no recibe reservas por ahora" y ningún cuarto para reservar.
   - Captura `03-ficha-en-pausa.png`.

6. **Volver a abrir:** con la cuenta dueña, en **Hoy**, toca "Volver a recibir reservas". Esperado: "Recibiendo reservas", y el hostal vuelve a aparecer en la búsqueda del cliente.

7. **Pausa hasta volver a abrir:** en **Hoy**, pausa con "Hasta que vuelva a abrir". Esperado: "Reservas en pausa", sin hora. Vuelve a abrir.

8. **Llamar a recepción:** con la cuenta cliente, reserva y paga en la pasarela demo. Abre la reserva.
   - Esperado: "Llamar a recepción" con "987 654 321" y un botón "WhatsApp".
   - Toca "Llamar a recepción". Esperado: se abre el marcador del teléfono con el número. No llames.
   - Captura `04-llamar.png`.

9. **Sin pagar no se ve:** empieza otra reserva y no la pagues. Esperado: en su detalle no aparece "Llamar a recepción". Cancélala.

10. **Fijo sin WhatsApp:** con la cuenta dueña, cambia el teléfono a `(01) 234 5678`. Con la cuenta cliente, vuelve a Mis reservas y abre la reserva pagada otra vez. Esperado: "(01) 234 5678" y sin botón de WhatsApp.

11. **Letra grande:** con la letra del sistema al máximo, revisa la tarjeta de pausa, la hoja de opciones y el detalle de la reserva. Anota cualquier texto cortado.

## Reporte

`reportes/etapa-9c.md`, con una tabla de los pasos y las capturas en `reportes/etapa-9c/`. Súbelo como siempre.
