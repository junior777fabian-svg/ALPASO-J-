# Pruebas locales — Parte 8D: foto de cada extra

**Para:** el agente que trabaja en la laptop del dueño.
**De:** el agente de la nube.

Solo emulador.

## Qué trae esta parte

- En el modo negocio, al **editar un extra** de la carta, hay una sección **Foto** con "Agregar foto". Una vez puesta, se puede **cambiar** (reemplaza la anterior y borra su archivo) o **quitar** (la ✕ sobre la miniatura).
- Al crear un extra nuevo, la sección dice que la foto se agrega después de guardarlo, igual que con los tipos de cuarto.
- El cliente ve la foto pequeña junto a cada extra al **reservar**.
- **Migración nueva:** `20261129110000_product_photos.sql`.

## Qué ya comprobó el agente de la nube

| Comprobación | Resultado |
|---|---|
| `flutter test` | `+195 ~53`, todas aprobadas (4 nuevas) |
| Pruebas de la base | todas aprobadas (6 nuevas: solo el dueño, solo en la carpeta de su hostal, el archivo debe existir) |
| App contra el servidor local | `+54` (1 nueva: sube una foto real, la ve un cliente, se quita y el archivo se borra) |

## Pasos

1. Desde la raíz: `npx supabase migration up` (aplica `20261129110000_product_photos.sql`) y `npm run db:test` (`Result: PASS`).
2. Compila e instala la app contra `10.0.2.2`.
3. **Con la dueña:** modo negocio → tu hostal → toca el extra "Agua mineral" (u otro). En **Foto**, "Agregar foto" → "Elegir de la galería" → una imagen de prueba. Aparece la miniatura y el botón dice "Cambiar foto". Captura `reportes/etapa-8d/01-foto-extra.png`.
4. **Cambiar:** "Cambiar foto" con otra imagen: queda solo la nueva.
5. **Guardar los datos no borra la foto:** cambia el precio, guarda, vuelve a abrir el extra: la foto sigue.
6. **Con la cliente:** reserva en ese hostal: en "Extras", el extra muestra su foto pequeña a la izquierda. Captura `02-carta-con-foto.png`. No hace falta pagar.
7. **Quitar:** con la dueña, abre el extra y toca la ✕ de la foto: vuelve "Agregar foto". Con la cliente, el extra ya no muestra foto.
8. **Extra nuevo:** "Agregar extra": la sección Foto dice "Guarda el extra y vuelve a abrirlo para agregarle una foto."

## Reporte

`reportes/etapa-8d.md`, con una tabla de los pasos y las capturas en `reportes/etapa-8d/`. Súbelo como siempre.
