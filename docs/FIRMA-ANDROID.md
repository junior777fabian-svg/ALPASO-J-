# Al Paso — Firma del APK y versiones para Android

**Estado:** implementado en la parte 9H y ajustado en la 9I (un solo nombre, "Al Paso"). Falta que el dueño cree la llave (pasos 1 a 3).

Esta guía explica tres cosas:
- Cómo crear la llave que firma la app.
- Cómo se numeran las versiones.
- Cómo se leen los errores del APK, que tiene el código ofuscado.

---

## Por qué hace falta una llave propia

Android solo instala una versión nueva encima de la anterior si las dos están firmadas con la **misma llave**.

Hasta la parte 9G, el APK de prueba se firmaba con la llave de depuración, que cambia en cada computadora. Por eso cada APK nuevo obligaba a desinstalar el anterior, y los probadores perdían su sesión. Además, Google Play no acepta esa llave.

Con una llave propia:
- Cada APK nuevo se instala encima del anterior y se conservan la sesión y los datos.
- La misma llave sirve después para Google Play, como "llave de subida".

**La llave es como la llave de la tienda.** Quien la tenga puede publicar una app que Android acepta como Al Paso. Nunca va al repositorio, ni a un chat, ni a un correo.

## Qué cambió en la app

| | Versión de tiendas | Versión de prueba |
|---|---|---|
| Se compila con | `config/prod.json` (`APP_ENV=prod`) | `config/demo.json`, `config/server.local.json` o el entorno demo |
| Nombre en el teléfono | Al Paso | Al Paso |
| Paquete | `pe.alpaso.app` | `pe.alpaso.app` |
| Ícono | La cama dorada | La cama dorada |
| Sin llave propia | **No compila**: se detiene con "necesita la firma propia" | Se firma con la llave de depuración, como antes, y la automatización lo avisa |

Las dos se instalan con el mismo nombre, ícono y paquete (pedido del dueño, 9 de diciembre de 2026). Por eso no pueden estar las dos a la vez en un mismo teléfono: la de tiendas reemplaza a la de prueba.

La parte 9H había creado una versión "Al Paso DEMO" (`pe.alpaso.app.demo`) con ícono propio. Desde la 9I ya no existe. Si un teléfono la tiene instalada, desinstálala.

Gradle lee `APP_ENV` (`apps/mobile/android/app/build.gradle.kts`) solo para exigir la firma propia en la versión de tiendas.

---

## 1. Crear la llave (una sola vez)

En la laptop, abre PowerShell. `keytool` viene con Android Studio:

```
& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -genkeypair -v -keystore "$HOME\alpaso-llave.jks" -keyalg RSA -keysize 2048 -validity 10000 -alias alpaso
```

- Pide una contraseña. Usa **solo letras y números**, de 16 caracteres o más. Otros signos pueden fallar en el archivo `key.properties`.
- Pide nombre, organización y ciudad. Pueden ser "Al Paso", "Al Paso" y "Lima".
- Si pregunta por una segunda contraseña para la llave, pulsa Enter para usar la misma.

Queda el archivo `alpaso-llave.jks` en tu carpeta de usuario.

## 2. Guardarla

1. Guarda el archivo `alpaso-llave.jks` y su contraseña en un gestor de contraseñas, como Bitwarden o 1Password.
2. Haz una segunda copia del archivo en una memoria USB que guardes aparte.

Si la llave se pierde:
- Los teléfonos que tengan la app tendrán que desinstalarla para recibir una versión firmada con otra llave.
- En Google Play se puede pedir una llave de subida nueva, pero tarda días.

**Nunca** pongas el archivo dentro de la carpeta del repositorio. El repositorio ignora `*.jks` y `key.properties`, pero es mejor que ni esté ahí.

## 3. Dársela a GitHub

En GitHub, entra a **Settings → Secrets and variables → Actions → New repository secret** y crea estos cuatro secretos:

| Secreto | Valor |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | El archivo convertido a texto, con el comando de abajo |
| `ANDROID_KEYSTORE_PASSWORD` | La contraseña |
| `ANDROID_KEY_ALIAS` | `alpaso` |
| `ANDROID_KEY_PASSWORD` | La contraseña (la misma, si en el paso 1 pulsaste Enter) |

