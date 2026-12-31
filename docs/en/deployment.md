# Deployment

CI builds both apps on every change. The **Deploy** workflow publishes the web app and the game to Cloudflare, and the documentation is deployed to GitHub Pages on `main` and `dev`. This page explains how the game is exported and deployed, how it learns the backend URL, and what the static hosting must provide.

## How it fits together

```mermaid
flowchart LR
    src["apps/godot"] --> ci["Godot Web Build<br/>GitHub Actions"]
    var["RIWI_BACKEND_URL<br/>repository variable"] --> ci
    ci --> artifact["Web export artifact<br/>index.html, .js, .wasm, .pck"]
    artifact --> pub["apps/web/public/godot/"]
    pub --> build["bun run build<br/>dist/"]
    build --> host["Static hosting<br/>HTTPS"]
```

The web app is a static bundle, and the game is a set of static files inside it, served from `/godot/index.html`. Publishing the site is publishing `apps/web/dist/` to any static host.

## Backend URL

An exported game cannot read `apps/godot/.env`: Godot ignores hidden files when it packs a build. The URL travels as a project setting instead.

1. Define the repository variable `RIWI_BACKEND_URL` in GitHub, under **Settings → Secrets and variables → Actions → Variables**, or with the CLI:

   ```bash
   gh variable set RIWI_BACKEND_URL --body "wss://api.example.com/ws/experience"
   ```

   It is a **variable, not a secret**, because the value ends up in the exported game and is visible to anyone.

2. The step **Configure backend URL** of the Godot Web Build workflow runs `godot-set-backend-url.sh` before the export. If the variable is set, the script validates that it is a `ws://` or `wss://` URL with no spaces or quotes and appends a `[riwi]` section with `backend_url` to `project.godot` of the CI checkout. It fails if the section already exists.
3. At runtime the game uses `apps/godot/.env` if it exists, which is the local development case, and otherwise the `riwi/backend_url` project setting.

If the variable is empty, the script does nothing and the build runs with local storage only. Use a `wss://` URL: the site is served over HTTPS and browsers block `ws://` from it.

## Backend image

The **Backend CI** workflow publishes the backend as a container image in the GitHub registry on every push to `dev` and `main` that changes `apps/backend`: `ghcr.io/<owner>/riwi-tour-backend`, with the name of the branch and `sha-<commit>` as tags. The image is only published after the tests pass and after it has started against a real database.

Where it runs is not decided yet, so nothing deploys it to a server. Any host that runs containers needs:

- `DATABASE_URL` and `CORS_ORIGINS`, described in `apps/backend/.env.example`. `PORT` is optional and defaults to 8000.
- `alembic upgrade head`, run with the same image before each new version starts.
- `/health` as the health check: it answers 200 when the database is reachable and 503 otherwise.

## Export the game on CI

The **Godot Web Build** workflow exports the game on every relevant change and uploads the result as the artifact `godot-web-<commit>`, kept for 7 days. It can also be started by hand from the **Actions** tab.

The export is configured by the preset that `godot-export-web.sh` writes, because `export_presets.cfg` is not versioned:

- **Threads are disabled.** The build runs on hosts that cannot send the cross-origin isolation headers, such as GitHub Pages, and no COOP or COEP headers are needed.
- **Textures are compressed for desktop and mobile**, so the same build runs on phones.
- **The Godot AI addon, the tests and the source models are excluded** from the package. The source models are the ones only the Blender scripts read; the game draws those of `props/packed`.
- **The loading screen is branded.** The splash image is `apps/godot/ui/splash/riwi_splash.png`, set with the `application/boot_splash` project settings, and the progress bar is styled with `.github/scripts/godot-web-loading.css`, which the script injects into the page with the `html/head_include` option.

## Export the game locally

