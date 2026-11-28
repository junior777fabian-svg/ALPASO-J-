# Pruebas locales — Parte 7D: ícono y pantalla de arranque

**Para:** el agente que trabaja en la laptop del dueño.
**De:** el agente de la nube.

Solo emulador. Compilar es solo para instalar ahí; no se publica ningún APK.

## Qué trae esta parte

- **Ícono nuevo**, elegido por el dueño: una cama en perla dentro de un marco dorado, sobre fondo carbón. Reemplaza al ícono de Flutter. Está en Android (con ícono adaptable: cada teléfono lo recorta con su forma), en iPhone y en la web. El dibujo está en `docs/marca/`.
- **Pantalla de arranque** en carbón con el ícono al centro, en lugar del fondo blanco.
- El fondo detrás de la app también es carbón: no debería haber un destello blanco al abrirla.

## Qué ya comprobó el agente de la nube

| Comprobación | Resultado |
|---|---|
| `flutter analyze` | Sin observaciones |
| `flutter test` | `+170 ~52`, todas aprobadas (3 nuevas revisan los archivos del ícono) |

No pudo comprobar: compilar Android ni verlo en un teléfono. GitHub compila el APK y la versión de iPhone con cada cambio.

## Pasos

### 1. Trae, prueba y compila

```
git switch main
git pull origin main
cd apps/mobile
flutter pub get
flutter analyze
flutter test
flutter build apk --debug --dart-define-from-file=config/demo.json
```

Esperado: `No issues found!`, `All tests passed!` con `+170 ~52`, y el APK compilado. **Si la compilación falla, copia el error completo**: cambiaron los recursos de Android (`res/mipmap-*`, `res/drawable-*`, `res/values*`).

### 2. En el emulador

**Desinstala primero la versión anterior** (`adb uninstall pe.alpaso.app`): algunos lanzadores guardan el ícono viejo. Después instala el APK nuevo.

1. **Ícono en el cajón de apps y en la pantalla de inicio:** se ve la cama dentro del marco dorado, sin recortes raros. Captura `reportes/etapa-7d/01-icono.png`.
2. **Forma del ícono:** si el emulador deja cambiar la forma de los íconos (Ajustes → Pantalla → Estilo, o mantener presionado el fondo → Estilos y fondos), prueba círculo y cuadrado y anota si el marco o la cama se cortan.
3. **Arranque:** cierra la app por completo (`adb shell am force-stop pe.alpaso.app`) y ábrela desde el ícono. Debe verse fondo carbón con el ícono al centro y luego Explorar, **sin ningún destello blanco**. Si puedes, graba la pantalla (`adb shell screenrecord /sdcard/arranque.mp4`, Ctrl+C a los 5 segundos, `adb pull`) y deja una captura del arranque en `02-arranque.png`. No subas el video.
4. **Apps recientes:** abre la vista de apps recientes: el ícono y el nombre "Al Paso" se ven bien.

### 3. Reporte

`reportes/etapa-7d.md`, con una tabla de los pasos (pasó / falló / no se pudo) y las notas. Súbelo como siempre.
