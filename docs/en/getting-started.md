# Getting started

This guide installs the tools RIWI Tour needs, configures the environment, and starts the web app and the game.

## Prerequisites

| Tool | Version | Used by |
| --- | --- | --- |
| Bun | 1.1+ (CI runs 1.4.4) | `apps/web` |
| Godot | 4.7.2 (the version CI uses) | `apps/godot` |
| Godot export templates | 4.7.2, with the Web templates | Exporting the game locally; optional |
| uv | Latest | The Godot AI editor addon; optional |
| Python | 3.12+ | The documentation site; optional |
| Git | 2.40+ | Source control |

The game and the web app are independent: you can work on one without the other.

## Install Bun

If `bun` is not installed, run the official installer:

```bash
curl -fsSL https://bun.sh/install | bash
```

Reload your shell configuration and verify the installation:

```bash
source ~/.bashrc
bun --version
```

If you use Zsh, run `source ~/.zshrc` instead. If the command still cannot be found, add the Bun binary directory to your `PATH`:

```bash
echo 'export BUN_INSTALL="$HOME/.bun"' >> ~/.bashrc
echo 'export PATH="$BUN_INSTALL/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc
```

On Windows, use PowerShell:

```powershell
powershell -c "irm bun.sh/install.ps1 | iex"
```

You can also install Bun with Homebrew (`brew install oven-sh/bun/bun`) or npm (`npm install -g bun`). Verify with `bun --version` before continuing.

## Install Godot

The project targets **Godot 4.7.2** with the **GL Compatibility** renderer, which is the one that runs on the Web. Use the standard build, not the .NET one: the game is written in GDScript.

1. Download Godot 4.7.2 from the [official downloads page](https://godotengine.org/download/archive/4.7.2-stable/) for your system. It is a single executable; there is no installer.
2. Put the executable anywhere you like, and optionally add it to your `PATH` under the name `godot` to use the commands below.
3. Open it, choose **Import**, select `apps/godot/project.godot` and open the project. The first open imports the assets, so it takes longer than the following ones.

From a terminal, with `godot` on the `PATH`:

```bash
godot --path apps/godot --editor   # open the editor
godot --path apps/godot            # run the game without the editor
```

### Install the export templates

You only need them to export the game on your machine. In the editor, open **Editor → Manage Export Templates**, choose **Download and Install** and pick 4.7.2. Make sure the Web templates (`web_nothreads_*`) are among them; CI does the same on its own.

### Godot AI addon

The repository includes the [Godot AI](https://github.com/hi-godot/godot-ai) addon in `apps/godot/addons/godot_ai`. It connects an MCP client, such as Claude Code, to the running editor so it can inspect scenes and edit nodes. The game does not depend on it: it is removed from CI and excluded from the exported build.

It needs `uv` to start its Python server:

```bash
# macOS and Linux
curl -LsSf https://astral.sh/uv/install.sh | sh
```

```powershell
# Windows PowerShell
powershell -ExecutionPolicy ByPass -c "irm https://astral.sh/uv/install.ps1 | iex"
```

With the project open, check that **Project → Project Settings → Plugins → Godot AI** is enabled, then open the **Godot AI** dock and use **Configure** on your client. The addon is a third-party package: update it from its own dock instead of editing its files.

## Environment setup

1. Clone the repository and enter it:

   ```bash
   git clone https://github.com/Zerik-Official/riwi-tour
   cd riwi-tour
   ```

2. Create the environment file of each app that you will run. Both are optional, and both are ignored by Git.

   **Web app** (`apps/web/.env`):

   | Variable | Required | Description |
   | --- | --- | --- |
   | `VITE_API_URL` | No | Base URL of the REST backend. Without it, the metrics are mocked locally and the events stay in `sessionStorage`. |
   | `VITE_TURNSTILE_SITE_KEY` | No | Public site key of Cloudflare Turnstile. See [Web app](services/web.md#test-keys) for the test keys. |

   ```bash
   cp apps/web/.env.example apps/web/.env
   ```

   **Game** (`apps/godot/.env`):

   | Variable | Required | Description |
   | --- | --- | --- |
   | `RIWI_BACKEND_URL` | No | WebSocket URL of the backend, such as `ws://127.0.0.1:8765/ws/experience`. Without it, the game keeps the visitor progress in the browser storage only. |

   ```bash
   cp apps/godot/.env.example apps/godot/.env
   ```

   The `.env` file only configures the editor and the game run from it. A Web export does not contain it: the build gets the URL from the `RIWI_BACKEND_URL` repository variable, as explained in [Deployment](deployment.md#backend-url).

## Run the web app

```bash
cd apps/web
bun install
bun run dev       # development at http://localhost:5173
```

Other scripts:

```bash
bun run build     # type check and production build into dist/
bun run preview   # serve the build at http://localhost:4173
```

The route `/` is the public landing and `/admin` is the metrics dashboard. The 3D tour opens from the landing after the visitor accepts the consent notice.

The folder `apps/web/public/godot/` holds the page that the viewer loads in its `<iframe>`. Today that page is a simulator; to see the real game inside the web app, export it as described in [Deployment](deployment.md#export-the-game-locally).

## Run the game

1. Open `apps/godot` in the editor.
2. Press **F5**, or the play button. The main scene is `res://world/campus/campus_world.tscn`.

| Input | Action |
| --- | --- |
| `W` `A` `S` `D` or the arrow keys | Move |
| Mouse, after clicking the window | Look around. `Esc` releases the cursor. |
| `Space` | Jump |
| `F1` | Toggle the debug menu: weather, time, flight, destinations and status (FPS, position, UUID, connection and last save) |
| `V`, with the menu open or while flying | Fly or walk again: `W` goes where you look, `Space` goes up and `Shift` goes down |
| Left stick and the south button of a gamepad | Move and jump |
| Joystick on the left half, drag on the right half and the jump button | Touch controls; they appear only on touchscreen devices |

If you configured `RIWI_BACKEND_URL` and a backend is listening, the **Status** of the menu shows **Conectado**. Without a backend the game runs normally and shows **Sin backend**.

To try the returning visitor flow, move around for a few seconds, stop the game and run it again: a prompt offers to continue where you left off or to start over. In the editor the progress is kept in `user://local_storage.cfg`, which Godot creates under its user data folder.

## Documentation

Serve the documentation locally:

```bash
pip install -r requirements.txt
mkdocs serve
```

It is also built by the `docs` workflow with `mkdocs build --strict` on every pull request and push to `dev` and `main`, and deployed to GitHub Pages on every push to `main`, at <https://zerik-official.github.io/riwi-tour/docs/>, and to `dev`, at <https://zerik-official.github.io/riwi-tour/docs/dev/>.
