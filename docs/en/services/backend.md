# Backend

The backend is **not implemented in this repository yet**. `apps/backend/` only reserves the folder, and the person who builds it owns it. This page records what the game and the web app expect from it, so both sides can be developed against the same contract.

## Planned stack

FastAPI, SQLAlchemy and WebSockets, with a single service that exposes both interfaces below.

## What the game needs

A WebSocket endpoint, `/ws/experience`, for the session and the analytics of the experience: sessions, heartbeats and events, defined in the issues *analytics: define the event contract, sessions and play time* (#11), *backend: handle experience sessions, heartbeats and events over the WebSocket* (#41) and *backend: bootstrap the FastAPI service with SQLAlchemy and the experience WebSocket* (#26). The backend **stores no visitor progress**: the progress lives only in the browser (see [Progress sync](../progress-sync.md)).

Requirements that come from the deployment, not from the protocol:

- Reachable over `wss://`, because the web app is served over HTTPS.
- It accepts the origin of the web app in the `Origin` header of the handshake, since both live in different environments.
- It never needs credentials from the game: the UUID is the only identifier.

## What the web app needs

An analytics API, used when `VITE_API_URL` is set:

| Endpoint | Purpose |
| --- | --- |
| `POST /analytics/events` | Anonymous event ingestion: room view, tour start and completion, consent, calls to action |
| `GET /admin/metrics/experience`, `GET /admin/metrics/assistant` | Aggregated data for the panel, described in [Web app](web.md#metrics) |
| `POST /assistant/chat` | Optional: answers of the fox assistant. The web app has local replies as a fallback |

The metrics are anonymous: time per room, UTM source and approximate city, without storing full IP addresses.

## Developing the game without it

The game runs without a backend and keeps the progress in the browser storage. To exercise the WebSocket as the analytics stories add it, run any throwaway server that implements the messages of the issues above and point `RIWI_BACKEND_URL` at it in `apps/godot/.env`. Such a server is a testing tool and does not belong in the repository.
