# Testing and CI

Only the backend has an **automated test suite in CI**. Changes are validated by five GitHub Actions workflows that build and parse the code and test the backend, and by a manual verification of the experience flow. Each workflow runs on every pull request and push to `dev` and `main`; all of them except Web CI only when the change touches their files.

## Workflows

| Workflow | Trigger paths | Steps |
| --- | --- | --- |
| Web CI | Every pull request and push | Installs Bun 1.4.4, runs `bun install --frozen-lockfile` and `bun run build`, which type checks and builds the app |
| Godot Check | `apps/godot/**`, the Godot scripts and workflow | Downloads Godot 4.8, imports the project and parses every GDScript file outside `addons/` with `--check-only`, failing on any parse or compile error |
| Godot Web Build | `apps/godot/**`, the Godot scripts and workflow, or a manual run | Imports the project, writes the backend URL, exports the Web build and uploads it as an artifact kept for 7 days |
| Godot App Builds | A `v*` tag, changes to its scripts or to the updater, or a manual run | Exports the game for Windows, Linux and Android; a tag also publishes the release, see [Deployment](deployment.md#desktop-and-android-builds) |
| Backend CI | `apps/backend/**` and its workflow | Lints the backend and runs its tests against PostgreSQL 16. Then it builds the image of `apps/backend/Dockerfile`, applies the migrations with it and waits for its `/health`. A push to `dev` or `main` also publishes the image, see [Deployment](deployment.md#backend-image) |
| docs | `docs/**`, `mkdocs.yml`, `requirements.txt` | `mkdocs build --strict`, and deployment to GitHub Pages on `main` and `dev` |

The Godot workflows share the scripts in `.github/scripts/`:

| Script | Purpose |
| --- | --- |
| `godot-prepare-project.sh` | Removes the Godot AI plugin entry and its autoload from `project.godot`, so CI never starts its server, and runs the first import. The import of Godot sometimes hangs, so it is started again after 3 minutes, up to three times |
| `godot-check-scripts.sh` | Parses each script and prints one `OK` line per file |
| `godot-set-backend-url.sh` | Writes `RIWI_BACKEND_URL` into the project settings; see [Deployment](deployment.md#backend-url) |
| `godot-export-web.sh` | Writes the Web export preset, which is not versioned, and exports a release build without threads and without the Godot AI addon |
| `godot-export-desktop.sh` | Writes the Windows and Linux presets and exports one file for each |
| `godot-set-android-sdk.sh` | Tells Godot where the Java and Android SDK of the runner are |
| `godot-export-android.sh` | Writes the Android preset and exports a signed APK |
| `godot-export-filter.sh` | List of the files that no exported build carries |
| `godot-set-version.sh` | Writes the version of a release tag into the project settings |

The keystore that signs the APK is stored in two secrets, see [Deployment](deployment.md#desktop-and-android-builds).

## Local checks

```bash
# Web app: type check and production build
cd apps/web && bun run build

# Game: parse every script, with GODOT pointing to the executable
GODOT=/path/to/godot bash .github/scripts/godot-check-scripts.sh apps/godot

# Documentation
mkdocs build --strict
```

Run the game check from the repository root. It leaves `project.godot` untouched, unlike the prepare script, which edits it and is meant for CI only.

## Verifying the experience by hand

The startup flow depends on the browser storage, so it is verified by playing it. The debug overlay (`F1`) and the console show the UUID, the last save and the lines prefixed with `[Experience]`.

| # | Scenario | Expected |
| --- | --- | --- |
| 1 | First visit | The visitor starts at the respawn point with no prompt, a UUID is created and the first position is saved at once |
| 2 | Walk and turn, then wait a few seconds | New progress is saved only after moving or turning; the overlay shows the time since the last save |
| 3 | Reload and choose **Continuar** | The visitor returns to the saved position, yaw and camera pitch |
| 4 | Reload and choose **Empezar de nuevo** | The visitor starts at the respawn point and the new start replaces the old progress |
| 5 | Raise `application/config/version` and reload | Only **Empezar de nuevo** is offered, with the message about the previous version |

On a phone, also check that the touch controls appear, that the prompt buttons can be tapped and that dragging on the right half turns the camera.
