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
│   ├── experience_session.gd         # Orchestrates the session and the startup flow
│   ├── session_context.gd            # Data shared by the startup states
│   ├── states/                       # resolving, choosing and active
│   ├── visitor_identity.gd           # UUID v4
│   ├── visitor_progress.gd           # Immutable progress snapshot
│   ├── progress_store.gd             # Saves the progress
│   ├── browser_storage.gd            # localStorage on the Web, a file elsewhere
│   ├── backend_connection.gd         # WebSocket with reconnection
│   └── environment_config.gd         # .env and project setting lookup
├── state_machine/                    # Reusable StateMachine and State
├── ui/
│   ├── touch_controls/               # Joystick, look area and jump button
│   ├── debug_overlay/                # F1 overlay
│   ├── resume_prompt/                # Resume or restart
│   └── connection_indicator/         # "Sin conexión" banner
├── world/
│   ├── campus/                       # campus_world.tscn, the main scene
│   ├── exterior/                     # exterior_level.tscn and the riwi_exterior.glb model
│   ├── fabrica/                      # fabrica_level.tscn and the fabrica_cultura.glb model
│   ├── environment/                  # Day cycle and weather synced with Barranquilla, and the rain
│   ├── quality/                      # Rendering profiles, from the richest to the lightest
│   └── effects/sun_flare/            # Lens flare when looking at the sun
└── addons/                           # sky_3d, virtual_joystick_DX, godot_ai
```

The main scene, `world/campus/campus_world.tscn`, contains the sky, the streets, the Fábrica, the `EnvironmentSync`, the `RainEffect`, the `SunFlare`, the `Visitor`, the `TouchControls`, the `ResumePrompt`, the `ConnectionIndicator`, the `ExperienceSession` and the `DebugOverlay`. Its script only connects them to each other.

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

`ExperienceSession` is the entry point of everything related to the visitor. It exposes the visitor UUID, the connection status, the time of the last save and the current room, emits `progress_captured` and `connection_status_changed`, and offers `retry_connection()`. It exports `capture_interval`, `restore_timeout` and the two change tolerances, which are the values described in [Progress sync](../progress-sync.md).

The startup flow, the data and the messages are documented in [Architecture](../architecture.md#startup-flow) and [Progress sync](../progress-sync.md).

### State machine

`StateMachine` runs one `State` at a time. A state never switches states itself: it emits `transition_requested` and the machine performs the switch, calling `exit()` on the old state and `enter()` on the new one. Use it for any flow with more than two states.

### UI

| Scene | Layer | Purpose |
| --- | --- | --- |
| `TouchControls` | 1 | Touch input; visible only on touchscreens |
| `DebugOverlay` | 100 | `F1`, or the bug button of the expanded experience in the `dev` deploys: FPS, position, rotation, camera pitch, room, UUID, connection status, time since the last save, and the state of the sky (local time, phase, weather condition and the result of the last refresh) |
| `ConnectionIndicator` | 80 | Banner shown while the backend is unreachable, with a **Reintentar** button |
| `ResumePrompt` | 90 | Full-screen loading message and the **Continuar** / **Empezar de nuevo** choice |

All the text shown to the visitor is in Spanish.

## Render quality

The Sky3D shader reads the time and the sun direction, so Godot redraws its radiance map every frame, and the glow and the lens flare add full-screen passes. Some phone GPUs lose the WebGL context or crash while they draw it. `world/quality/render_quality.gd` applies one of three profiles when the world starts:

| Profile | What it draws |
| --- | --- |
| High | Everything: Sky3D with clouds and the day cycle, glow and lens flare. |
| Medium | Sky3D is replaced by Godot's procedural sky, a gradient with the sun. The sun keeps its shadows, and the glow, the reflections and the lens flare are off. The day cycle and the weather are driven by plain colour values, see [Day cycle and weather](#day-cycle-and-weather). |
| Low | Like medium, but with a flat sky colour and without sun shadows. |

The profile comes, in order, from `?quality=low|medium|high` in the URL of the game, from the `riwi_graphics_quality` key of `localStorage`, and from the device: touch devices start in medium and everything else in high. The page and the game share the origin, so the landing page writes that key: the consent dialog lets the visitor choose the quality before entering, and the gear button of the expanded experience changes it and reloads the game. Both advise lowering it when the experience closes, turns black or runs slowly.

The export script also injects `.github/scripts/godot-web-recovery.js` into the page. It caps the pixel ratio (1.5 on touch devices and 1 in the low profile), and when the browser loses the WebGL context it sets `riwi_graphics_quality` to `low`, reloads once and, if it happens again, shows a notice with the name of the GPU and a "Reintentar" button. When the browser has WebGL2 disabled, which Chrome does after the GPU fails several times, it explains that the browser has to be closed and opened again.

## Day cycle and weather

The campus shows the real moment of Barranquilla: its day or night and its weather. `EnvironmentSync` (in `world/environment/`) owns the behavior and `RenderQuality` decides how much of it each device can afford. Time and weather are visual only: nothing in this code touches the visitor, the camera, the movement or the saved progress, and the rain particles have no collision.

### Data flow

1. The game starts at once with a **clear day at the device time converted to America/Bogota** (UTC-5, no daylight saving). It never waits for the backend.
2. `EnvironmentClient` asks `GET /experience/environment` (issue #54) in the background. The address is the origin of the backend WebSocket URL with `ws` turned into `http` and `wss` into `https`, so `wss://api.example.com/ws/experience` becomes `https://api.example.com/experience/environment`. The experience never calls a weather provider, and the build holds no provider key or URL. Without a backend URL only the default state runs.
3. It polls every 5 minutes (`poll_seconds`, never less than 60 s). A failed attempt logs **one** warning and is retried after 60 s.
4. Each answer sets the day clock to `local_time` (minus the age of a cached answer when the device clock agrees with `generated_at`) and starts a fade to the new weather. The clock then runs in real time on its own, so a failure leaves the experience on the last known state and its own clock.