Para convertir el archivo a texto y copiarlo al portapapeles:

```
[Convert]::ToBase64String([IO.File]::ReadAllBytes("$HOME\alpaso-llave.jks")) | Set-Clipboard
```

Pégalo como valor de `ANDROID_KEYSTORE_BASE64`.

Para comprobar, corre **Actions → Entorno demo → Run workflow**. Al terminar:
- El trabajo "APK para descargar" ya no avisa "firmado con la llave de depuración".
- La página de descargas dice "Firmado con la llave del proyecto".

Si en un teléfono ya había un Al Paso firmado con la llave de depuración, la primera versión con la llave nueva pide desinstalarlo una vez. Las siguientes se instalan encima.

## 4. Usarla en la laptop (opcional)

Solo hace falta para compilar la versión de tiendas o un APK firmado en la laptop. Crea `apps/mobile/android/key.properties` con barras normales (`/`) en la ruta:

```
storeFile=C:/Users/<tu usuario>/alpaso-llave.jks
storePassword=<contraseña>
keyAlias=alpaso
keyPassword=<contraseña>
```

---

## Números de versión

- El **número de compilación** es la cantidad de commits de `main`. La automatización lo pone sola con `--build-number`. Siempre sube, porque `main` no se reescribe, y Android no instala un número menor encima de uno mayor.
- El **nombre de la versión** (`0.1.0`) está en `apps/mobile/pubspec.yaml` y se cambia a mano cuando hay una versión que anunciar.
- Perfil muestra los dos, por ejemplo "Versión 0.1.0 (154)". Es lo primero que hay que preguntar cuando alguien reporta un problema.
- Un APK compilado en la laptop sin `--build-number` lleva el número 1.

**Obligar a actualizar** (parte 9E): cuando una versión nueva deja de funcionar con la anterior, una migración sube `min_app_build` al número de la compilación nueva. Las apps más viejas muestran "Actualiza Al Paso".

```sql
update private.app_settings set value = '154' where key = 'min_app_build';
```

## El APK que se reparte

`.github/workflows/demo.yml` compila un solo APK, `al-paso.apk`:

- **Pesa unos 25 MB** y **sirve en cualquier teléfono Android**, con procesador de 32 o de 64 bits. Se dejó fuera el tipo de procesador que solo usan los emuladores y algunas Chromebook.
- **Un solo archivo** para que nadie tenga que elegir. Google Play arma después un paquete por teléfono.
- **Librerías comprimidas**, para que la descarga pese menos.
- **Código ofuscado** (`--obfuscate`). Los nombres internos no se leen, y los símbolos para traducirlos quedan aparte.
- Antes de publicarlo, `tools/apk-check.sh` revisa el paquete, el nombre, el número, que no sea de depuración, la firma y los permisos.

Los permisos permitidos son:
- Internet.
- Ubicación, para "Cerca de mí", solo con la app abierta.
- Cámara, para las fotos del hostal y para leer el QR en recepción.
- Estado de la red, que agrega el lector de QR de Google. Android lo da sin preguntar.

Si una librería agrega otro permiso, la revisión falla.

## Leer un error del APK ofuscado

Los errores llegan al panel, en **"Errores de la app"**, con el número de compilación. Como el código está ofuscado, la pila trae direcciones en lugar de nombres:

```
os: android arch: arm64 comp: yes sim: no
build_id: '…'
#00 abs 0 virt 000000000006791b _kDartIsolateSnapshotInstructions+0x3391b
```

Para traducirla:

1. En **Actions**, abre la corrida de "Entorno demo" de esa compilación y descarga `al-paso-simbolos-<número>`. Se guarda 90 días.
2. Copia la pila del panel a un archivo `error.txt`.
3. Usa el archivo del mismo procesador que dice la línea `arch:` (`arm64` o `arm`):

   ```
   flutter symbolize -d app.android-arm64.symbols -i error.txt
   ```

   Aparecen los nombres y las líneas del código.

La app quita de la pila lo que cambia cada vez que se abre, como el proceso y la dirección de carga. Así, el mismo error se junta en una sola fila del panel y la pila se puede traducir.
