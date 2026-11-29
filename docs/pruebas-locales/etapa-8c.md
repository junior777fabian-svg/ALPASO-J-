# Pruebas locales — Parte 8C: documentos legales en la app

**Para:** el agente que trabaja en la laptop del dueño.
**De:** el agente de la nube.

Solo emulador.

## Qué trae esta parte

- En **Perfil**, con sesión o sin ella, tres enlaces: **Términos y condiciones**, **Política de privacidad** y **Libro de Reclamaciones**. Abren las páginas de `apps/site` en el navegador del teléfono.
- En **Ayuda**, un enlace: "¿Un reclamo formal? Libro de Reclamaciones".
- Ajuste nuevo de la app, **`SITE_URL`**: la dirección de esas páginas. En la versión de tiendas es obligatorio y con https (las tiendas exigen poder abrir la política de privacidad desde la app). En la de prueba es opcional; si falta, los enlaces no aparecen.
- `npm run app:config:local` ahora escribe también `SITE_URL` (puerto 8790 de la laptop).

## Qué ya comprobó el agente de la nube

`flutter test`: 7 pruebas nuevas (4 de pantalla y 3 de configuración), más Perfil con documentos en la prueba de accesibilidad. Recorridos en navegador 9/9 y 23/23.

## Pasos

1. Desde la raíz, con el servidor local encendido:

   ```
   npm run app:config:local -- 10.0.2.2
   python -m http.server 8790 --bind 0.0.0.0 --directory apps/site
   ```

   El segundo comando queda abierto: es el servidor de las páginas legales. Usa otra terminal para lo demás. `--bind 0.0.0.0` permite que el emulador llegue por `10.0.2.2`.
2. Compila e instala la app contra `10.0.2.2`, como siempre.
3. **Sin sesión:** Perfil → abajo están los tres enlaces. Toca **Política de privacidad**: se abre el navegador del emulador con la página, que dice "Borrador para revisión legal". Vuelve a la app. Captura `reportes/etapa-8c/01-perfil-documentos.png`.
4. Toca **Términos y condiciones** y **Libro de Reclamaciones**: abren sus páginas.
5. **Con sesión:** inicia sesión. Los enlaces siguen en Perfil, debajo de Ayuda.
6. **Ayuda:** Perfil → Ayuda → "¿Un reclamo formal? Libro de Reclamaciones" abre el Libro.
7. **Sin SITE_URL:** no hace falta probarlo en el emulador (lo cubre una prueba).

Al terminar, cierra el servidor de las páginas (Ctrl+C).

## Reporte

`reportes/etapa-8c.md`, con una tabla de los pasos y la captura. Súbelo como siempre.
