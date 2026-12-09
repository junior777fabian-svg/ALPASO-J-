# Pruebas locales — Parte 7E: rendimiento

**Para:** el agente que trabaja en la laptop del dueño.
**De:** el agente de la nube.

Solo emulador y laptop. Compilar es solo para medir e instalar ahí; no se publica ningún APK.

## Qué trae esta parte

- **`npm run db:perf`:** llena la base local con una ciudad grande (3 000 hostales, 36 000 cuartos, ~720 000 ocupaciones, 200 000 reservas), mide las 10 consultas que más se usan y **lo deshace todo al final**: no deja datos en tu base. Si alguna consulta pasa su límite, termina con error. También corre en GitHub con cada cambio.
- **Migración nueva** (`20261128110000_performance.sql`): un índice que faltaba y las liquidaciones pendientes del panel, que tardaban 0,65 s y ahora tardan unos 0,1 s.
- **Fotos más livianas en memoria:** las miniaturas y la galería cargan la foto al tamaño en que se muestra, no completa. Una lista larga de hostales debería ir más fluida en teléfonos económicos.

## Qué ya comprobó el agente de la nube

| Consulta (con la ciudad grande) | Tiempo en la nube |
|---|---|
| Explorar (centro, cerca de mí, filtros) | 3 a 25 ms |
| Ficha del hostal, cotizar, Mis reservas | menos de 1 ms |
| Recepción e ingresos del hostal | menos de 2 ms |
| Panel: resumen / liquidaciones pendientes | ~4 ms / ~100 ms |

`flutter test`: `+172 ~52`.

## Pasos

### 1. Trae y prueba

```
git switch main
git pull origin main
cd apps/mobile
flutter pub get
flutter analyze
flutter test
cd ../..
```

Esperado: `No issues found!` y `All tests passed!` con el número que indica `TRASPASO.md` (incluye las partes siguientes).

### 2. Rendimiento de la base en la laptop

```
npm run server:start
npx supabase migration up
npm run db:test
npm run db:perf
```

Esperado: `migration up` aplica `20261128110000_performance.sql`; `db:test` termina en `Result: PASS`; `db:perf` tarda uno o dos minutos y termina con la tabla de tiempos y `PERF: todas dentro del límite`. **Copia la tabla completa en el reporte.** Después, `npm run db:test` otra vez debe pasar igual: comprueba que `db:perf` no dejó datos.

### 3. Tamaño de la app

Desde `apps/mobile`:

```
flutter build apk --release --split-per-abi --dart-define-from-file=config/demo.json
```

Si trabajas desde `P:`, agrega `--android-project-arg=kotlin.incremental=false`. Anota el tamaño de cada archivo en `build/app/outputs/flutter-apk/` (`app-arm64-v8a-release.apk`, `app-armeabi-v7a-release.apk`, `app-x86_64-release.apk`). **No los subas ni los compartas**: son solo para medir. Si la compilación de publicación pide una firma y falla, copia el error y sigue.

### 4. En el emulador

Instala el APK de depuración contra `10.0.2.2`, como siempre.

1. **Explorar con fotos:** si tu hostal de prueba tiene fotos, abre Explorar y la ficha del hostal, desliza la galería varias veces y anota si se siente fluido o se traba.
2. **Uso de memoria (opcional):** con la app abierta en la ficha del hostal, `adb shell dumpsys meminfo pe.alpaso.app.demo | findstr /i "TOTAL"`. Anota el número.

### 5. Reporte

`reportes/etapa-7e.md`, con la tabla de `db:perf`, los tamaños de los APK y las notas. Súbelo como siempre.
