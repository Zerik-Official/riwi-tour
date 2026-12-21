# Game (Godot)

The 3D tour of the campus. It is a Godot 4.7 project written in typed GDScript, rendered with the GL Compatibility renderer so it runs on the Web, with Jolt as the physics engine.

## Status

The game walks **the streets around the RIWI Barranquilla campus**: Calle 40 and Carrera 50 with their facades and the L-shaped campus lot under construction. Beside it stands the **Fábrica de Cultura**, built from its architectural drawings: the visitor can go in through its open gate, cross the plaza and climb the red spiral stair to every floor. Both models are generated in Blender and imported as GLBs with their collision meshes. The visitor identity, the progress saving and the resume prompt are implemented; rooms, the analytics events and the guide are not.

## Structure

```
apps/godot/
├── project.godot
├── .env.example                      # RIWI_BACKEND_URL for local development
├── actors/visitor/                   # First-person visitor
│   ├── visitor.gd / .tscn            # CharacterBody3D: gravity, walking, jumping, place_at()
│   ├── visitor_look.gd               # Mouse and touch look
│   └── visitor_movement_settings.*   # Tunable resource
├── experience/                       # Identity, progress and backend
│   ├── analytics/                    # AnalyticsSession: consent, UUID, session id and backend connection
│   ├── bridge/                       # PageBridge, PageMessage and LayoutController: talk to the web page
│   ├── experience_session.gd         # Orchestrates the progress and the startup flow
│   ├── uuid_v4.gd                    # Generates and validates UUID v4 values
│   ├── session_context.gd            # Data shared by the startup states
│   ├── states/                       # choosing and active
│   ├── visitor_identity.gd           # Visitor UUID kept in the browser
│   ├── visitor_progress.gd           # Immutable progress snapshot
│   ├── progress_store.gd             # Saves the progress
│   ├── browser_storage.gd            # localStorage on the Web, a file elsewhere
│   ├── backend_connection.gd         # WebSocket with reconnection, for the analytics stories
│   └── environment_config.gd         # .env and project setting lookup
├── state_machine/                    # Reusable StateMachine and State
├── ui/
│   ├── touch_controls/               # Joystick, look area and jump button
│   ├── debug_overlay/                # F1 overlay
│   ├── resume_prompt/                # Resume or restart
│   └── ui_translations.gd            # Spanish and English texts
├── world/
│   ├── campus/                       # campus_world.tscn, the main scene
│   ├── exterior/                     # exterior_level.tscn and the riwi_exterior.glb model
│   ├── fabrica/                      # fabrica_level.tscn and the fabrica_cultura.glb model
│   ├── quality/                      # Lighter rendering profile for touch devices
│   └── effects/sun_flare/            # Lens flare when looking at the sun
└── addons/                           # sky_3d, virtual_joystick_DX, godot_ai
```

The main scene, `world/campus/campus_world.tscn`, contains the sky, the streets, the Fábrica, the `SunFlare`, the `Visitor`, the `TouchControls`, the `ResumePrompt`, the `ExperienceSession`, the `PageBridge`, the `LayoutController`, the `AnalyticsSession` and the `DebugOverlay`. Its script only connects them to each other.

## Visitor

`Visitor` is a `CharacterBody3D` with a camera on its head. It reads the actions `move_forward`, `move_back`, `move_left`, `move_right` and `jump`, so the keyboard, a gamepad and the touch controls all drive it the same way.

- `place_at(target, yaw, pitch)` teleports the visitor, applies the view and stops any movement. The pitch is clamped to the configured limit. The session uses it to restore progress.
- `camera_pitch` exposes the up and down angle of the camera.
- `apply_touch_look(drag)` forwards a touch drag to the camera.

The movement is tuned in `visitor_movement_settings.tres`, a `VisitorMovementSettings` resource. Its defaults:

| Setting | Default | Meaning |
| --- | --- | --- |
| `walk_speed` | 3.5 m/s | Top walking speed |
| `acceleration` / `deceleration` | 18 / 22 m/s² | How fast it reaches or loses the speed |
| `gravity_scale` | 1.0 | Multiplier of the project gravity |
| `jump_velocity` | 4.5 m/s | Vertical speed of a jump |
| `mouse_sensitivity` | 0.0025 rad/px | Mouse look |
| `touch_sensitivity` | 0.005 rad/px | Touch look |
| `max_pitch_degrees` | 80° | Up and down limit of the camera |

## Input

| Action | Default bindings |
| --- | --- |
| `move_forward`, `move_back`, `move_left`, `move_right` | `W` `S` `A` `D`, the arrow keys, and the left stick |
| `jump` | `Space` and the south button of a gamepad |
| `toggle_debug` | `F1` |
| `ui_cancel` | `Esc` releases the mouse cursor |

On desktop, a click on the game captures the mouse for looking around. On a touchscreen the mouse is never captured and the `TouchControls` layer appears: a virtual joystick on the left half, a look area on the right half and a jump button in the corner, sized from the shortest side of the screen so they adapt to phones and tablets.

