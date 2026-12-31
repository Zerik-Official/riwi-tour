# Despliegue

El CI compila ambas apps en cada cambio. El workflow **Deploy** publica la web y el juego en Cloudflare, y la documentación se despliega en GitHub Pages en `main` y `dev`. Esta página explica cómo se exporta y se despliega el juego, cómo conoce la URL del backend y qué debe ofrecer el hosting estático.

## Cómo encaja todo

```mermaid
flowchart LR
    src["apps/godot"] --> ci["Godot Web Build<br/>GitHub Actions"]
    var["RIWI_BACKEND_URL<br/>variable de repositorio"] --> ci
    ci --> artifact["Artefacto de la exportación Web<br/>index.html, .js, .wasm, .pck"]
    artifact --> pub["apps/web/public/godot/"]
    pub --> build["bun run build<br/>dist/"]
    build --> host["Hosting estático<br/>HTTPS"]
```

La web es un bundle estático y el juego es un conjunto de archivos estáticos dentro de ella, servidos desde `/godot/index.html`. Publicar el sitio es publicar `apps/web/dist/` en cualquier hosting estático.

## URL del backend

Un juego exportado no puede leer `apps/godot/.env`: Godot ignora los archivos ocultos al empaquetar una build. La URL viaja como un ajuste del proyecto.

1. Define la variable de repositorio `RIWI_BACKEND_URL` en GitHub, en **Settings → Secrets and variables → Actions → Variables**, o con la CLI:

   ```bash
   gh variable set RIWI_BACKEND_URL --body "wss://api.example.com/ws/experience"
   ```

   Es una **variable, no un secreto**, porque el valor queda dentro del juego exportado y es visible para cualquiera.

2. El paso **Configure backend URL** del workflow Godot Web Build ejecuta `godot-set-backend-url.sh` antes de la exportación. Si la variable está definida, el script valida que sea una URL `ws://` o `wss://` sin espacios ni comillas y agrega una sección `[riwi]` con `backend_url` al `project.godot` del checkout del CI. Falla si la sección ya existe.
3. En ejecución el juego usa `apps/godot/.env` si existe, que es el caso del desarrollo local, y si no, el ajuste de proyecto `riwi/backend_url`.

Si la variable está vacía, el script no hace nada y la build funciona solo con almacenamiento local. Usa una URL `wss://`: el sitio se sirve por HTTPS y los navegadores bloquean `ws://` desde él.

## Imagen del backend

El workflow **Backend CI** publica el backend como imagen de contenedor en el registro de GitHub en cada push a `dev` y `main` que cambie `apps/backend`: `ghcr.io/<owner>/riwi-tour-backend`, con el nombre de la rama y `sha-<commit>` como etiquetas. La imagen solo se publica cuando las pruebas pasan y después de haber arrancado contra una base de datos real.

Todavía no se ha decidido dónde se ejecuta, así que nada la despliega en un servidor. Cualquier servicio que ejecute contenedores necesita:

- `DATABASE_URL` y `CORS_ORIGINS`, descritas en `apps/backend/.env.example`. `PORT` es opcional y por defecto es 8000.
- `alembic upgrade head`, ejecutado con la misma imagen antes de arrancar cada versión nueva.
- `/health` como comprobación de estado: responde 200 cuando la base de datos responde y 503 en caso contrario.

## Exportar el juego en el CI

El workflow **Godot Web Build** exporta el juego en cada cambio relevante y sube el resultado como el artefacto `godot-web-<commit>`, que se conserva 7 días. También se puede iniciar a mano desde la pestaña **Actions**.

La exportación se configura con el preset que escribe `godot-export-web.sh`, porque `export_presets.cfg` no está versionado:

- **Los hilos están desactivados.** La build funciona en hosts que no pueden enviar las cabeceras de aislamiento de origen cruzado, como GitHub Pages, y no hacen falta cabeceras COOP ni COEP.
- **Las texturas se comprimen para escritorio y móvil**, así que la misma build funciona en teléfonos.
- **El addon Godot AI, las pruebas y los modelos fuente se excluyen** del paquete. Los modelos fuente son los que solo leen los scripts de Blender; el juego dibuja los de `props/packed`.
- **La pantalla de carga tiene la marca de RIWI.** La imagen es `apps/godot/ui/splash/riwi_splash.png`, definida con los ajustes `application/boot_splash` del proyecto, y la barra de progreso se estiliza con `.github/scripts/godot-web-loading.css`, que el script inyecta en la página con la opción `html/head_include`.

