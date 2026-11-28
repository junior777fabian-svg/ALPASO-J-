# Pruebas locales — Parte 7D: ícono, pantalla de arranque y correcciones de 7A2 y 7C

**Para:** el agente que trabaja en la laptop del dueño.
**De:** el agente de la nube.

Solo emulador. Compilar es solo para instalar ahí; no se publica ningún APK.

## Qué trae esta parte

- **Ícono nuevo**, elegido por el dueño: una cama de líneas doradas sobre fondo carbón, sin marco. Reemplaza al ícono de Flutter. Está en Android (con ícono adaptable: cada teléfono lo recorta con su forma), en iPhone y en la web. El dibujo está en `docs/marca/`.
- **Pantalla de arranque** en carbón con el ícono al centro, en lugar del fondo blanco.
- El fondo detrás de la app también es carbón: no debería haber un destello blanco al abrirla.

**Correcciones de tus reportes 7A2 y 7C:**
- **Cerrar sesión ahora sí borra la copia de las reservas.** La causa: al cerrar la sesión, la parte del perfil con el botón desaparecía antes de borrar la copia, y el borrado fallaba sin avisar. Ahora se borra antes de cerrar la sesión. Lo mismo al eliminar la cuenta. La prueba automática ahora simula la demora del cierre de sesión real y habría detectado el error.
- **El aviso con botón "Ajustes" se va solo** a los 6 segundos y ya no tapa "Volver al modo cliente". Desde una versión reciente de Flutter, los avisos con botón se quedaban hasta cerrarlos a mano.
- En el mapa del dueño, los avisos de ubicación ya no hablan de "Filtros": dicen que muevas el mapa hasta la puerta del hostal.
- **"Mi ubicación" responde al instante** si el teléfono ya conoce su posición desde hace menos de 2 minutos.

## Qué ya comprobó el agente de la nube

| Comprobación | Resultado |
|---|---|
| `flutter analyze` | Sin observaciones |
| `flutter test` | `+171 ~52`, todas aprobadas (3 revisan los archivos del ícono) |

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

Esperado: `No issues found!`, `All tests passed!` con `+172 ~52` (incluye 7E), y el APK compilado. **Si la compilación falla, copia el error completo**: cambiaron los recursos de Android (`res/mipmap-*`, `res/drawable-*`, `res/values*`).

### 2. En el emulador

**Desinstala primero la versión anterior** (`adb uninstall pe.alpaso.app`): algunos lanzadores guardan el ícono viejo. Después instala el APK nuevo.

1. **Ícono en el cajón de apps y en la pantalla de inicio:** se ve la cama de líneas doradas, completa y sin recortes. Captura `reportes/etapa-7d/01-icono.png`.
2. **Forma del ícono:** si el emulador deja cambiar la forma de los íconos (Ajustes → Pantalla → Estilo, o mantener presionado el fondo → Estilos y fondos), prueba círculo y cuadrado y anota si la cama se corta.
3. **Arranque:** cierra la app por completo (`adb shell am force-stop pe.alpaso.app`) y ábrela desde el ícono. Debe verse fondo carbón con el ícono al centro y luego Explorar, **sin ningún destello blanco**. Si puedes, graba la pantalla (`adb shell screenrecord /sdcard/arranque.mp4`, Ctrl+C a los 5 segundos, `adb pull`) y deja una captura del arranque en `02-arranque.png`. No subas el video.
4. **Apps recientes:** abre la vista de apps recientes: el ícono y el nombre "Al Paso" se ven bien.
5. **Cerrar sesión borra la copia** (repite el paso 3 de 7C): con la cuenta cliente que tiene una reserva confirmada, abre Reservas, ve a Perfil y cierra sesión. Luego revisa `adb shell run-as pe.alpaso.app cat /data/data/pe.alpaso.app/shared_prefs/FlutterSharedPreferences.xml`: ya no debe estar `my_bookings_cache_v1` ni el código de la reserva.
6. **El aviso se va solo** (repite el error de 7A2): con el permiso de ubicación bloqueado, en Registrar hostal toca "Mi ubicación". El aviso dice que muevas el mapa (sin "Filtros"), tiene el botón "Ajustes" y **desaparece solo** a los 6 segundos. Vuelve atrás: "Volver al modo cliente" se puede tocar. Al terminar, deja el permiso como estaba.
7. **"Mi ubicación" rápido:** con el permiso concedido y la ubicación de prueba fijada, toca "Mi ubicación" dos veces seguidas. La segunda debería mover el pin al instante. Anota cuánto tarda cada una.

### 3. Reporte

`reportes/etapa-7d.md`, con una tabla de los pasos (pasó / falló / no se pudo) y las notas. Súbelo como siempre.
