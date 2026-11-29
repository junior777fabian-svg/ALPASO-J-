# Pruebas locales — Parte 8E: reglas del hostal y filtro de Wifi

**Para:** el agente que trabaja en la laptop del dueño.
**De:** el agente de la nube.

Solo emulador.

## Qué trae esta parte

- **Reglas del hostal:** campo nuevo en el formulario del hostal (modo negocio → tu hostal → Editar datos), debajo de la descripción, hasta 600 caracteres. El cliente las ve en la ficha del hostal, en un recuadro "Reglas del hostal". Si están vacías, el recuadro no aparece.
- **Filtro de Wifi** en Explorar → Filtros, junto a Jacuzzi y Cochera. Lo aplica el servidor.
- **Migración nueva:** `20261129120000_rules_wifi.sql`.

## Qué ya comprobó el agente de la nube

| Comprobación | Resultado |
|---|---|
| `flutter test` | `+198 ~55`, todas aprobadas (4 nuevas) |
| Pruebas de la base | todas aprobadas (6 nuevas) |
| App contra el servidor local | `+55` (1 nueva) |
| Recorrido de negocio en navegador | 23 de 23 |
| `npm run db:perf` | dentro del límite |

## Pasos

1. Desde la raíz: `npx supabase migration up` (aplica `20261129120000_rules_wifi.sql`) y `npm run db:test` (`Result: PASS`).
2. Compila e instala la app contra `10.0.2.2`.
3. **Con la dueña:** modo negocio → tu hostal → Editar datos. En "Reglas del hostal" escribe `Solo mayores de 18. Lleva tu DNI. No se permiten mascotas.` y guarda. Vuelve a abrir Editar datos: el texto sigue.
4. **Con la cliente (o sin sesión):** Explorar → tu hostal: debajo de la descripción aparece el recuadro "Reglas del hostal" con ese texto. Captura `reportes/etapa-8e/01-reglas.png`.
5. **Filtro de Wifi:** Explorar → Filtros → activa **Wifi** → Aplicar.
   - Si tu hostal **no** tiene Wifi marcado, desaparece de la lista ("No hay cuartos libres" si es el único).
   - Con la dueña, marca Wifi en Editar datos y guarda. Con la cliente, desliza hacia abajo en Explorar: el hostal vuelve a aparecer con el filtro puesto. El botón dice "Filtros (1)". Captura `02-filtro-wifi.png`.
   - "Limpiar" quita el filtro.

## Reporte

`reportes/etapa-8e.md`, con una tabla de los pasos y las capturas en `reportes/etapa-8e/`. Súbelo como siempre.
