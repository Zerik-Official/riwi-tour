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

1. The page opens with the experience filling the window, and the game starts loading right away in an `<iframe>` with `/godot/index.html?utm_source=…&utm_medium=…&utm_campaign=…`. The **analytics permission** is shown over it, unless the visitor already accepted it.
2. On acceptance, the visitor enters the tour. Visitors who cancel see the page, and the game stays loaded but hidden.
3. **See the website** or `Esc` show the page, with the game in its frame. **Back to the experience** returns to the same point. The `<iframe>` is never mounted again between the two views.
4. The topbar also offers to finish the tour, which opens the conversion step.

The experience only opens like this on the first visit of each tab (`services/visitState.ts`). A reload shows the page. If the visitor was inside the experience, `ResumeDialog` offers to resume it; the game then asks whether to continue from the saved position or to start over. Browsers only allow real fullscreen after a click, so visitors who already accepted see the experience filling the window.

If the visitor picks another graphics quality before entering, the game loads again with it.

## Analytics and the backend

`src/services/api.ts` is the only place that talks to the backend. Without `VITE_API_URL`, the web app keeps working with local data:

| Function | With `VITE_API_URL` | Without it |
| --- | --- | --- |
| `trackEvent` | Sends `POST /analytics/events` and also keeps the last 200 events in `sessionStorage` | Keeps them in `sessionStorage` only |
| `fetchMetrics` | `GET /analytics/metrics?range=7d`, `30d` or `all` | Returns mock metrics after a short simulated delay |
| `askRiwiAssistant` | `POST /assistant/chat` with a 5 second timeout | Answers with local replies by keyword |

Any network failure falls back silently: tracking never breaks the experience. `trackEvent` stores and sends nothing unless the analytics was accepted. The event types are `tour_started`, `tour_completed`, `tour_exited`, `room_viewed`, `cta_coder_clicked` and `cta_business_clicked`.

### Analytics permission

`ConsentModal` asks only for the analytics permission. It does not cover the personal data of the interest form, which has its own authorization (`docs/generals/consent-requirements.md`).

- `services/analyticsConsent.ts` keeps the decision in `localStorage`, under the key `riwi_analytics_consent`: `granted` or `denied`.
- The decision reaches the game with `riwi:consent`. See [Page bridge](../page-bridge.md).
- Visitors can withdraw the permission with **Analytics permission**, in the footer. If the game is open, it closes.
- Rejecting deletes `riwi_visitor_uuid` and the events kept in the tab. The progress of the tour is kept.

## Bot protection with Turnstile

`TurnstileWidget` shows a [Cloudflare Turnstile](https://developers.cloudflare.com/turnstile/) challenge and returns a token. It is ready for the admin login; no public page uses it yet. The Cloudflare script is downloaded only when the component is rendered, so load the page that uses it with `lazy`, as `/admin` does.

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

## Scripts

```bash
bun install
bun run dev       # Vite dev server at http://localhost:5173
bun run build     # tsc --noEmit and vite build into dist/
bun run preview   # serve dist/ at http://localhost:4173
```

There is no linter and no test suite yet; the type check is part of the build.
