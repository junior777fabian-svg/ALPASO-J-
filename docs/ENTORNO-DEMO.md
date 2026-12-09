# Entorno demo

El entorno demo es un servidor de Supabase en la nube, gratuito, para probar la app en teléfonos reales sin dinero real. Lo mantiene al día la automatización `.github/workflows/demo.yml`:

| Trabajo | Qué hace |
|---|---|
| Servidor demo | Aplica las migraciones de `supabase/migrations/`, deja las cuentas sin correo de confirmación y comprueba el servidor desde fuera (`e2e/demo-check.cjs`) |
| APK para descargar | Compila el APK conectado al servidor demo, lo revisa (`tools/apk-check.sh`) y lo publica en la página de descargas del repositorio, publicación **"Al Paso"** (`al-paso.apk`). Si existe la llave del proyecto (`docs/FIRMA-ANDROID.md`), lo firma con ella |
| iPhone | Comprueba que la app compila para iPhone, sin firmar, y deja la versión para el simulador de una Mac |

Corre sola cuando cambian la app o las migraciones en `main`, y también a mano desde la pestaña **Actions** → **Entorno demo** → **Run workflow**.

Mientras falte la configuración, el trabajo del servidor y el del APK se saltan con un aviso, y el de iPhone compila sin servidor.

---

## Configuración inicial (la hace el dueño, una sola vez)

Unos 15 minutos. Ninguno de estos datos se escribe en el repositorio ni en el chat: van directo a GitHub.

### 1. Crear el proyecto en Supabase

1. Entra a supabase.com e inicia sesión. Puede ser con la misma cuenta de GitHub.
2. **New project**:
   - Nombre: `alpaso-demo`.
   - Contraseña de la base de datos: usa **Generate a password** y guárdala en tu gestor de contraseñas. La necesitas en el paso 3.
   - Región: **South America (São Paulo)**, la más cercana a Lima.
   - Plan: **Free**.
3. Espera a que el proyecto termine de crearse, uno o dos minutos.

### 2. Anotar cuatro datos

| Dato | Dónde está en Supabase | Cómo se ve |
|---|---|---|
| Identificador del proyecto | **Project Settings** → **General** → **Project ID** | 20 letras, por ejemplo `abcdefghijklmnopqrst` |
| Dirección del servidor | La misma, con la forma `https://<identificador>.supabase.co` | `https://abcdefghijklmnopqrst.supabase.co` |
| Llave publicable | **Project Settings** → **API Keys** → **Publishable key** | Empieza con `sb_publishable_` |
| Token de acceso | Tu cuenta (arriba a la derecha) → **Access Tokens** → **Generate new token**, con nombre `github-alpaso-demo` | Empieza con `sbp_` |

La llave publicable está hecha para ir dentro de la app: no es secreta. **El token de acceso sí es secreto**: da control sobre tus proyectos de Supabase. Solo se guarda como secreto en GitHub y, si se filtra, se revoca en la misma pantalla de Access Tokens.

**No uses la llave `secret` (`sb_secret_…`) ni la `service_role`.** La app nunca las necesita.

### 3. Guardarlos en GitHub

En el repositorio: **Settings** → **Secrets and variables** → **Actions**.

En la pestaña **Secrets**, botón **New repository secret**:

| Nombre | Valor |
|---|---|
| `SUPABASE_ACCESS_TOKEN` | El token de acceso (`sbp_…`) |
| `SUPABASE_DEMO_DB_PASSWORD` | La contraseña de la base del paso 1 |

En la pestaña **Variables**, botón **New repository variable**:

| Nombre | Valor |
|---|---|
| `SUPABASE_DEMO_PROJECT_REF` | El identificador del proyecto |
| `SUPABASE_DEMO_URL` | `https://<identificador>.supabase.co` |
| `SUPABASE_DEMO_PUBLISHABLE_KEY` | La llave publicable (`sb_publishable_…`) |

### 4. Correr la automatización

**Actions** → **Entorno demo** → **Run workflow** → rama `main` → **Run workflow**.

Tarda unos 15 minutos. Al terminar deben quedar en verde los cuatro trabajos. Avísale al agente de la nube: "revisa los reportes". Él lee el resultado.

---

## Descargar e instalar el APK en Android

1. En el teléfono, abre la página del repositorio en GitHub → **Releases** → **Al Paso** → `al-paso.apk`. Si el repositorio es privado, tienes que haber iniciado sesión en GitHub en el navegador del teléfono.
2. Android pedirá permiso para instalar apps de esta fuente: acéptalo solo para el navegador.
3. Se instala como **"Al Paso"**, con el ícono de la cama dorada. Sirve en cualquier teléfono Android, de 32 o de 64 bits.
4. Abre la app. Al pie de Perfil debe aparecer la versión, por ejemplo "Versión 0.1.0 (154)". La app no muestra la palabra "demo" en ningún lugar (pedido del dueño); lo simulado se nota en el pago, que dice "No se cobra dinero real", y en el código del celular, que aparece en pantalla.

Si tienes instalada "Al Paso DEMO" (de la parte 9H), desinstálala: esa versión ya no existe.

**Firma:** mientras el dueño no cree la llave del proyecto (`docs/FIRMA-ANDROID.md`), el APK se firma con la llave de depuración. Así, cada versión nueva puede pedir desinstalar la anterior. Con la llave del proyecto, cada versión se instala encima y conserva la sesión. La página de descargas dice cuál de las dos firmas tiene cada versión.

## iPhone

Sin cuenta de desarrollador de Apple (US$ 99 al año, sección 16 de `ESTRUCTURA.md`) la app no se puede instalar en un iPhone real. Mientras tanto:

- La automatización comprueba en cada cambio que la app compila para iPhone.
- Deja el archivo `al-paso-ios-simulador` en la página de la corrida, en **Actions**. En una Mac con Xcode se descomprime y se arrastra `Runner.app` al simulador.

## Límites del plan gratuito

- Si el proyecto pasa una semana sin uso, Supabase lo pausa. Se reactiva desde su panel con **Restore project**.
- Hasta 50 000 cuentas activas al mes y 500 MB de base de datos: de sobra para la demo.
- Las cuentas creadas en la demo son de prueba. Usa correos inventados que terminen en `@example.test`, nunca uno real.
