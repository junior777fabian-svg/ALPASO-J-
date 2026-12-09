# Pruebas locales — Parte 9H: preparar el APK

**Para:** el agente que trabaja en la laptop del dueño.
**De:** el agente de la nube.

Emulador y laptop. Esta parte deja el APK listo para repartirlo a probadores. Su objetivo es que cada versión nueva se instale encima de la anterior, sin perder la sesión.

**Actualizada en la parte 9I:** ya no existe la versión "Al Paso DEMO". Todas se instalan como "Al Paso", `pe.alpaso.app` (mensaje N-024). Los pasos de abajo ya están corregidos.

## Qué trae esta parte

1. **Un solo nombre.**
   - Esta parte creó al principio una versión "Al Paso DEMO" (`pe.alpaso.app.demo`) con ícono propio. El dueño pidió quitarla, y se quitó en la parte 9I.
   - Todas las versiones se instalan como **"Al Paso"**, con el paquete **`pe.alpaso.app`** y la cama dorada. Tus comandos `adb` siguen usando `pe.alpaso.app`.
   - La app no muestra la palabra "demo" en ningún lugar.
2. **Firma propia.**
   - Si existe `apps/mobile/android/key.properties`, la versión "release" se firma con esa llave. La guía para el dueño está en `docs/FIRMA-ANDROID.md`.
   - Sin ese archivo, la versión de prueba se firma con la llave de depuración, como antes. La versión de tiendas no compila: se detiene con "necesita la firma propia".
3. **Número de compilación.**
   - La automatización usa la cantidad de commits de `main`.
   - Perfil muestra la versión, por ejemplo "Versión 0.1.0 (154)". Compilada en la laptop sin `--build-number`, dice "(1)".
4. **APK más liviano y ofuscado.**
   - El APK que se publica es uno solo, para procesadores de 32 y 64 bits.
   - Lleva las librerías comprimidas y el código ofuscado.
   - Los errores que llegan al panel se pueden traducir con los símbolos de esa compilación.
5. **Revisión automática.** `tools/apk-check.sh` revisa el paquete, el nombre, el número, que no sea de depuración, la firma y los permisos. Los permisos permitidos son internet, ubicación, cámara y estado de la red.

## Qué ya comprobó el agente de la nube

| Comprobación | Resultado |
|---|---|
| `flutter analyze` | Sin problemas |
| `flutter test` | `+309 ~80`, todas aprobadas. 5 nuevas: la versión en Perfil (demo y tiendas), y que la pila de un APK ofuscado conserve solo lo estable, llegue entera al envío y no cambie si trae nombres |
| Ofuscación | Un programa de prueba compilado igual que el APK. Los textos y los nombres de las opciones (`Enum.name`) no cambian; solo cambian los nombres internos de las clases, y la app no depende de ellos. Su pila, ya limpia por la app, se tradujo bien con `flutter symbolize` hasta el archivo y la línea |
| APK en la automatización (`ci.yml`, trabajo nuevo "APK firmado") | Compilado en GitHub, firmado con una llave de prueba creada ahí mismo, ofuscado, para 32 y 64 bits. `tools/apk-check.sh`: paquete `pe.alpaso.app`, nombre "Al Paso" (desde la 9I; en la 9H eran `pe.alpaso.app.demo` y "Al Paso DEMO"), número de compilación igual a la cantidad de commits, versión 0.1.0, Android de destino 36, no es de depuración, firma `CN=Al Paso CI`. Permisos: internet, estado de la red, ubicación aproximada y precisa, cámara y el interno de AndroidX. Pesa **25 MB** |
| Versión de tiendas sin llave | En la automatización, `flutter build apk --release` con `APP_ENV=prod` y sin `key.properties` se detiene con "necesita la firma propia" |
| Contra el servidor local | `+80`, sin cambios |
| Recorridos en navegador | Cuentas 13/13, negocio 23/23, sitio 10/10 y panel 9/9 |
| Lo que la nube no puede ver | El ícono en un lanzador real, instalar el APK en un teléfono y que se instale encima de sí mismo. Eso es lo que pide esta guía |

## Pasos

No hay migración nueva.

1. **Quita la versión "Al Paso DEMO", si la instalaste:**

   ```
   adb uninstall pe.alpaso.app.demo
   ```

   Esperado: `Success`, o `Unknown package` si nunca estuvo.

2. **Compila e instala como siempre**, contra `10.0.2.2`, en modo depuración.
   - Esperado en el cajón de apps: **"Al Paso"**, con la cama dorada, sin ningún rótulo.
   - Captura `reportes/etapa-9h/01-icono.png`.
   - Comprueba el paquete:

     ```
     adb shell pm list packages | findstr alpaso
     ```

     Esperado: solo `package:pe.alpaso.app`.

