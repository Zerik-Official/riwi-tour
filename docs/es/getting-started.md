# Primeros pasos

Esta guía instala las herramientas que necesita RIWI Tour, configura el entorno y arranca la web y el juego.

## Requisitos previos

| Herramienta | Versión | Usada por |
| --- | --- | --- |
| Bun | 1.1+ (el CI usa 1.4.4) | `apps/web` |
| Godot | 4.7.2 (la versión que usa el CI) | `apps/godot` |
| Plantillas de exportación de Godot | 4.7.2, con las de Web | Exportar el juego en local; opcional |
| uv | La última | El addon Godot AI del editor; opcional |
| Python | 3.12+ | El sitio de documentación; opcional |
| Git | 2.40+ | Control de versiones |

El juego y la web son independientes: puedes trabajar en uno sin el otro.

## Instalar Bun

Si `bun` no está instalado, ejecuta el instalador oficial:

```bash
curl -fsSL https://bun.sh/install | bash
```

Recarga la configuración de tu shell y verifica la instalación:

```bash
source ~/.bashrc
bun --version
```

Si usas Zsh, ejecuta `source ~/.zshrc`. Si el comando sigue sin encontrarse, agrega el directorio de binarios de Bun al `PATH`:

```bash
echo 'export BUN_INSTALL="$HOME/.bun"' >> ~/.bashrc
echo 'export PATH="$BUN_INSTALL/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc
```

En Windows, usa PowerShell:

```powershell
powershell -c "irm bun.sh/install.ps1 | iex"
```

También puedes instalar Bun con Homebrew (`brew install oven-sh/bun/bun`) o con npm (`npm install -g bun`). Verifica con `bun --version` antes de continuar.

## Instalar Godot

El proyecto usa **Godot 4.7.2** con el renderizador **GL Compatibility**, que es el que funciona en Web. Usa la versión estándar, no la .NET: el juego está escrito en GDScript.

