# Pruebas locales — Parte 8F: bienvenida y confirmación de edad

**Para:** el agente que trabaja en la laptop del dueño.
**De:** el agente de la nube.

Solo emulador.

## Qué trae esta parte

- **Pantalla de bienvenida** la primera vez que se abre la app en un teléfono: el ícono de la cama, "Al Paso · Cuartos por horas en hostales de Lima", tres líneas sobre qué hace la app y "Al Paso es solo para personas de 18 años o más".
- **"Tengo 18 años o más"** entra a Explorar y no vuelve a preguntar en ese teléfono.
- **"Soy menor de edad"** muestra "Lo sentimos: Al Paso es solo para mayores de edad." y no deja seguir.
- Sin confirmar, ninguna pantalla se abre: todo lleva a la bienvenida.
- La confirmación de edad de la **cuenta** (en Perfil) sigue igual: hace falta para reservar.
- `flutter test integration_test` ahora **empieza por la bienvenida** y la acepta.

## Qué ya comprobó el agente de la nube

| Comprobación | Resultado |
|---|---|
| `flutter test` | `+205 ~55`, todas aprobadas (5 nuevas de bienvenida y accesibilidad) |
| Recorridos en navegador | cuentas 10 de 10 (el primer paso es la bienvenida), negocio 23 de 23 |

## Pasos

1. Compila e instala la app (puede ser el APK demo o contra `10.0.2.2`).
   - **Si la app ya estaba instalada**, la bienvenida aparece igual una vez, porque el teléfono todavía no la tiene guardada.
2. Ábrela: aparece la bienvenida. Captura `reportes/etapa-8f/01-bienvenida.png`.
3. Toca **"Soy menor de edad"**: aparece el aviso rojo y no hay botón para seguir. Captura `02-menor.png`.
4. Cierra la app por completo (`adb shell am force-stop pe.alpaso.app.demo`) y ábrela otra vez: vuelve la bienvenida con los dos botones (decir que eres menor no se guarda).
5. Toca **"Tengo 18 años o más"**: abre Explorar.
6. Cierra la app por completo y ábrela: ahora abre directo en Explorar.
7. **Borrar los datos de la app** (`adb shell pm clear pe.alpaso.app.demo`) y abrirla: vuelve la bienvenida.
8. **Letra grande** (al 200 %): la bienvenida se lee completa y se puede desplazar hasta los botones. Deja la letra como estaba.
9. Recorrido en el emulador:

   ```
   cd apps/mobile
   flutter test integration_test -d <id-del-emulador>
   ```

   Esperado: `All tests passed!`. El primer recorrido acepta la bienvenida antes de recorrer las pestañas. Recuerda `GRADLE_OPTS` si trabajas desde `P:`.

## Reporte

`reportes/etapa-8f.md`, con una tabla de los pasos y las capturas en `reportes/etapa-8f/`. Súbelo como siempre.
