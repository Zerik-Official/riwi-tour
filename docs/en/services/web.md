# Web app

The public face of RIWI Tour: a landing page in Spanish and English, the fox assistant, the consent notice, the full-screen viewer that hosts the 3D tour, and the admin panel. The public pages are fully client-side and work without a backend. The panel needs one.

## Stack

| Piece | Choice |
| --- | --- |
| UI | React 18 and TypeScript |
| Build | Vite 6 |
| Styling | Tailwind CSS 4 |
| Routing | React Router 6 |
| Charts and icons | Recharts and lucide-react |
| 3D model of the campus | three.js |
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
    ├── pages/            # HomePage
    ├── components/       # GodotViewer, ConsentModal, RiwiAiAssistant, Navbar, carousels and sections
    ├── admin/            # Panel: session, guarded layout, pages, texts and styles
    ├── services/http.ts  # Requests to the backend and their errors
    ├── services/api.ts   # UTM capture, analytics events and the assistant
    ├── data/             # Landing content
    ├── hooks/            # Section scrolling and visibility
    └── types/            # Shared types of the analytics
```

## Routes

| Route | Content |
| --- | --- |
| `/` | The public landing: hero, pillars, tour, spaces and allies sections, the assistant and the 3D viewer. Captures `utm_source`, `utm_medium` and `utm_campaign` from the URL. |
| `/admin` | Metrics of the 3D experience: visits, duration, rooms, computers, interest form and reliability. Loaded on demand so the landing stays light on mobile browsers. It needs a session. |
| `/admin/assistant` | Metrics of the fox assistant: questions, outcomes, knowledge entries, limits and cost. It needs a session. |
| `/admin/screens` | The screens of the campus: their content, their power and the uploaded files. Only for the `admin` role. |
| `/admin/partners` | The companies of the partners wall. Only for the `admin` role. |
| `/admin/login` | The login page of the panel, protected with Turnstile. |
| Anything else | Redirects to `/`. |

## Admin panel

`admin/AdminApp.tsx` holds the routes of the panel. `AdminLayout` guards them: it renders no view and makes no admin request until `GET /admin/auth/me` confirms the session.

- **Session.** The backend keeps it in an `HttpOnly` cookie, so every admin request uses `credentials: 'include'`. The backend must answer with the exact origin of the web app and `Access-Control-Allow-Credentials: true`.
- **Expired session.** Any `401` of `adminRequest` returns to the login page with a message. After signing in, the administrator goes back to the page they were opening.
- **Login.** `POST /admin/auth/login` receives `email`, `password` and `turnstile_token`, and answers with `email`, `role` (`admin` or `analyst`) and an optional `name`. Each token is sent once. The email and the password stay in memory only.
- **Errors.** `429` disables the form until `retry_after` ends. `captcha_failed`, `captcha_unavailable`, wrong credentials and network failures have their own message. An unknown email looks the same as a wrong password.
- **Roles.** `SECTIONS`, in `AdminLayout`, says which roles can open each section. The backend is the authority.
- **Preferences.** The language and the theme of the panel are kept in `localStorage`, in `riwi_admin_locale` and `riwi_admin_theme`.

The panel needs `VITE_API_URL` and `VITE_TURNSTILE_SITE_KEY`. Without a backend it says that it is not available.

### Metrics

Both reports share `MetricsView`: date range, export and the loading, empty and error states. The panel never invents numbers.

| Endpoint | Query | Source |
| --- | --- | --- |
| `GET /admin/metrics/experience` | `from`, `to`, `device_class` | Contract of #42 |
| `GET /admin/metrics/assistant` | `from`, `to` | Proposed by the web app for #17. The backend has not confirmed it |
| `GET /admin/metrics/{report}/export` | The same as the report | Proposed by the web app. Answers with a CSV file |

- **Range.** `from` and `to` are days of Bogotá and are part of the URL of the page, so a report can be shared. The export sends the same query as the view.
- **Sample data.** When an answer has `demo: true`, the report shows a visible label.
- **Small groups.** When `suppressed` is `true`, the breakdowns are hidden to protect the visitors.
- **Privacy.** The reports carry counts only. The text of the questions is never requested.

The types are in `admin/services/metricsApi.ts`.

### Screens

`/admin/screens` shows the devices of `GET /admin/displays` (#34) grouped by room, with their content and their power. Only the `admin` role can open it.

- **Power.** A screen has its own switch and an effective state, which the backend calculates: it is off when its computer is off.
- **Changes.** A switch does not move until the backend accepts the change. The confirmation shows the new `revision` of the catalog.
- **Files.** `admin/files/inspectFile.ts` checks the real type, the weight, the size in pixels and the duration before the upload. Images: PNG, JPEG or WebP, up to 2 MB and 2048 px. Videos: Ogg Theora, up to 20 MB and 60 s.
- **Videos.** Most browsers do not play Theora, so the panel shows the name of the video in place of its picture.

The web app expects three details that #34 does not define yet: every change answers with the whole catalog, `content` carries `media_id` and `name`, and a wrong file answers `422` with `invalid_type`, `too_large` or `invalid_dimensions`.

### Partners

`/admin/partners` manages the companies of the partners wall with the endpoints of #51. Only the `admin` role can open it.

- **Logo.** The limits come from `limits` in `GET /admin/partners`. The browser checks the file with them and shows a preview before saving.
- **Order.** A card moves by dragging it or with its arrows. Both send the full list of ids to `PUT /admin/partners/order`.
- **Errors.** The `422` codes `required`, `too_long`, `already_used` and `invalid_format` appear next to their field.

The web app expects every change to answer with the same body as `GET /admin/partners`, with the new `revision`.

## The 3D viewer

1. The visitor presses the tour button and the **analytics permission** opens. The scene never loads without accepting it.
2. On acceptance, `GodotViewer` opens a full-screen dialog with an `<iframe>` that loads `/godot/index.html?utm_source=…&utm_medium=…&utm_campaign=…` and `allow="autoplay; fullscreen; gamepad"`.
3. The topbar offers to finish the tour, which opens the conversion step, or to exit it.

## The campuses section

The `sedes` section shows the four campuses on a map of Colombia. `data/campuses.ts` holds their information, and only what RIWI has confirmed: without an `address`, the section says that it is pending.

The map comes from the official cartography in `data/geo/colombia.json`. After changing it, run `node scripts/build-map.mjs` to write `colombiaPaths.ts` again.

## The model of the campus

The `maqueta` section shows a reduced model of the Barranquilla campus with three.js. `components/maquette/CampusMaquetteSection.tsx` loads it only when it comes near the screen, and shows a skeleton until it is ready.

- **Models.** `public/assets/campus/` holds the building and the furniture, exported from the scripts that build the campus of the 3D experience and compressed with meshopt.
- **Levels and rooms.** A click takes the roof off. A click on a room moves the camera inside, and scrolling walks through the whole campus along `journeyPlan.ts`.
- **Evacuation routes.** `evacuationPlan.ts` holds the routes, and the simulation shows people following them. It is illustrative and does not replace the official plan.
- **Light.** It follows the time of Barranquilla and can be changed by hand.

## Analytics and the backend

`src/services/api.ts` holds the requests of the public pages. Without `VITE_API_URL`, the web app keeps working with local data:

| Function | With `VITE_API_URL` | Without it |
| --- | --- | --- |
| `trackEvent` | Sends `POST /analytics/events` and also keeps the last 200 events in `sessionStorage` | Keeps them in `sessionStorage` only |
| `askRiwiAssistant` | `POST /assistant/chat` with a 5 second timeout | Answers with local replies by keyword |

Any network failure falls back silently: tracking never breaks the experience. `trackEvent` stores and sends nothing unless the analytics was accepted. The event types are `tour_started`, `tour_completed`, `tour_exited`, `room_viewed`, `cta_coder_clicked` and `cta_business_clicked`.

### Events of the contract

`src/services/webEvents.ts` sends the events of the [analytics contract](../analytics-contract.md) with their envelope, only after the visitor accepted the analytics. `src/services/visitIdentity.ts` gives them the identity that the game announced. Without the game, it uses `riwi_visitor_uuid`, or creates it, and a `session_id` that lives in memory. The events of `trackEvent` still use their own format.

### Analytics permission

`ConsentModal` asks only for the analytics permission. It does not cover the personal data of the interest form, which has its own authorization (`docs/generals/consent-requirements.md`).

- `services/analyticsConsent.ts` keeps the decision in `localStorage`, under the key `riwi_analytics_consent`: `granted` or `denied`.
- The decision reaches the game with `riwi:consent`. See [Page bridge](../page-bridge.md).
- Visitors can withdraw the permission with **Analytics permission**, in the footer. If the game is open, it closes.
- Rejecting deletes `riwi_visitor_uuid` and the events kept in the tab. The progress of the tour is kept.

## Interest form

**I want to be a Coder** opens `components/interest/InterestFormDialog.tsx`, which sends `POST /registrations` (#16). The form needs `VITE_API_URL` and `VITE_TERMS_VERSION`; without them, the button leads to the official site.

- **Notice.** `privacyNotice.ts` holds the text approved in [consent-requirements.md](../../generals/consent-requirements.md), next to the form. `VITE_TERMS_VERSION` is the version sent as `terms_version`. It must match that text and be a version the backend knows. `2026-01` is provisional, for local tests only.
- **Validation.** `interestForm.ts` checks the format and the minimum age of 18. The backend has the last word: each `422` code has its own message next to the field. When it rejects the version, the form keeps the data and asks to reload the page.
- **Privacy.** The data lives in memory only. `visitor_uuid` is sent only when the analytics was accepted. The events carry the campus or the error codes, never personal data.
- **Retries.** Network failures, `429` and `503` keep the data. A person who was already registered sees the same message as a new one.

The types are written by hand in `registrationApi.ts`, because the backend does not publish `/registrations` in its OpenAPI document yet.

## Bot protection with Turnstile

`TurnstileWidget` shows a [Cloudflare Turnstile](https://developers.cloudflare.com/turnstile/) challenge and returns a token. The login page of the panel uses it; no public page does. The Cloudflare script is downloaded only when the component is rendered, so load the page that uses it with `lazy`, as `/admin` does.

The widget alone protects nothing: the backend must validate every token with Cloudflare.

```tsx
const turnstile = useRef<TurnstileWidgetHandle>(null);