1. Descarga Godot 4.7.2 desde la [página oficial de descargas](https://godotengine.org/download/archive/4.7.2-stable/) para tu sistema. Es un único ejecutable; no hay instalador.
2. Déjalo donde prefieras y, si quieres usar los comandos de abajo, agrégalo al `PATH` con el nombre `godot`.
3. Ábrelo, elige **Importar**, selecciona `apps/godot/project.godot` y abre el proyecto. La primera apertura importa los assets, así que tarda más que las siguientes.

Desde una terminal, con `godot` en el `PATH`:

```bash
godot --path apps/godot --editor   # abrir el editor
godot --path apps/godot            # ejecutar el juego sin el editor
```

### Instalar las plantillas de exportación

Solo las necesitas para exportar el juego en tu máquina. En el editor, abre **Editor → Administrar plantillas de exportación**, elige **Descargar e instalar** y selecciona 4.7.2. Comprueba que estén las de Web (`web_nothreads_*`); el CI hace lo mismo por su cuenta.

### Addon Godot AI

El repositorio incluye el addon [Godot AI](https://github.com/hi-godot/godot-ai) en `apps/godot/addons/godot_ai`. Conecta un cliente MCP, como Claude Code, con el editor abierto para inspeccionar escenas y editar nodos. El juego no depende de él: el CI lo elimina y la build exportada lo excluye.

Necesita `uv` para iniciar su servidor de Python:

```bash
# macOS y Linux
curl -LsSf https://astral.sh/uv/install.sh | sh
```

```powershell
# Windows PowerShell
powershell -ExecutionPolicy ByPass -c "irm https://astral.sh/uv/install.ps1 | iex"
```

Con el proyecto abierto, comprueba que **Proyecto → Configuración del proyecto → Plugins → Godot AI** esté activado, abre el dock **Godot AI** y usa **Configure** en tu cliente. El addon es un paquete de terceros: actualízalo desde su propio dock en lugar de editar sus archivos.

## Configuración del entorno

1. Clona el repositorio y entra en él:

   ```bash
   git clone https://github.com/Zerik-Official/riwi-tour
   cd riwi-tour
   ```

2. Crea el archivo de entorno de cada app que vayas a ejecutar. Ambos son opcionales y Git los ignora.

   **App web** (`apps/web/.env`):

   | Variable | Obligatoria | Descripción |
   | --- | --- | --- |
   | `VITE_API_URL` | No | URL base del backend REST. Sin ella, las métricas son simuladas en local y los eventos se quedan en `sessionStorage`. |
   | `VITE_TURNSTILE_SITE_KEY` | No | Site key pública de Cloudflare Turnstile. Consulta las claves de prueba en [Aplicación web](services/web.md#claves-de-prueba). |

   ```bash
   cp apps/web/.env.example apps/web/.env
   ```

   **Juego** (`apps/godot/.env`):

   | Variable | Obligatoria | Descripción |
   | --- | --- | --- |
   | `RIWI_BACKEND_URL` | No | URL WebSocket del backend, como `ws://127.0.0.1:8765/ws/experience`. Sin ella, el juego guarda el progreso del visitante solo en el almacenamiento del navegador. |

   ```bash
   cp apps/godot/.env.example apps/godot/.env
   ```

   El `.env` solo configura el editor y el juego ejecutado desde él. Una exportación Web no lo contiene: la build toma la URL de la variable de repositorio `RIWI_BACKEND_URL`, como se explica en [Despliegue](deployment.md#url-del-backend).

## Ejecutar la web

```bash
cd apps/web
bun install
bun run dev       # desarrollo en http://localhost:5173
```

Otros scripts:

```bash
bun run build     # verificación de tipos y build de producción en dist/
bun run preview   # sirve el build en http://localhost:4173
```

La ruta `/` es la landing pública y `/admin` el panel de métricas. El tour 3D se abre desde la landing después de que el visitante acepte el aviso de consentimiento.

La carpeta `apps/web/public/godot/` contiene la página que el visor carga en su `<iframe>`. Hoy esa página es un simulador; para ver el juego real dentro de la web, expórtalo como se describe en [Despliegue](deployment.md#exportar-el-juego-en-local).

## Ejecutar el juego

1. Abre `apps/godot` en el editor.
2. Pulsa **F5** o el botón de reproducir. La escena principal es `res://world/campus/campus_world.tscn`.

| Entrada | Acción |
| --- | --- |
| `W` `A` `S` `D` o las flechas | Moverse |
| Ratón, tras hacer clic en la ventana | Mirar alrededor. `Esc` libera el cursor. |
| `Espacio` | Saltar |
| `F1` | Mostrar u ocultar el menú de depuración: clima, hora, vuelo, destinos y estado (FPS, posición, UUID, conexión y último guardado) |
| `V`, con el menú abierto o en vuelo | Volar o volver a caminar: `W` avanza hacia donde miras, `Espacio` sube y `Shift` baja |
| Stick izquierdo y botón inferior de un mando | Moverse y saltar |
| Joystick en la mitad izquierda, arrastre en la derecha y botón de salto | Controles táctiles; solo aparecen en dispositivos con pantalla táctil |

Si configuraste `RIWI_BACKEND_URL` y hay un backend escuchando, el **Estado** del menú muestra **Conectado**. Sin backend el juego funciona con normalidad y muestra **Sin backend**.

Para probar el flujo de un visitante que regresa, muévete unos segundos, detén el juego y ejecútalo otra vez: un aviso ofrece continuar donde lo dejaste o empezar de nuevo. En el editor el progreso se guarda en `user://local_storage.cfg`, que Godot crea en su carpeta de datos de usuario.

## Documentación

Sirve la documentación en local:

```bash
pip install -r requirements.txt
mkdocs serve
```

También la construye el workflow `docs` con `mkdocs build --strict` en cada pull request y push a `dev` y `main`, y la despliega en GitHub Pages en cada push a `main`, en <https://zerik-official.github.io/riwi-tour/docs/>, y a `dev`, en <https://zerik-official.github.io/riwi-tour/docs/dev/>.
