# Web app

The public face of RIWI Tour: a landing page in Spanish and English, the fox assistant, the consent notice, the full-screen viewer that hosts the 3D tour, and the analytics dashboard. It is fully client-side and works without a backend, using mock data.

## Stack

| Piece | Choice |
| --- | --- |
| UI | React 18 and TypeScript |
| Build | Vite 6 |
| Styling | Tailwind CSS 4 |
| Routing | React Router 6 |
| Charts and icons | Recharts and lucide-react |
| Package manager and runtime | Bun |

## Structure

```
apps/web/
├── index.html
├── .env.example
├── public/
│   ├── godot/            # What the viewer loads: a simulator today, the game export later
│   ├── assets/           # Figma assets and RIWI logos
│   └── colaboradores/    # Partner logos
└── src/
    ├── App.tsx           # Routes
    ├── pages/            # HomePage and AdminDashboard
    ├── components/       # GodotViewer, ConsentModal, RiwiAiAssistant, Navbar, carousels and sections
    ├── services/api.ts   # UTM capture, analytics events, metrics and the assistant
    ├── data/             # Landing content and mock metrics
    ├── hooks/            # Section scrolling and visibility
    └── types/            # Shared types of the analytics
```

## Routes

| Route | Content |
| --- | --- |
| `/` | The public landing: hero, pillars, tour, spaces and allies sections, the assistant and the 3D viewer. Captures `utm_source`, `utm_medium` and `utm_campaign` from the URL. |
| `/admin` | The metrics dashboard: KPIs, per-room funnel, traffic by source, geographic table, a 7 days, 30 days or all time filter and CSV export. Loaded on demand so the landing stays light on mobile browsers. |
| Anything else | Redirects to `/`. |

The dashboard has no authentication yet. The business rules require authorization before showing real data, so that must exist before it is connected to a real backend.

## The 3D viewer

1. The visitor presses the tour button and the **consent notice** (Colombian Law 1581 of 2012) opens. The scene never loads without acceptance.
2. On acceptance, `GodotViewer` opens a full-screen dialog with an `<iframe>` that loads `/godot/index.html?utm_source=…&utm_medium=…&utm_campaign=…` and `allow="autoplay; fullscreen; gamepad"`.
3. The topbar offers to finish the tour, which opens the conversion step, or to exit it.

## Analytics and the backend

`src/services/api.ts` is the only place that talks to the backend. Without `VITE_API_URL`, the web app keeps working with local data:

| Function | With `VITE_API_URL` | Without it |
| --- | --- | --- |
| `trackEvent` | Sends `POST /analytics/events` and also keeps the last 200 events in `sessionStorage` | Keeps them in `sessionStorage` only |
| `fetchMetrics` | `GET /analytics/metrics?range=7d`, `30d` or `all` | Returns mock metrics after a short simulated delay |
| `askRiwiAssistant` | `POST /assistant/chat` with a 30 second timeout | Shows the safe "unavailable" message, or local demo replies when `VITE_ASSISTANT_DEMO=true` |

A tracking or metrics failure is silent and never breaks the experience. An assistant failure shows a safe message with a button to try again. The event types are `tour_started`, `tour_completed`, `tour_exited`, `consent_accepted`, `room_viewed`, `cta_coder_clicked` and `cta_business_clicked`.

## Configuration

| Variable | Description |
| --- | --- |
| `VITE_API_URL` | Base URL of the REST backend, without a trailing slash. Read at build time and embedded in the bundle, so it never holds secrets. |
| `VITE_ASSISTANT_DEMO` | `true` enables the local keyword replies of the assistant when there is no `VITE_API_URL`. They are not validated, so it is for demos only. The `dev` deployment turns it on; production never does. |

## Scripts

```bash
bun install
bun run dev       # Vite dev server at http://localhost:5173
bun run build     # tsc --noEmit and vite build into dist/
bun run preview   # serve dist/ at http://localhost:4173
```

There is no linter and no test suite yet; the type check is part of the build.