<TurnstileWidget
  ref={turnstile}
  action="admin_login"
  locale={locale}
  onVerify={setToken}
  onExpire={() => setToken(null)}
  onError={() => setToken(null)}
/>
```

A token is valid once and for 5 minutes. After every failed submit, clear it and call `turnstile.current?.reset()` to get another one. An expired token is replaced automatically and reaches `onVerify`.

### Create the widget

1. In the Cloudflare dashboard, open **Turnstile** and add a widget in **Managed** mode.
2. Add the hostnames: `localhost`, the development host and the production host, without protocol or port.
3. Save the **site key**, which is public, as the `TURNSTILE_SITE_KEY` repository variable in GitHub. The Deploy workflow passes it to the build as `VITE_TURNSTILE_SITE_KEY`. On your machine, set `VITE_TURNSTILE_SITE_KEY` in `apps/web/.env`.
4. Store the **secret key** only in the backend, as `TURNSTILE_SECRET_KEY`. Never use the `VITE_` prefix for it: everything with that prefix ends up in the bundle.

### Test keys

Cloudflare publishes keys that work on any host, including `localhost`:

| Site key | Behavior |
| --- | --- |
| `1x00000000000000000000AA` | Always passes |
| `2x00000000000000000000AB` | Always blocks |
| `3x00000000000000000000FF` | Forces an interactive challenge |

They return a dummy token that only the [test secret keys](https://developers.cloudflare.com/turnstile/troubleshooting/testing/) accept, so never deploy them to production. With `bun run dev`, the page `/dev/turnstile` tries each key, language and theme and lists the callbacks. That route is not part of the build.

### Content security policy

The app does not serve a CSP today. If one is added, it needs:

```
script-src https://challenges.cloudflare.com;
frame-src https://challenges.cloudflare.com;
```

`connect-src 'self'` is needed only if the pre-clearance mode is turned on.

### Troubleshooting

In development the component shows the error code under the message.

| Code | Cause and solution |
| --- | --- |
| `missing_site_key` | `VITE_TURNSTILE_SITE_KEY` was empty at build time. Set it and restart the server or build again. |
| `script_failed`, `load_timeout` | A content blocker, the network or the CSP blocks `challenges.cloudflare.com`. Allow it and retry. |
| `110100`, `110110`, `400020`, `400070` | The site key is wrong, does not exist or is disabled. |
| `110200` | The hostname is not in the list of the widget. Add it in Cloudflare. |
| `110600`, `110620` | The challenge or the interaction timed out. Retry. |
| `200100` | The clock of the device is wrong, or the page is an old cached copy. |
| `200500` | The challenge frame could not load. Check blockers and `frame-src`. |
| `300…`, `600…` | The challenge failed. Retry, or try another browser or network. |
| `timeout-or-duplicate` (backend) | The token expired or was already used. Reset the widget before submitting again. |

## Configuration

| Variable | Description |
| --- | --- |
| `VITE_API_URL` | Base URL of the REST backend, without a trailing slash. Read at build time and embedded in the bundle, so it never holds secrets. |
| `VITE_TURNSTILE_SITE_KEY` | Public site key of the Turnstile widget. Without it, `TurnstileWidget` shows an error and never returns a token. |
| `VITE_TERMS_VERSION` | Version of the published privacy notice of the interest form. Without it, the form is not offered. |

## Scripts

```bash
bun install
bun run dev       # Vite dev server at http://localhost:5173
bun run build     # tsc --noEmit and vite build into dist/
bun run preview   # serve dist/ at http://localhost:4173
```

There is no linter and no test suite yet; the type check is part of the build.