3. **Versión en Perfil:** abre Perfil. Esperado: abajo, solo "Versión 0.1.0 (1)", sin "Entorno" ni la palabra "demo". Captura `02-version.png`.

4. **APK firmado con una llave de prueba.** Crea una llave que se borra al final. Desde la raíz del repositorio, en PowerShell:

   ```
   & "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -genkeypair -noprompt -keystore "$env:TEMP\alpaso-prueba.jks" -storepass prueba123456 -keypass prueba123456 -alias prueba -keyalg RSA -keysize 2048 -validity 2 -dname "CN=Prueba local"
   Set-Content apps\mobile\android\key.properties "storeFile=$($env:TEMP -replace '\\','/')/alpaso-prueba.jks`nstorePassword=prueba123456`nkeyAlias=prueba`nkeyPassword=prueba123456"
   ```

   Compila un APK "release", sin servidor:

   ```
   cd apps\mobile
   flutter build apk --release --obfuscate --split-debug-info=build/symbols --dart-define-from-file=config/demo.json --build-number=200
   ```

   - Esperado: termina con `Built build\app\outputs\flutter-apk\app-release.apk`.
   - Anota el tamaño en MB.
   - Este comando incluye también el procesador del emulador. El APK que se publica no lo incluye, por eso pesa menos.

5. **Revisa el APK.** Si tienes Git Bash, desde la raíz:

   ```
   bash tools/apk-check.sh apps/mobile/build/app/outputs/flutter-apk/app-release.apk pe.alpaso.app "Al Paso" 200 "CN=Prueba local"
   ```

   Esperado: `APK correcto.`. Copia la lista de permisos en el reporte.

   Sin Git Bash, usa las herramientas del SDK (`build-tools\<versión>` dentro de la carpeta del SDK de Android):

   ```
   & "$env:LOCALAPPDATA\Android\Sdk\build-tools\<versión>\apksigner.bat" verify --print-certs apps\mobile\build\app\outputs\flutter-apk\app-release.apk
   & "$env:LOCALAPPDATA\Android\Sdk\build-tools\<versión>\aapt2.exe" dump badging apps\mobile\build\app\outputs\flutter-apk\app-release.apk | findstr "package: application-label"
   ```

   Esperado: `CN=Prueba local`, `name='pe.alpaso.app'`, `versionCode='200'` y `application-label:'Al Paso'`.

6. **Instalar y abrir el APK firmado.** La app de depuración tiene otra firma, así que primero se desinstala:

   ```
   adb uninstall pe.alpaso.app
   adb install apps\mobile\build\app\outputs\flutter-apk\app-release.apk
   ```

   Ábrela. Esperado:
   - Abre sin cerrarse.
   - Explorar dice que no hay servidor, porque se compiló sin servidor.
   - En Perfil: "Cuentas no disponibles" y abajo "Versión 0.1.0 (200)".

   Recorre las pestañas y abre la bienvenida. Anota cualquier cierre o pantalla rara: sería un efecto del código ofuscado. Captura `03-release.png`.

7. **Se instala encima.** Compila otra vez con `--build-number=201` (mismo comando del paso 4) e instálala sin desinstalar:

   ```
   adb install -r apps\mobile\build\app\outputs\flutter-apk\app-release.apk
   ```

   Esperado: `Success`. La app abre sin la bienvenida, porque se conservan sus datos, y Perfil dice "Versión 0.1.0 (201)". Esto es lo que gana el dueño con su propia llave.

8. **La versión de tiendas no compila sin llave.** Borra el archivo de la llave y prueba:

   ```
   Remove-Item apps\mobile\android\key.properties
   cd apps\mobile
   flutter build apk --release --dart-define-from-file=config/prod.example.json
   ```

   Esperado: falla con "La versión de tiendas (APP_ENV=prod) necesita la firma propia y falta android/key.properties".

9. **Deja todo como estaba:**

   ```
   Remove-Item "$env:TEMP\alpaso-prueba.jks"
   adb uninstall pe.alpaso.app
   ```

   Vuelve a instalar la app de depuración contra `10.0.2.2` para las siguientes pruebas. Comprueba que `git status` no muestra `key.properties` ni archivos `.jks`.

## Reporte

`reportes/etapa-9h.md`, con una tabla de los pasos, el tamaño del paso 4, la lista de permisos del paso 5 y las capturas en `reportes/etapa-9h/`. Súbelo como siempre.