`DayClock` never jumps: a correction moves it along the shortest way round the day at one clock hour per second, so a drift is invisible and a different time zone is a quick sweep of the sky. `WeatherBlend` fades between two `WeatherProfile` values over 8 seconds.

The response is used defensively: a `weather` that is `null`, has an unknown `condition` or is `stale` for more than 3 hours keeps the last valid condition (or the clear default). A response without a usable `local_time` is treated as a failed attempt. Only `condition` drives the look; the other weather numbers are not used yet.

### Phases and conditions

The look is a continuous function of the local hour, the sunrise and the sunset, so night, dawn, day and dusk blend into each other and never cut. The phase shown in the overlay comes from the clock (dawn and dusk last 45 minutes on each side of the sunrise and the sunset), and the overlay also shows the phase the backend reported.

| Condition | Clouds | Light | Fog | Rain |
| --- | --- | --- | --- | --- |
| `clear` | Clear-day baseline of the scene | Full | Baseline | None |
| `partly_cloudy` | More cover | Slightly dimmer | Baseline | None |
| `cloudy` | Almost covered, greyer | About half | Baseline | None |
| `fog` | Covered | Dim | Thick, short view | None |
| `drizzle` | Covered | Dim | Light haze | Light |
| `rain` | Covered, dark | Dimmer | Haze | Medium |
| `heavy_rain` | Covered, darker | Very dim | More haze | Heavy |
| `thunderstorm` | Covered, darkest | Very dim | More haze | Heavy, plus a lightning flash every 5 to 16 seconds |

The numbers live in `WeatherCatalog`, the single source of truth. The clear day is the look the exterior was tuned with (AgX, fog 0.0015, the sun flare), and the other conditions only move away from it.

### Per quality profile

| Profile | Sky and light | Rain particles at the heaviest rain |
| --- | --- | --- |
| High | Sky3D follows the data: it gets the Barranquilla latitude, longitude and time zone, the clock sets its time, and the weather changes its cloud coverage, light energy, exposure and sun disk. The weather fog is the built-in fog of the `Environment`. The sun flare fades under cloud. | 2400 |
| Medium | The procedural sky takes its colours from `SkyPalette`, greyed and dimmed by the weather. One directional light follows `SunPath` and becomes the moon at night. Fog is the built-in fog. | 700 |
| Low | Same as medium, with a flat background colour and no sun shadows. | 220, simulated at 30 fps |

Medium and Low never run a shader that reads the time: the colours and the light are recomputed on the CPU four times per second, or at 30 Hz while the weather fades or lightning flashes. The rain is a `GPUParticles3D` of velocity-aligned quads that follows the camera, never a full-screen pass. The weather is scaled down on phones, not removed.

### Forcing a state

A forced state shows any phase and condition without waiting for the real weather. It freezes the clock, never contacts the backend, and the overlay says it is forced. The value is a list with one phase (`night`, `dawn`, `day`, `dusk`) and one condition, in any order; a missing half keeps the current one.

| Where | How |
| --- | --- |
| Web | `?env=night,rain` in the URL of the game or of the page that embeds it (both share the origin) |
| Editor or desktop | `--env=night,rain` as a user argument (`godot --path apps/godot -- --env=night,rain`), or `RIWI_ENV=night,rain` in `apps/godot/.env` |

The forced hours are 22:00 for `night`, 06:15 for `dawn`, 10:30 for `day` and 17:24 for `dusk`.

### Decisions

- **Real time.** The day cycle runs in real time with the real clock as the starting point. The previous cycle of 120 minutes per day is gone. A faster demo cycle can be added later without touching the data flow.
- **No rain audio yet.** The experience has no sound, so none was added.
- **Campus lights.** Street lights and windows switching on at night wait for the models of the sede.
- **Low.** Low keeps the weather in colour, fog and a light rain instead of dropping it.
- **Wet ground.** Not done: it would need changes to the materials of the GLB models.
- **Rain under roofs.** The particles are not occluded, so rain also falls inside covered areas such as the Fábrica.
- **Sunrise and sunset.** Sky3D computes its own sun from the astronomy of the city, so on the high tier the sun can differ from the backend's sunrise and sunset by some minutes. The other tiers follow the backend values.

## Configuration

| Setting | Where | Effect |
| --- | --- | --- |
| `RIWI_BACKEND_URL` | `apps/godot/.env` | WebSocket URL of the backend while working in the editor. It wins over the project setting. |
| `RIWI_ENV` | `apps/godot/.env` | Forces a phase and a condition, for example `night,rain`, see [Forcing a state](#forcing-a-state). |
| `riwi/backend_url` | Project settings | The URL of an exported build, written by the build workflow. See [Deployment](../deployment.md#backend-url). |
| `application/config/version` | Project settings | The **experience version**. Raise it when a change makes saved positions invalid, such as a new level layout; visitors with older progress will then only be offered to start over. |

Without a URL, the game never tries to connect and the sky runs on the device clock with a clear day.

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
