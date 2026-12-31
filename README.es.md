<h1 align="center">
  Sede RIWI Barranquilla — Experiencia Inmersiva 3D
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
  <img src=".github/preview.es.png" alt="Vista previa de la experiencia inmersiva 3D de la sede RIWI Barranquilla" />
</p>

<p align="center">
  <strong>Español</strong> | <a href="./README.md">English</a>
</p>

Landing inmersiva de la sede RIWI Barranquilla: recorrido 3D en primera persona servido en un
`<iframe>` aislado, carrusel de aliados con logos reales y panel de analítica en `/admin`. La
app web es 100% client-side y funciona con métricas simuladas hasta conectar el backend REST.

## Stack tecnológico

| Componente | Stack | Responsabilidad |
| --- | --- | --- |
| `apps/web` | React 18, TypeScript, Vite 6, Tailwind CSS v4, React Router 6, Recharts, lucide-react, Bun | Landing pública, panel admin, captura de UTMs e iframe de Godot |
| `apps/godot` | Godot 4, GDScript, exportación Web (HTML5) | Recorrido 3D en primera persona, legible desde la web vía `JavaScriptBridge` / `postMessage` |
| `apps/backend` | FastAPI, Python, SQLAlchemy | API REST de analítica: ingesta de eventos y métricas agregadas |
| Entrega | Build estático de Vite, exportación Web de Godot | Despliegue client-side; la web consume la REST cuando se define `VITE_API_URL` |

El proyecto de Godot está escrito en GDScript para poder exportarse a Web e incrustarse en la
app React. El backend usa SQLAlchemy como base ORM; la app web cae a datos simulados locales
cuando la API no está configurada.

## Estructura del repositorio

```
riwi-experiencia-inmersiva/
├── apps/
│   ├── web/                   # React + TypeScript + Vite
│   │   ├── public/godot/      # Destino de la exportación Web de Godot (hoy: simulador)
│   │   ├── public/assets/     # Assets de Figma y logos de RIWI
│   │   ├── public/colaboradores/  # Logos de aliados
│   │   └── src/               # components, pages, data, services, hooks, types
│   ├── godot/                 # Proyecto Godot 4.8 (GDScript) — exportación Web
│   └── backend/               # Servicio FastAPI + SQLAlchemy (aún sin implementar)
├── docs/
│   ├── en/                    # Documentación técnica en inglés
│   └── es/                    # Documentación técnica en español
├── .github/                   # Workflows de CI, scripts e imágenes de preview de los README
├── mkdocs.yml                 # Sitio de documentación
├── README.md                  # Resumen en inglés
└── README.es.md               # Resumen en español
```

`apps/godot/` contiene el prototipo de la experiencia 3D: movimiento en primera persona,
controles táctiles, la identidad anónima del visitante y el guardado y reanudación del
progreso. `apps/backend/` solo reserva la carpeta hasta que se construya el servicio; el
juego funciona sin él.

## Requisitos

- Bun 1.1+ (gestor de paquetes y runtime de la app web)
- Godot 4.8 con las plantillas de exportación Web (para ejecutar y compilar el recorrido 3D)
- Python 3.12+ (para ejecutar el backend FastAPI)

## Puesta en marcha

Desde la carpeta de la app web:

```bash
cd apps/web
bun install
bun run dev      # desarrollo → http://localhost:5173
bun run build    # verificación de tipos + build de producción (dist/)
bun run preview  # sirve el build en http://localhost:4173
```

Copia `apps/web/.env.example` a `apps/web/.env` y define `VITE_API_URL` para conectar el
backend REST. Sin esa variable, las métricas son simuladas locales y los eventos se guardan en
`sessionStorage`.

## Documentación

La documentación técnica está en [`docs/`](docs/README.md), en inglés y español, y se publica
en <https://zerik-official.github.io/riwi-tour/docs/>. Empieza por
[Primeros pasos](docs/es/getting-started.md) para instalar Bun y Godot y ejecutar ambas apps.

## Rutas

- `/` — Experiencia pública; captura `utm_source`, `utm_medium` y `utm_campaign` de la URL.
- `/admin` — Panel de métricas: KPIs, embudo por sala, tráfico por red social/QR, tabla
  geográfica, filtro de fechas (7 / 30 días / histórico) y **Exportar CSV** (BOM UTF-8, `;`).

## Exportación Web de Godot

1. Exporta a Web (HTML5) el proyecto Godot 4 desde `apps/godot/`.
2. Reemplaza el contenido de `apps/web/public/godot/` con el `index.html` exportado y todos sus
   assets (`*.js`, `*.wasm`, `*.pck`, imágenes), conservando la ruta `/godot/index.html`.
3. No se requiere cambio en React: `GodotViewer.tsx` ya carga
   `/godot/index.html?utm_source=…&utm_medium=…&utm_campaign=…` en un iframe con
   `allow="autoplay; fullscreen; gamepad"`.
4. En GDScript, lee los UTM con `JavaScriptBridge` (`window.location.search`) o escucha eventos
   `postMessage` (`riwi:godot_ready`, `riwi:room_viewed`).
5. Sirve los `.wasm` con MIME `application/wasm` y cabeceras COOP/COEP si el build usa hilos.

## API de analítica

El servicio FastAPI previsto en `apps/backend/` expone:

- `POST /analytics/events` — ingesta anónima de eventos (visita a sala, inicio del recorrido, consentimiento).
- `GET /analytics/metrics?range=7d|30d|all` — datos agregados para el panel `/admin`.

Los modelos SQLAlchemy darán soporte a ambos endpoints; la web solo necesita `VITE_API_URL`.

## Deep links con UTM (Instagram / TikTok / QR)

```
https://tu-dominio/?utm_source=instagram&utm_medium=story&utm_campaign=feria_barranquilla
https://tu-dominio/?utm_source=qr_feria&utm_medium=afiche&utm_campaign=feria_barranquilla
```

## Cumplimiento

Métricas anónimas: tiempo por sala, origen UTM y ciudad aproximada, sin almacenar direcciones
IP completas (Ley 1581 de 2012). El modal de consentimiento es obligatorio antes de abrir la
escena 3D.
