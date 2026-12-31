# RIWI Tour

RIWI Tour is an immersive web experience for the RIWI Barranquilla campus. People learn what RIWI is on a landing page, ask the fox assistant their questions, and walk through the campus in a first-person 3D tour that runs in the browser, on desktop and on mobile.

It is made of a web app and a Godot game. The web app (React and TypeScript) is the landing page, the admin dashboard and the shell that embeds the game in an `<iframe>`. The game (Godot 4.8, typed GDScript, exported to Web) is the 3D tour: it identifies each visitor with an anonymous UUID, saves where they stopped and offers to resume from there on the next visit. A backend (FastAPI, SQLAlchemy) will store that progress and the analytics; until it exists, everything falls back to the browser storage.

## Where to start

| If you want to | Read |
| --- | --- |
| Run the web app or open the game on your machine | [Getting started](getting-started.md) |
| Understand how the pieces fit | [Architecture](architecture.md) |
| Know how the visitor identity and progress are saved and synchronized | [Progress sync](progress-sync.md) |
| Work on the game, the web app or the backend | [Services](services/index.md): [game](services/godot.md), [web](services/web.md), [backend](services/backend.md) |
| Read the CI workflows or verify a change by hand | [Testing and CI](testing.md) |
| Build the game for the Web or publish the site | [Deployment](deployment.md) |
| Look up a term | [Glossary](glossary.md) |

## Contents

**Architecture**

- [Overview](architecture.md): components, communication between the web app, the game and the backend, and the startup flow of the experience.
- [Progress sync](progress-sync.md): the anonymous identity, the saved progress, the WebSocket messages, resuming and reconnecting.

**Services**

- [Services](services/index.md): the three components and their shared conventions.
- [Game (Godot)](services/godot.md), [Web app](services/web.md) and [Backend](services/backend.md): stack, structure, configuration and status of each one.

**Operations**

- [Testing and CI](testing.md): the GitHub Actions workflows, the local checks and the manual verification of the experience.
- [Deployment](deployment.md): exporting the game, injecting the backend URL and publishing the web app.

**Reference**

- [Glossary](glossary.md): product and engineering terms.

The product definition (scope, visitor journey and business rules) and the approved knowledge base of the assistant are written in Spanish, in `docs/generals/product-scope.md` and `docs/generals/riwi-knowledge-base.md`.