Install the Godot 4.8 export templates first; see [Getting started](getting-started.md#install-the-export-templates).

```bash
GODOT=/path/to/godot bash .github/scripts/godot-export-web.sh apps/godot build/web
```

The script writes `export_presets.cfg` into `apps/godot`, which Git ignores, and produces `index.html`, `index.js`, `index.wasm`, `index.pck` and the support files of the engine in `build/web`.

To see the game inside the web app, replace the contents of `apps/web/public/godot/` with that output and keep `index.html` reachable at `/godot/index.html`. No change in React is needed.

To try the exported game on its own, serve the folder over HTTP; opening the file directly does not work.

```bash
cd build/web && python -m http.server 8000
```

A local page is served over `http`, so there a `ws://` URL is allowed.

## Desktop and Android builds

The **Godot App Builds** workflow exports the game for Windows and Linux (x86_64), each as a single file that carries the game package, and a signed APK for 64-bit Android phones. Started by hand from the **Actions** tab, it only uploads the artifacts `godot-desktop-<commit>` and `godot-android-<commit>`. Pushing a version tag also publishes a GitHub release with the three files:

```bash
git tag v0.2.0 && git push origin v0.2.0
```

The tag must look like `v1.2.3`: `godot-set-version.sh` writes it into `application/config/version`, and the game compares that value with the last release.

- **Updates.** When it starts, the game asks the GitHub API for the last release. If it is newer, it offers to update: it downloads the new file, checks it against the SHA-256 that GitHub publishes, replaces itself and opens again. If something fails, the current game stays as it was. The code is in `apps/godot/experience/update/`. Android does not let a game replace itself: there the game opens the download, and the visitor installs the APK over the current one without uninstalling it.
- **File names.** `riwi-tour-windows-x86_64.exe`, `riwi-tour-linux-x86_64` and `riwi-tour-android.apk` are the names the game looks for, so a release must keep them.
- **First start.** The desktop files are not signed, so Windows shows a SmartScreen warning. On Linux the file needs `chmod +x`. Android asks for permission to install apps from the browser.
- **Backend.** They receive `RIWI_BACKEND_URL` like the web build. Nothing is sent before the visitor accepts the analytics in the [first screen](services/godot.md#first-screen-of-the-installed-game).
- **Android permissions.** Godot writes the `AndroidManifest.xml` from the export preset, so nothing is edited by hand. The game declares internet access and vibration, for the joystick. Neither asks the visitor anything.
- **Android signature.** The APK is signed with the keystore of the secrets `ANDROID_KEYSTORE_BASE64` and `ANDROID_KEYSTORE_PASSWORD`, with the alias `riwi-tour`. Android only accepts an update with the same signature, the same package name (`com.zerikofficial.riwitour`) and a higher version code, which comes from the tag: `v1.2.3` is 10203. Keep a copy of the keystore outside GitHub, because a secret cannot be read back.

To export the desktop builds locally, with the export templates of both platforms installed:

```bash
GODOT=/path/to/godot bash .github/scripts/godot-export-desktop.sh apps/godot build/desktop
```

## Deploy to Cloudflare

The **Deploy** workflow publishes the web app and the game on every push to `dev` and `main`, and it can be started by hand from the **Actions** tab. `main` is the production site at <https://riwi-tour.zerikapi.site>; `dev` is published as a preview of the same Cloudflare Pages project.

```mermaid
flowchart LR
    godot["Godot Web export"] --> split["godot-cdn.py prepare"]
    split -->|"index.wasm, index.pck<br/>named by SHA-256"| r2["R2 bucket<br/>riwi-tour-assets"]
    split -->|"light files + redirects"| web["bun run build"]
    web --> pages["Cloudflare Pages<br/>riwi-tour"]
    pages -.->|"302 redirect"| r2
```

Cloudflare Pages rejects files above 25 MiB, and the engine binary and the game package are larger. The workflow therefore splits the export:

- **Light files** (`index.html`, `index.js`, the audio worklets and icons) go into `apps/web/public/godot/` and are published by Pages with the web app.
- **Heavy files** (`index.wasm` and `index.pck`) are uploaded to the R2 bucket as `game/objects/<sha256>.<ext>`, with an immutable cache lifetime. A file whose hash is already in the bucket is not uploaded again.
- A generated `_redirects` file sends `/godot/index.wasm` and `/godot/index.pck` to the hashed CDN URL, so the engine keeps requesting them from the same origin and the browser follows the redirect to `https://riwi-tour-cdn.zerikapi.site`. The CDN answers with the CORS headers configured on the bucket.
- Each deployment writes a manifest to `game/releases/<branch>/`. After a successful deployment, objects that none of the newest five releases of any branch reference, and that are older than seven days, are deleted. Keeping several releases lets a browser that still has an older page open keep downloading its files.

### Run it by hand

Open **Actions → Deploy → Run workflow**, pick the branch to build and set:

- **target**: `preview` publishes to the `dev` preview of Pages; `production` is accepted only when the workflow runs on `main`.
- **publish**: turn it off for a dry run that exports the game, splits it and builds the web app without uploading or deploying anything.

A manual preview run from any branch lets the pipeline be tested before it is merged. Pull requests that change the workflow, its scripts or the Godot setup action run the dry run automatically.

### Configuration

| Name | Kind | Value |
| --- | --- | --- |
| `CLOUDFLARE_API_TOKEN` | Secret | Account API token with **Cloudflare Pages: Edit** on the account. |
| `CLOUDFLARE_ACCOUNT_ID` | Secret | Cloudflare account identifier. |
| `R2_ACCESS_KEY_ID`, `R2_SECRET_ACCESS_KEY` | Secrets | R2 token with **Object Read & Write**, limited to the `riwi-tour-assets` bucket. |
| `CLOUDFLARE_PAGES_PROJECT` | Variable | `riwi-tour`. |
| `R2_BUCKET` | Variable | `riwi-tour-assets`. |
| `CDN_BASE_URL` | Variable | `https://riwi-tour-cdn.zerikapi.site`. |
| `RIWI_BACKEND_URL` | Variable | Optional, see [Backend URL](#backend-url). |

The first step of the workflow fails with the name of any missing value. The bucket CORS rule must list every origin that serves the game: the production domain, `riwi-tour.pages.dev`, `dev.riwi-tour.pages.dev` and the local development hosts.

## Hosting requirements

- **HTTPS**, and therefore a `wss://` backend.
- `.wasm` served as `application/wasm`.
- Compression (gzip or Brotli) for `.wasm`, `.js` and `.pck`, which are large.
- Every route of the web app falling back to `index.html`, so `/admin` opens when typed directly.
- No special headers, because the build does not use threads.

## Documentation

The `docs` workflow runs only when a change touches `docs/`, `mkdocs.yml`, `requirements.txt` or the workflow itself.

- **CI.** On every pull request to `dev` or `main`, and on every push, it builds the site with `mkdocs build --strict`, so a broken link or a missing page fails the check.
- **CD.** After a push to `main` or `dev`, which includes the merge of a pull request, it publishes to GitHub Pages. A Pages site is a single artifact, so every deployment builds both branches: `main` is the documentation at <https://zerik-official.github.io/riwi-tour/docs/> and `dev` is a preview of the next version at <https://zerik-official.github.io/riwi-tour/docs/dev/>. While `main` has no documentation yet, `/docs/` redirects to the `dev` preview.
- **Settings.** GitHub Pages must use **GitHub Actions** as its source, under **Settings → Pages**, and the `github-pages` environment, under **Settings → Environments**, must allow deployments from both `main` and `dev`.