On the web the engine computes the drag of a finger against the previous position of whichever finger came first in the browser event, so with the joystick and the look finger moving together the camera jumped toward the joystick. `TouchLookArea` therefore tracks the position of its own finger and computes the delta itself. On desktop, the page asks for the pointer lock with `unadjustedMovement`, which avoids the sudden large mouse movements that Chrome on Windows sometimes reports under pointer lock, and falls back to a plain pointer lock where it is not supported.

## Experience layer

`ExperienceSession` is the entry point of everything related to the visitor. It exposes the phase of the startup, the time of the last save and the current room, and emits `progress_captured` and `phase_changed`. It exports `capture_interval` and the two change tolerances, which are the values described in [Progress sync](../progress-sync.md).

`AnalyticsSession` owns the visitor UUID, the session id and the backend connection, and creates them only after the page reports the analytics consent. The page and the game talk through the [Page bridge](../page-bridge.md).

The startup flow, the data and the messages are documented in [Architecture](../architecture.md#startup-flow) and [Progress sync](../progress-sync.md).

### State machine

`StateMachine` runs one `State` at a time. A state never switches states itself: it emits `transition_requested` and the machine performs the switch, calling `exit()` on the old state and `enter()` on the new one. Use it for any flow with more than two states.

### UI

| Scene | Layer | Purpose |
| --- | --- | --- |
| `TouchControls` | 1 | Touch input; visible only on touchscreens |
| `DebugOverlay` | 100 | `F1`, or the bug button of the expanded experience in the `dev` deploys: FPS, position, rotation, camera pitch, room, UUID and time since the last save |
| `ResumePrompt` | 90 | The full-screen **Continuar** / **Empezar de nuevo** choice |

All the text shown to the visitor is in Spanish.

## Render quality

The Sky3D shader reads the time and the sun direction, so Godot redraws its radiance map every frame, and the glow and the lens flare add full-screen passes. Some phone GPUs lose the WebGL context or crash while they draw it. `world/quality/render_quality.gd` applies one of three profiles when the world starts:

| Profile | What it draws |
| --- | --- |
| High | Everything: Sky3D with clouds and the day cycle, glow and lens flare. |
| Medium | Sky3D is replaced by Godot's procedural sky, a gradient with the sun. The day stops at the current time, the sun keeps its shadows, and the glow, the reflections and the lens flare are off. |
| Low | Like medium, but with a flat sky colour and without sun shadows. |

The profile comes, in order, from `?quality=low|medium|high` in the URL of the game, from the `riwi_graphics_quality` key of `localStorage`, and from the device: touch devices start in medium and everything else in high. The page and the game share the origin, so the landing page writes that key: the consent dialog lets the visitor choose the quality before entering, and the gear button of the expanded experience changes it and reloads the game. Both advise lowering it when the experience closes, turns black or runs slowly.

The export script also injects `.github/scripts/godot-web-recovery.js` into the page. It caps the pixel ratio (1.5 on touch devices and 1 in the low profile), and when the browser loses the WebGL context it sets `riwi_graphics_quality` to `low`, reloads once and, if it happens again, shows a notice with the name of the GPU and a "Reintentar" button. When the browser has WebGL2 disabled, which Chrome does after the GPU fails several times, it explains that the browser has to be closed and opened again.

## Configuration

| Setting | Where | Effect |
| --- | --- | --- |
| `RIWI_BACKEND_URL` | `apps/godot/.env` | WebSocket URL of the backend while working in the editor. It wins over the project setting. |
| `riwi/backend_url` | Project settings | The URL of an exported build, written by the build workflow. See [Deployment](../deployment.md#backend-url). |
| `application/config/version` | Project settings | The **experience version**. Raise it when a change makes saved positions invalid, such as a new level layout; visitors with older progress will then only be offered to start over. |

Without a URL, the game never tries to connect.

## Conventions

The rules for this project are in `.agents/AGENTS.md`. The ones that shape the code:

- Type every variable, constant, parameter, return value and signal parameter.
- Files in `snake_case`, `class_name` in `PascalCase`, private state with a `_` prefix. Expose behavior through small typed methods.
- Document public APIs and non-obvious behavior with `##` blocks, in English. Never use `"""` strings.
- Prefer composition and signals over deep inheritance. Group scripts by domain and keep each scene next to its script.
- Build scenes and resources with the Godot MCP tools when possible instead of editing `.tscn` and `.tres` by hand.
- The Sky3D addon rewrites its time of day into the scene every time the editor saves `campus_world.tscn`. Review the diff of that file and revert the noise before committing.

## Addons

| Addon | Purpose |
| --- | --- |
| Sky3D | Day and night sky and lighting |
| Virtual Joystick DX | The on-screen joystick of the touch controls |
| Godot AI | Editor tooling for MCP clients. Editor only: CI removes it before importing and the export excludes it |
