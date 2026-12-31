<h1 align="center">
  RIWI Barranquilla Campus — Immersive 3D Experience
</h1>

<p align="center">
  <img src="https://img.shields.io/badge/React-20232A?style=for-the-badge&logo=react&logoColor=61DAFB">
  <img src="https://img.shields.io/badge/TypeScript-3178C6?style=for-the-badge&logo=typescript&logoColor=white">
  <img src="https://img.shields.io/badge/Vite-646CFF?style=for-the-badge&logo=vite&logoColor=white">
  <img src="https://img.shields.io/badge/Tailwind_CSS-06B6D4?style=for-the-badge&logo=tailwindcss&logoColor=white">
  <img src="https://img.shields.io/badge/Bun-111111?style=for-the-badge&logo=bun&logoColor=white">
  <img src="https://img.shields.io/badge/Godot-478CBF?style=for-the-badge&logo=godotengine&logoColor=white">
  <img src="https://img.shields.io/badge/FastAPI-009485?style=for-the-badge&logo=fastapi&logoColor=white">
  <img src="https://img.shields.io/badge/SQLAlchemy-D71F00?style=for-the-badge&logo=sqlalchemy&logoColor=white">
</p>

<p align="center">
  <img src=".github/preview.en.png" alt="RIWI Barranquilla Campus immersive 3D experience preview" />
</p>

<p align="center">
  <a href="./README.es.md">Español</a> | <strong>English</strong>
</p>

An immersive landing page for the RIWI Barranquilla campus: a first-person 3D tour served
through an isolated `<iframe>`, a partner carousel with real logos, and an analytics dashboard
at `/admin`. The web app is fully client-side and works with mocked metrics until the REST
backend is connected.

## Tech stack

| Component | Stack | Responsibility |
| --- | --- | --- |
| `apps/web` | React 18, TypeScript, Vite 6, Tailwind CSS v4, React Router 6, Recharts, lucide-react, Bun | Public landing, admin dashboard, UTM capture and Godot iframe |
| `apps/godot` | Godot 4, GDScript, Web (HTML5) export | First-person 3D campus tour, readable from the web app via `JavaScriptBridge` / `postMessage` |
| `apps/backend` | FastAPI, Python, SQLAlchemy | Analytics REST API: event ingestion and aggregated metrics |
| Delivery | Vite static build, Godot Web export | Client-side deployment; the web app consumes the REST API when `VITE_API_URL` is set |

The Godot project is written in GDScript so it can be exported to Web and embedded in the
React app. The backend uses SQLAlchemy as its ORM foundation; the web app falls back to local
mock data when the API is not configured.

## Repository structure

```
riwi-experiencia-inmersiva/
├── apps/
│   ├── web/                   # React + TypeScript + Vite
│   │   ├── public/godot/      # Godot Web export destination (currently a simulator)
│   │   ├── public/assets/     # Figma assets and RIWI logos
│   │   ├── public/colaboradores/  # Partner logos
│   │   └── src/               # components, pages, data, services, hooks, types
│   ├── godot/                 # Godot 4.8 project (GDScript) — Web export
│   └── backend/               # FastAPI + SQLAlchemy service (not implemented yet)
├── docs/
│   ├── en/                    # English technical documentation
│   └── es/                    # Spanish technical documentation
├── .github/                   # CI workflows, scripts and README preview images
├── mkdocs.yml                 # Documentation site
├── README.md                  # English overview
└── README.es.md               # Spanish overview
```

`apps/godot/` holds the 3D experience prototype: first-person movement, touch controls, the
anonymous visitor identity and saving and resuming progress. `apps/backend/` only reserves
the folder until the service is built; the game works without it.

## Requirements

- Bun 1.1+ (package manager and runtime for the web app)
- Godot 4.8 with the Web export templates (to run and build the 3D tour)
- Python 3.12+ (to run the FastAPI backend)

## Getting started

From the web app folder:

```bash
cd apps/web
bun install
bun run dev      # development → http://localhost:5173
bun run build    # type check + production build (dist/)
bun run preview  # serves the build at http://localhost:4173
```

Copy `apps/web/.env.example` to `apps/web/.env` and set `VITE_API_URL` to connect the REST
backend. Without that variable, metrics are mocked locally and events are kept in
`sessionStorage`.

## Documentation

The technical documentation lives in [`docs/`](docs/README.md), in English and Spanish, and is
published at <https://zerik-official.github.io/riwi-tour/docs/>. Start with
[Getting started](docs/en/getting-started.md) to install Bun and Godot and run both apps.

## Routes

- `/` — Public experience; captures `utm_source`, `utm_medium` and `utm_campaign` from the URL.
- `/admin` — Metrics dashboard: KPIs, per-room funnel, social/QR traffic, geographic table,
  date filter (7 / 30 days / all) and **Export CSV** (UTF-8 BOM, `;` separator).

## Godot Web export

1. Export the Godot 4 project from `apps/godot/` to Web (HTML5).
2. Replace the contents of `apps/web/public/godot/` with the exported `index.html` and all of
   its assets (`*.js`, `*.wasm`, `*.pck`, images), keeping `/godot/index.html` reachable.
3. No React changes are needed: `GodotViewer.tsx` already loads
   `/godot/index.html?utm_source=…&utm_medium=…&utm_campaign=…` in an iframe with
   `allow="autoplay; fullscreen; gamepad"`.
4. In GDScript, read the UTM parameters with `JavaScriptBridge` (`window.location.search`) or
   listen for `postMessage` events (`riwi:godot_ready`, `riwi:room_viewed`).
5. Serve `.wasm` files as `application/wasm` and add COOP/COEP headers if the build uses threads.

## Analytics API

The planned FastAPI service in `apps/backend/` exposes:

- `POST /analytics/events` — anonymous event ingestion (room view, tour start, consent).
- `GET /analytics/metrics?range=7d|30d|all` — aggregated data for the `/admin` dashboard.

SQLAlchemy models will back both endpoints; the web app only needs `VITE_API_URL` to use them.

## UTM deep links (Instagram / TikTok / QR)

```
https://your-domain/?utm_source=instagram&utm_medium=story&utm_campaign=feria_barranquilla
https://your-domain/?utm_source=qr_feria&utm_medium=afiche&utm_campaign=feria_barranquilla
```

## Compliance

Anonymous metrics only: time per room, UTM source and approximate city, without storing full
IP addresses (Colombian Law 1581 of 2012). The consent modal is mandatory before opening the
3D scene.
