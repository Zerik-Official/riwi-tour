# Services

RIWI Tour is made of three components that are built and tested separately. The game and the web app live in this repository; the backend is planned and owned by a different person.

| Component | Stack | Responsibility | Folder | Port (local) |
| --- | --- | --- | --- | --- |
| [Game](godot.md) | Godot 4.8, typed GDScript, Web export | First-person 3D tour, visitor identity, saving and resuming progress | `apps/godot` | None; run from the editor |
| [Web app](web.md) | React 18, TypeScript, Vite 6, Tailwind CSS 4, Bun | Landing page, assistant, consent, dashboard, and the viewer that embeds the game | `apps/web` | `5173` (dev), `4173` (preview) |
| [Backend](backend.md) | FastAPI, SQLAlchemy, WebSockets (planned) | Stores the progress and the analytics | `apps/backend` | Not defined yet |

## Shared conventions

- **English in the code, Spanish for the visitor.** Identifiers, documentation comments and logs are in English. Every text the visitor reads is in Spanish, or in Spanish and English on the landing page.
- **Documentation comments, not narration.** GDScript uses `##` blocks, TypeScript uses JSDoc blocks. Ordinary comments are kept for non-obvious details.
- **Configuration from the environment.** Each app reads optional settings from its own `.env` file, with a `.env.example` next to it; see [Getting started](../getting-started.md#environment-setup). A missing setting is never an error: the app falls back to a local behavior.
- **Failures never reach the visitor.** A backend that does not answer must not break the experience: the web app falls back to mock data and the game to local storage.
- **Conventional Commits and pull requests to `dev`.** Commits are small, logical and described as `type(scope): description`. Pull requests target `dev`; `main` receives releases.
