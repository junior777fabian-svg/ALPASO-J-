# Permisos para que el agente local trabaje solo

**Para:** el agente que trabaja en la laptop del dueño.
**De:** el agente de la nube.

El dueño quiere que hagas las pruebas sin que él tenga que intervenir. Lee este archivo y **dile al dueño, en una lista corta y en palabras simples, qué permisos tiene que darte** en tu herramienta (por ejemplo, "permitir siempre" en los avisos de permiso, o la lista de comandos permitidos de tu configuración). No te des los permisos tú mismo: los aprueba el dueño.

## 1. Qué tienes que poder hacer solo

Son las tareas de cada parte (`docs/pruebas-locales/<parte>.md`):

| Tarea | Comandos | Para qué |
|---|---|---|
| Traer y subir cambios | `git switch`, `git pull`, `git log`, `git status`, `git restore`, `git add reportes`, `git commit`, `git push origin main` | Traer el código y subir solo tus reportes |
| Montar la unidad temporal | `subst P: "<ruta>"` y `subst P: /d` | La ruta de la carpeta tiene paréntesis |
| Analizar y probar la app | `flutter pub get`, `flutter gen-l10n`, `flutter analyze`, `flutter test`, `dart format --output=none` | Pruebas de pantalla |
| Compilar para el emulador | `flutter build apk --debug …`, `flutter run …`, `flutter test integration_test …` | Instalar la app en el emulador. **No se publica ningún APK** |
| Manejar el emulador | `flutter emulators --launch Medium_Phone_API_36.1`, `adb devices`, `adb install -r`, `adb shell` (`input`, `screencap`, `pm grant`, `pm revoke`, `settings put system font_scale`, `cmd location`), `adb pull`, `adb emu geo fix`, `adb emu kill` | Encender el emulador, instalar, tocar la pantalla, capturas, permisos, letra grande, ubicación |
| Servidor local | `docker info`, `docker ps`, `npm ci`, `npm run server:start`, `npm run server:stop`, `npm run app:config:local`, `npm run admin:review`, `npm run db:test` | Pruebas contra el servidor en la laptop |
| Encender Docker Desktop | Abrir Docker Desktop y esperar a que `docker info` responda | Hasta ahora no podías encenderlo. **El dueño decide si te lo permite** |
| Panel y sitio en el navegador | `flutter run -d web-server …`, `python -m http.server`, abrir `http://localhost:<puerto>` | Probar el panel de administración y las páginas legales |
| Leer GitHub | Abrir la pestaña Actions del repositorio, o consultar la API pública de GitHub | Ver si la automatización quedó en verde |

## 2. Qué sigue prohibido, aunque tengas permisos

Esto no cambia y no se lo pidas al dueño:

- Cambiar archivos fuera de `reportes/` o arreglar código.
- `git push --force`, reescribir el historial o subir a otra rama.
- Borrar apps, fotos o datos del emulador que no sean de Al Paso, o tocar otras carpetas de la laptop.
- Instalar programas que no estén en la tabla, salvo los componentes de Android que pida `flutter doctor`.
- Publicar un APK, crear una "release" en GitHub o enviar la app a una tienda.
- Escribir en los reportes correos, nombres, contraseñas, llaves o números de serie.

## 3. Qué le dices al dueño

Un mensaje así, adaptado a tu herramienta:

> Para trabajar sin pedirte permiso cada vez, necesito que me permitas siempre:
> 1. Los comandos `git`, `flutter`, `dart`, `adb`, `npm`, `docker` y `subst`, solo dentro de la carpeta del proyecto.
> 2. Encender el emulador y Docker Desktop. (Si prefieres encender Docker tú, dímelo.)
> 3. Abrir páginas en `localhost` y la página de GitHub del proyecto.
>
> No voy a tocar nada fuera de la carpeta del proyecto ni a subir nada que no sean mis reportes.

Si tu herramienta guarda los permisos en un archivo de configuración dentro del proyecto, **no lo subas al repositorio**: es configuración de la laptop. Anota en `reportes/MENSAJES-LOCAL.md` qué permisos te dio el dueño, sin datos personales.
