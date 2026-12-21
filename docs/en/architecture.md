# Architecture

## Components

```mermaid
flowchart LR
    visitor["Visitor<br/>browser"]
    subgraph web["Web app (React + TypeScript)"]
        landing["Landing and /admin"]
        viewer["GodotViewer<br/>iframe"]
    end
    game["Game<br/>Godot 4.7 Web export"]
    backend["Backend (planned)<br/>FastAPI + SQLAlchemy"]
    storage[("localStorage")]

    visitor --> landing
    landing --> viewer
    viewer -- "loads /godot/index.html?utm_*" --> game
    game -- "uuid and progress" --> storage
    game -. "WebSocket /ws/experience" .-> backend
    landing -. "REST /analytics/*" .-> backend
```

Dotted lines are connections to the backend, which is not part of the repository yet. Without it, the web app uses mock metrics and the game keeps the progress in `localStorage`.

| Component | Responsibility | Owns |
| --- | --- | --- |
| Web app | Landing page, fox assistant, consent notice, analytics dashboard, and the viewer that hosts the game | The UTM parameters and the analytics events of the session |
| Game | First-person 3D tour, visitor identity, saving and resuming progress | The visitor UUID and the saved progress in the browser |
| Backend | Stores the sessions and the analytics (planned); never the visitor progress | The database |

## Communication

- The web app embeds the game in a full-screen `<iframe>` and passes the UTM parameters in the query string of `/godot/index.html`. The game is isolated from the React app on purpose: it never runs in the same page.
- The game and the web app share the browser origin, so they share `localStorage`. The game uses the keys `riwi_visitor_uuid` and `riwi_visitor_progress`.
- The game will talk to the backend over a WebSocket for the session and the analytics, using JSON messages; the progress never leaves the browser, see [Progress sync](progress-sync.md). The web app talks to the backend over REST.
- The simulator page in `apps/web/public/godot/index.html` sends `postMessage` events (`riwi:godot_ready`, `riwi:room_viewed`) to its parent. The real game does not send them yet.

## The game

The game is a single Godot project organized by domain. Each scene sits next to its script, and files are named after the class they define.

| Folder | Content |
| --- | --- |
| `actors/visitor/` | The first-person visitor: movement, look, and the tunable settings resource |
| `experience/` | Identity, progress, storage, the WebSocket connection and the session that ties them together |
| `experience/states/` | The states of the startup flow |
| `state_machine/` | The reusable `StateMachine` and `State` classes |
| `ui/` | Touch controls, debug overlay and resume prompt |
| `world/` | The main scene and the exterior streets model |
| `addons/` | Third-party plugins: Sky3D, Virtual Joystick DX and Godot AI |

Design decisions:

- **Composition and signals.** Small classes with one responsibility. Children notify upward with signals and parents command downward with typed method calls.
- **State machines for flows.** Flows with more than two states use `StateMachine` and `State` nodes, never boolean flags. The startup flow is one.
- **Local first.** Losing the connection never interrupts the visit. Progress is stored in the browser on every change and never needs the backend.
- **Typed GDScript** with `##` documentation comments, English identifiers and Spanish text for the player.

## Startup flow

When the level loads, `ExperienceSession` loads or creates the visitor identity and runs the startup flow as a state machine of two states.

```mermaid
stateDiagram-v2
    [*] --> choosing
    choosing --> active: resume or restart chosen
    choosing --> active: nothing to resume
    active --> active: sample every 2 s
```

| State | What it does |
| --- | --- |
| `choosing` | Freezes the visitor. With no saved progress, starts at the respawn point. Otherwise shows the prompt **Continuar** or **Empezar de nuevo**. Progress saved by another version of the experience can only be restarted. |
| `active` | Unfreezes the visitor and places them at the chosen start. Samples the visitor every 2 seconds, and stores each change in the browser. |

The details of the data and the messages are in [Progress sync](progress-sync.md).

## Logging

The game prints short, prefixed lines to the console: `[Experience]` for the session. In a Web build they are visible in the browser console.