## Exportar el juego en local

Instala primero las plantillas de exportación de Godot 4.8; ver [Primeros pasos](getting-started.md#instalar-las-plantillas-de-exportacion).

```bash
GODOT=/ruta/a/godot bash .github/scripts/godot-export-web.sh apps/godot build/web
```

El script escribe `export_presets.cfg` en `apps/godot`, que Git ignora, y genera `index.html`, `index.js`, `index.wasm`, `index.pck` y los archivos de apoyo del motor en `build/web`.

Para ver el juego dentro de la web, reemplaza el contenido de `apps/web/public/godot/` con esa salida y conserva `index.html` accesible en `/godot/index.html`. No hace falta ningún cambio en React.

Para probar el juego exportado por sí solo, sirve la carpeta por HTTP; abrir el archivo directamente no funciona.

```bash
cd build/web && python -m http.server 8000
```

Una página local se sirve por `http`, así que ahí se permite una URL `ws://`.

## Builds de escritorio y Android

El workflow **Godot App Builds** exporta el juego para Windows y Linux (x86_64), cada uno como un único archivo que lleva dentro el paquete del juego, y un APK firmado para teléfonos Android de 64 bits. Iniciado a mano desde la pestaña **Actions**, solo sube los artefactos `godot-desktop-<commit>` y `godot-android-<commit>`. Al subir un tag de versión también publica una release de GitHub con los tres archivos:

```bash
git tag v0.2.0 && git push origin v0.2.0
```

El tag debe tener la forma `v1.2.3`: `godot-set-version.sh` lo escribe en `application/config/version`, y el juego compara ese valor con la última release.

- **Actualizaciones.** Al iniciar, el juego consulta la última release en la API de GitHub. Si es más nueva, ofrece actualizar: descarga el archivo, lo compara con el SHA-256 que publica GitHub, se reemplaza y se vuelve a abrir. Si algo falla, el juego actual queda como estaba. El código está en `apps/godot/experience/update/`. Android no deja que un juego se reemplace a sí mismo: ahí el juego abre la descarga y el visitante instala el APK encima del actual, sin desinstalarlo.
- **Nombres de los archivos.** `riwi-tour-windows-x86_64.exe`, `riwi-tour-linux-x86_64` y `riwi-tour-android.apk` son los nombres que busca el juego, así que cada release debe conservarlos.
- **Primer inicio.** Los archivos de escritorio no están firmados, así que Windows muestra un aviso de SmartScreen. En Linux el archivo necesita `chmod +x`. Android pide permiso para instalar apps desde el navegador.
- **Backend.** Reciben `RIWI_BACKEND_URL` como la build web. No se envía nada antes de que el visitante acepte la analítica en la [primera pantalla](services/godot.md#primera-pantalla-del-juego-instalado).
- **Permisos de Android.** Godot escribe el `AndroidManifest.xml` a partir del preset de exportación, así que no se edita a mano. El juego declara el acceso a internet y la vibración, para el joystick. Ninguno le pregunta nada al visitante.
- **Firma de Android.** El APK se firma con el almacén de claves de los secretos `ANDROID_KEYSTORE_BASE64` y `ANDROID_KEYSTORE_PASSWORD`, con el alias `riwi-tour`. Android solo acepta una actualización con la misma firma, el mismo nombre de paquete (`com.zerikofficial.riwitour`) y un código de versión mayor, que sale del tag: `v1.2.3` es 10203. Guarda una copia del almacén fuera de GitHub, porque un secreto no se puede volver a leer.

Para exportar las de escritorio en local, con las plantillas de exportación de ambas plataformas instaladas:

```bash
GODOT=/ruta/a/godot bash .github/scripts/godot-export-desktop.sh apps/godot build/desktop
```

## Desplegar en Cloudflare

El workflow **Deploy** publica la web y el juego en cada push a `dev` y `main`, y puede lanzarse a mano desde la pestaña **Actions**. `main` es el sitio de producción en <https://riwi-tour.zerikapi.site>; `dev` se publica como vista previa del mismo proyecto de Cloudflare Pages.

```mermaid
flowchart LR
    godot["Export Web de Godot"] --> split["godot-cdn.py prepare"]
    split -->|"index.wasm, index.pck<br/>nombrados por SHA-256"| r2["Bucket R2<br/>riwi-tour-assets"]
    split -->|"archivos livianos + redirecciones"| web["bun run build"]
    web --> pages["Cloudflare Pages<br/>riwi-tour"]
    pages -.->|"redirección 302"| r2
```

Cloudflare Pages rechaza los archivos de más de 25 MiB, y el binario del motor y el paquete del juego son más grandes. Por eso el workflow divide el export:

- **Archivos livianos** (`index.html`, `index.js`, los audio worklets y los iconos) van a `apps/web/public/godot/` y los publica Pages junto con la web.
- **Archivos pesados** (`index.wasm` e `index.pck`) se suben al bucket R2 como `game/objects/<sha256>.<ext>`, con caché inmutable. Un archivo cuyo hash ya está en el bucket no se vuelve a subir.
- Un archivo `_redirects` generado envía `/godot/index.wasm` y `/godot/index.pck` a la URL del CDN con hash. El motor sigue pidiéndolos al mismo origen y el navegador sigue la redirección hacia `https://riwi-tour-cdn.zerikapi.site`, que responde con las cabeceras CORS configuradas en el bucket.
- Cada despliegue escribe un manifiesto en `game/releases/<rama>/`. Tras un despliegue exitoso se borran los objetos que ninguna de las cinco versiones más recientes de cada rama referencia y que tienen más de siete días. Conservar varias versiones permite que un navegador con una página anterior abierta siga descargando sus archivos.

### Ejecutarlo a mano

Abre **Actions → Deploy → Run workflow**, elige la rama a compilar y define:

- **target**: `preview` publica en la vista previa `dev` de Pages; `production` solo se acepta cuando el workflow corre sobre `main`.
- **publish**: apágalo para un simulacro que exporta el juego, lo divide y compila la web sin subir ni desplegar nada.

Una ejecución manual de `preview` desde cualquier rama permite probar el pipeline antes de fusionarlo. Los pull requests que cambian el workflow, sus scripts o el action de Godot ejecutan el simulacro automáticamente.

### Configuración

| Nombre | Tipo | Valor |
| --- | --- | --- |
| `CLOUDFLARE_API_TOKEN` | Secreto | Token de API de cuenta con **Cloudflare Pages: Edit** sobre la cuenta. |
| `CLOUDFLARE_ACCOUNT_ID` | Secreto | Identificador de la cuenta de Cloudflare. |
| `R2_ACCESS_KEY_ID`, `R2_SECRET_ACCESS_KEY` | Secretos | Token de R2 con **Object Read & Write**, limitado al bucket `riwi-tour-assets`. |
| `CLOUDFLARE_PAGES_PROJECT` | Variable | `riwi-tour`. |
| `R2_BUCKET` | Variable | `riwi-tour-assets`. |
| `CDN_BASE_URL` | Variable | `https://riwi-tour-cdn.zerikapi.site`. |
| `RIWI_BACKEND_URL` | Variable | Opcional, ver [URL del backend](#url-del-backend). |

El primer paso del workflow falla indicando el nombre de cualquier valor que falte. La regla CORS del bucket debe listar todos los orígenes que sirven el juego: el dominio de producción, `riwi-tour.pages.dev`, `dev.riwi-tour.pages.dev` y los hosts de desarrollo local.

## Requisitos del hosting

- **HTTPS** y, por lo tanto, un backend `wss://`.
- Los `.wasm` servidos como `application/wasm`.
- Compresión (gzip o Brotli) para `.wasm`, `.js` y `.pck`, que son grandes.
- Todas las rutas de la web con respaldo a `index.html`, para que `/admin` abra al escribirla directamente.
- Ninguna cabecera especial, porque la build no usa hilos.

## Documentación

El workflow `docs` corre solo cuando un cambio toca `docs/`, `mkdocs.yml`, `requirements.txt` o el propio workflow.

- **CI.** En cada pull request hacia `dev` o `main`, y en cada push, construye el sitio con `mkdocs build --strict`, así que un enlace roto o una página faltante hace fallar la comprobación.
- **CD.** Después de un push a `main` o `dev`, lo que incluye el merge de un pull request, publica en GitHub Pages. Un sitio de Pages es un solo artefacto, así que cada despliegue construye las dos ramas: `main` es la documentación en <https://zerik-official.github.io/riwi-tour/docs/> y `dev` es una vista previa de la siguiente versión en <https://zerik-official.github.io/riwi-tour/docs/dev/>. Mientras `main` no tenga documentación, `/docs/` redirige a la vista previa de `dev`.
- **Ajustes.** GitHub Pages debe usar **GitHub Actions** como fuente, en **Settings → Pages**, y el entorno `github-pages`, en **Settings → Environments**, debe permitir despliegues desde `main` y `dev`.
