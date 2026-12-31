# Game (Godot)

The 3D tour of the campus. It is a Godot 4.8 project written in typed GDScript, rendered with the GL Compatibility renderer so it runs on the Web (the Android app uses the [Mobile renderer](#renderer-of-the-android-app)), with Jolt as the physics engine.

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
│   ├── startup/                      # StartupWatch, CrashReport and RenderWarmup: how the installed game opens
│   ├── update/                       # GameUpdater: offers and installs the new versions of the installed game
│   ├── experience_session.gd         # Orchestrates the progress and the startup flow
│   ├── uuid_v4.gd                    # Generates and validates UUID v4 values
│   ├── session_context.gd            # Data shared by the startup states
│   ├── states/                       # choosing and active
│   ├── visitor_identity.gd           # Visitor UUID kept in the browser
│   ├── visitor_progress.gd           # Immutable progress snapshot
│   ├── progress_store.gd             # Saves the progress
│   ├── browser_storage.gd            # localStorage on the Web, a file elsewhere
│   ├── backend_connection.gd         # WebSocket with reconnection, for the analytics stories
│   ├── backend_rest_url.gd           # HTTP origin derived from the WebSocket URL
│   ├── remote_texture_loader.gd      # Shared download, sha256 cache and texture upload
│   ├── image_file_info.gd            # Format and size read from an image header
│   └── environment_config.gd         # .env and project setting lookup
├── state_machine/                    # Reusable StateMachine and State
├── ui/
│   ├── touch_controls/               # Joystick, look area and jump button
│   ├── debug_overlay/                # F1 menu: weather, time, flight, destinations and status
│   ├── fps_counter/                  # Frames per second, in the place the visitor chooses
│   ├── settings_panel/               # Settings of the installed game over the world
│   ├── resume_prompt/                # Resume or restart
│   ├── theme/                        # Theme of the panels and its textures
│   ├── touch_scale.gd                # Enlarges the interface on phones
│   └── ui_translations.gd            # Spanish and English texts
├── world/
│   ├── campus/                       # campus_world.tscn, the main scene
│   ├── exterior/                     # exterior_level.tscn and the riwi_exterior*.gltf models; the east ones load by distance
│   ├── fabrica/                      # fabrica_level.tscn and the fabrica_cultura.glb model
│   ├── computer/                     # Computer scene, ComputerFocus and its states, prompt and menu
│   ├── sede/                         # sede_level.tscn: the furniture of the software factory of the campus, and PropField
│   ├── environment/                  # Day cycle and weather synced with Barranquilla, and the rain
│   ├── partner_wall/                 # Wall of partner logos fed by GET /experience/partners
│   ├── foliage/                      # Trees of the streets and their wind
│   ├── night/                        # Street lamps and RIWI sign that switch on at night
│   ├── audio/                        # Sound: street, rooms, rain, footsteps and objects
│   ├── quality/                      # Rendering profiles, from the richest to the lightest
│   └── effects/sun_flare/            # Lens flare when looking at the sun
└── addons/                           # sky_3d, virtual_joystick_DX, godot_ai
```

The main scene, `world/campus/campus_world.tscn`, contains the sky, the streets, the Fábrica, the `EnvironmentSync`, the `RainEffect`, the `SunFlare`, the `PartnerWall`, the `Visitor`, the `TouchControls`, the `ResumePrompt`, the `ExperienceSession`, the `PageBridge`, the `LayoutController`, the `AnalyticsSession` and the `DebugOverlay`. Its script only connects them to each other.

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
| `field_of_view` | 58° | Vertical field of view |
| `upright_field_of_view` | 72° | The same on an upright phone |
| `max_pitch_degrees` | 80° | Up and down limit of the camera |

## Input

| Action | Default bindings |
| --- | --- |
| `move_forward`, `move_back`, `move_left`, `move_right` | `W` `S` `A` `D`, the arrow keys, and the left stick |
| `jump` | `Space` and the south button of a gamepad |
| `toggle_debug` | `F1` |
| `interact` | `E`, or the prompt button on a touchscreen |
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
| `DebugOverlay` | 100 | `F1`, or the bug button of the expanded experience in the `dev` deploys: buttons that change the weather and the time or go back to the real ones, the flight (`V`) and its speed, the destinations (`F2`, `F3`, `F4`) and, when **Status** is unfolded, FPS, position, rotation, camera pitch, room, analytics state, UUID, session and connection status, time since the last save, the state of the sky (local time, phase, weather condition and the result of the last refresh) and the state of the partner wall |
| `ResumePrompt` | 90 | The full-screen **Continuar** / **Empezar de nuevo** choice |

The panels share the theme `ui/theme/riwi_theme.tres`. Its textures are drawn with HTML and Tailwind v4 in `apps/web/godot-ui/sprites.tsx`; after a change, `npm run godot:ui` in `apps/web` writes them again to `ui/theme/textures/` with the installed Chrome or Edge.

All the text shown to the visitor is in Spanish.

## Software factory

`world/sede/sede_level.tscn` is the furniture of the software factory of the campus, the room to the right of the reception: the desks with their chairs and computers, a short table, a whiteboard, a fan, two totems, a banner, two bins and the TV, arranged as in the credits scene of AlegrIA-3D and sized from the videos of the room. The room itself, `models/software_factory_campus.glb`, belongs to `world/exterior/campus_interior.tscn`, which loads when the visitor comes near the building and also holds the `SoftwareFactoryAmbience` probe that gives the room its reflections; the furniture is always in `campus_world.tscn` because the computers and the screens register when the game starts, and it is not drawn beyond 16 m.

- **Props.** The game uses the GLB files of `props/packed/`: every prop is a single mesh with a colour palette, so it costs one draw instead of some thirty. The full models of `props/` are the source of the Blender scripts and are left out of the Web export.
- **Workstations.** `packed/workstations.glb` holds the desks, the computers and the chairs at real size, in metres. Every length of desk is a model of its own instead of a stretched one, with a cable box per seat. A seat (`Station*`) is a single mesh with monitor, keyboard, mouse, tower and cables, which go down the box of the desk to the tower. `packed/workstation_live.glb` is the same seat with its screen apart.
- **Light.** The lamps light the room through a baked light map (`models/baked_light.res` of `exterior/`) that holds the shadow of the furniture: moving it means baking again.
- **`PropField`.** Draws many copies of one prop with one `MultiMesh` per mesh of the prop, so the furniture costs a few dozen draws instead of more than a thousand. `piece` picks a single mesh of a file with several. With `solid` on it adds a box collider per copy. The chairs and the computers are not solid, and no copy casts a real-time shadow.
- **The TV.** It is a normal instance because it will play video: its screen is the mesh `Riwi_TV_Screen`, a plane with UV 0–1, and the one of a computer is `Riwi_Monitor_Screen`. A `PropField` draws 30 of the 33 seats, so their screens cannot be addressed one by one. The video itself belongs to the screens story (#32).
- **How to get there.** Through the reception, or with the debug menu, whose destinations are the street (`F2`), the software factory (`F3`) and the aerial view (`F4`); the F keys work while the menu is open. `Spawn` marks the place just inside the door.
- **The elevator.** `world/interaction/elevator.tscn` stands at the back of the room. Its panel calls the cabin or sends it to the other floor, and its door only opens while the cabin is there. Another panel and another door do the same upstairs. From inside, the panel of the cabin takes the visitor to the other floor.

## Upper floor

The hall stair and the elevator go up to the floor of the classrooms, read from its evacuation plan and the videos of every room. From Calle 40 to the end of the corridor: Meeting Room 2, the lounge and Meeting Room 1, the rest area with the vending machine, Meeting Room 3, Be-Labs and the women's and men's toilets. The rest of the corridor is not modelled.

- **Structure.** `campus_upper.py` builds it with the rest of the interior, as `CampusInteriorUpperWest` and `CampusInteriorUpperEast` of `riwi_campus_interior.gltf`, each with its own layer in the baked light.
- **Ceiling fans.** `world/exterior/ceiling_fan.gd` turns the blades of `ceiling_fan.glb`, over the reception and upstairs; `turns_per_second` sets the speed.
- **Furniture.** `world/exterior/upper/upper_floor.tscn` holds the furniture, the glass doors, the roller blinds, the signs, the lamps and the room zones. `campus_upper_scene.py` writes it: change the script, not the scene. Moving furniture means baking the light again.
- **Windows and blinds.** Every window is a `WindowCasement` of two glazed leaves: open flat against the wall along the corridor, closed in the rooms. In the classrooms a `RollerBlind` hangs in front, moved from its bead chain; the window cannot be used while the cloth is down and closes when it comes down.
- **Hanging baskets.** `HangingPlants` (`world/foliage/`) swings their strands with `hanging_sway.gdshader`.
- **What can be used.** `InteractionDirector` offers the door, window, blind or panel closest to the centre of the view, and `LineOfSight` leaves out what stands behind a wall. Computers follow the same rule.
- **What is drawn.** `FloorVisibility` hides the furniture of a floor while the camera is at a height from which it cannot be seen. Upstairs the streets around stay loaded and visible, because the windows look over them (`CampusArea.is_enclosed`).
- **Screens and rooms.** The televisions are the screens `meeting-room-1/tv-01`, `meeting-room-2/tv-01` and `meeting-room-3/tv-01`; until the backend knows them they show the default content. The zones `meeting-room-1` to `meeting-room-3` and `be-labs` report where the visitor is, but the tour does not require them.

## Computers

A `Computer` (`world/computer/computer.tscn`) is a workstation with a stable `device_id`, an `InteractionArea` and a `FocusPoint` where the camera stands in front of the screen. It can be placed in any room: two computers with the same id, or none, show a configuration warning in the editor and an error when the game starts. `is_on` is set by the backend (#32); a computer that is off shows a dark screen and offers no prompt. The venue room has three, `sala-1/pc-01` to `pc-03`.

`ComputerFocus` runs the use of a computer as a `StateMachine`:

| State | What happens |
| --- | --- |
| `roaming` | The visitor walks. Near a computer that is on, `InteractionPrompt` appears (`E · Usar el computador` on desktop, a touch button on mobile) and `interact` starts the use. |
| `entering` | The visitor is frozen (`Visitor.controls_enabled`), the touch controls are hidden, the cursor is released and the camera glides to the screen. `computer_opened` is reported. |
| `using` | `ComputerMenu` is open. `Esc` or the exit option leaves. |
| `leaving` | The camera glides back, the visitor gets the controls and the cursor mode back and `computer_closed` is reported with `seconds_open`. |

Leaving is always possible, so a lost connection never leaves the visitor stuck. The menu shows the registration option only when a form is available.

## Interest form

The "Registration" option of the computer menu opens `InterestForm` (`ui/interest_form/`), which sends the registration to `POST /registrations`, the same contract as the web form, with `source: "experience"`, the id of the computer as `source_ref` and the visitor UUID as `visitor_uuid` (left out when the analytics were declined). The origin comes from `RIWI_BACKEND_URL`; without it the option is hidden.

- What the visitor types lives in a `RegistrationDraft` in memory and is erased when the form closes or after a successful submission. It is never written to disk, to the debug overlay or to the console.
- The form only checks what is cheap (required fields and the shape of the email). The `422` field errors of the backend are shown next to each field in Spanish, and an unknown code shows a generic message.
- `FormFlow` is a `StateMachine`: `editing`, `sending`, `failed` and `sent`. `Guardar` is disabled until the terms are accepted and while a request is in flight. Network errors, `429` and `503` keep the data and offer `Reintentar` (after `retry_after` for a `429`).
- `Esc` and `Cancelar` close the form at any time, abandoning a request in flight.
- Events: `interest_form_opened`, `interest_form_submitted`, `interest_form_failed` (codes such as `email:invalid_format` or `unavailable`, never personal data) and `consent_accepted`.
- The text and the version of the terms live in `TermsNotice`. They are provisional until the consent definition (#15) exists; replacing them is the only change needed.

## Rooms

A `RoomZone` (`world/rooms/`) is an `Area3D` that marks one room of the venue. Its `room_id` is the same string the progress keeps as the current room and the analytics report as `room_id`; `is_required` tells whether the tour counts it as a room the visitor has to enter. The editor warns when the id is empty. The software factory is `sala-1`, the only required one, and the [upper floor](#upper-floor) has four more; streets and corridors have no zone.

The `RoomTracker` of the campus world watches every zone and keeps no knowledge of the analytics: it emits `room_entered`, `room_exited` (with `seconds_in_room`), `room_changed` and `completed`, and the scene connects them.

- Time in a room is measured with the active seconds of the visit, so idle and hidden time is not counted.
- Moving from one room to another reports the exit of the first before the entry of the second.
- The current room is saved with the progress and shown in the F1 overlay.
- The experience is completed once: when the visitor has entered every required room (`rooms_visited`) or when the interest form is submitted (`registration_submitted`). A visit that ends before that is an abandonment and the exit event carries the last room.
- With one required room, entering it completes the experience. Whether that is the final rule is a product decision still to confirm.

## Screens

The monitors and the TV of the venue room show what the backend decides. A `DisplayScreen` (`world/screens/`) is a reusable node: put it next to a screen mesh, give it the `screen_id` the backend knows it by and the name of the mesh, and it replaces the material of the mesh with the shared `screen.gdshader` (texture, `cover` or `contain` fit, a `power` parameter and light emission). The computers of the room carry their own `DisplayScreen`; the TV has one as a child.

- `DisplayDirectory` requests `GET /experience/displays` at start and every minute with `If-None-Match`, keeps the last catalog when an attempt fails and logs one warning per failed attempt.
- `DisplayDirector` applies the catalog: `effective_power` fades each screen on or off, `Computer.is_on` follows the power of its computer (a computer that is off shows a dark screen and offers no prompt), and a screen with `content: null` shows the default picture shipped in the build. The scene never waits for the backend.
- Images go through `RemoteTextureLoader` (hash check, size limits, cache in `user://screen_textures` keyed by `sha256`). Videos are Ogg Theora files fetched by `ScreenVideoLoader` into `user://screen_videos` and played by a `VideoStreamPlayer` inside a `SubViewport`, only while the visitor is within `video_range` meters and with at most two videos playing at once; far away the screen shows the default picture again.
- A download that fails, is corrupt, is too heavy or does not hash to the declared value is discarded and the previous content stays. A screen or computer id that the catalog does not know is reported once and keeps the default.
- The F1 overlay shows the revision of the catalog, the number of screens in the scene and the state of the last refresh.
- The `displays_updated` message of the WebSocket is not used yet: a change reaches the experience within the refresh interval.

## Partner wall

`world/partner_wall/partner_wall.tscn` is the board of the reception, printed on the wall to the right of the bell: the heading, the logotypes of the city hall and RIWI, and the window of a browser with a **fixed number of slots**, twelve in three rows of four, which are the children of its `Slots` node. Each slot shows the logo of one partner company of RIWI. The scene does not depend on its place, so it can be moved to any wall. Its picture and the default logos are drawn by `npm run godot:ui` from `apps/web/godot-ui/decals.tsx`.

| Piece | Responsibility |
| --- | --- |
| `PartnerWall` | Owns the slots, the pages and the default wall, and wires the pieces below together. |
| `PartnerDirectory` | Requests `GET /experience/partners` at start and then every `refresh_interval` with `If-None-Match`, so an unchanged list costs a `304`. Exposes the `revision` and the state of the last refresh. |
| `PartnerLogo` | One validated partner of the list. An entry without a logo URL or a valid `sha256` is skipped on its own. |
| `RemoteTextureLoader` | **Shared** download, cache and texture upload. See below. |
| `partner_logo.gdshader` | The one shader of every slot. It prints the logo as ink on the wall: the white background of a picture disappears and a white logo turns dark. |
| `BackendRestUrl` | Derives the HTTP origin from the WebSocket URL: `wss://host/ws/experience` becomes `https://host`. |

The wall never blocks the experience. It starts with the default board shipped in the build, with the four partners painted on the real wall, and swaps the logos as they arrive. With no backend URL, only the default wall is shown.

- **Slots.** The partners fill the slots in order. A slot without a partner shows the bare wall. With more partners than slots, the wall turns pages every `page_interval` seconds and downloads the next page ahead of time. An empty list brings the default wall back.
- **Failures.** A failed list refresh, or a logo that cannot be loaded, leaves the wall as it was: the last downloaded logos, or the default. Every logo is handled on its own, so one failure never affects the others. A failed refresh logs one warning, and the next attempt is made after `MIN_REFRESH_INTERVAL` (60 s).
- **Shader.** Each slot has its own `ShaderMaterial` over the same shader. The logo is fitted with `contain`, so it is never cropped, over a neutral panel that shows through its transparent parts, with a slight emission so it reads in the shade. The textures have mipmaps.
- **Refresh.** The interval is `refresh_interval` (300 s by default) and is never lower than 60 s, as agreed with the backend. A response whose `revision` is the one already shown is ignored.
- **Debug overlay.** With `F1`, the overlay adds the partners `revision`, the page, how many logos of the visible page are loaded and the state of the last refresh (updated, unchanged, failed with its reason, or no backend).

### Shared download and cache

`RemoteTextureLoader` is the only class that fetches remote images for the experience, and the in-game screens will reuse it. A caller asks for `request(url, sha256, declared_bytes)` and receives `texture_ready` or `texture_failed`.

- **Cache.** Files are kept in `user://`, in the folder given by `cache_directory` (`user://partner_logos` for the wall), named after their `sha256`. A file in the cache is read from disk and never downloaded again, which also works offline. A downloaded file is cached only after it decodes. `prune_cache()` removes the files that the current list no longer uses, so a changed `sha256` replaces its file. Use one folder per consumer.
- **Validation.** The size announced by the backend and the downloaded size are checked against `max_download_bytes` (1 MiB); the bytes must hash to the declared `sha256`; the type is detected from the content (PNG, JPEG or WebP, never SVG) and the header is read before decoding, so an image larger than `max_source_dimension` (4096 px) or cut short is discarded without being decoded. Each failure is reported with a `Failure` reason, and `is_permanent()` tells a bad file, which is not retried while it stays in the list, from a network error, which is retried at the next refresh.
- **Cost.** At most `max_parallel_downloads` (2) files download at the same time and one image is decoded per frame. Images are shrunk to `max_texture_dimension`, which the render quality sets, and get mipmaps.

### Decisions

The issue left these open. These are the defaults, and they can be changed without touching the backend:

| Decision | Default |
| --- | --- |
| Slots | 8, in two rows of four. Add or remove `MeshInstance3D` children under `Slots` to change it. |
| More partners than slots | The wall rotates pages every 20 s. The backend may also cap the list. |
| Place | Provisional: the sidewalk against the fence of the campus lot. |
| Interaction | None. The public response does not carry the website of a partner. |

### What the backend has to provide

The web build runs in the browser, so the backend and the media host must answer the CORS preflight of the `If-None-Match` header (`Access-Control-Allow-Headers`), expose `ETag` to the page (`Access-Control-Expose-Headers`) and send `Access-Control-Allow-Origin` on the logo files. Without `ETag` the wall still works, but it downloads the list every time instead of receiving a `304`.

## Render quality

The Sky3D shader reads the time and the sun direction, so Godot redraws its radiance map every frame, and the glow and the lens flare add full-screen passes. Some phone GPUs lose the WebGL context or crash while they draw it. `world/quality/render_quality.gd` applies one of three profiles when the world starts:

| Profile | What it draws |
| --- | --- |
| High | Everything: Sky3D with clouds and the day cycle, glow and lens flare. |
| Medium | Sky3D is replaced by `LightSky`, a sphere with a gradient, the sun, moving clouds and stars. The sun keeps its shadows up to 45 m, and the glow, the reflections and the lens flare are off. The day cycle and the weather are driven by plain colour values, see [Day cycle and weather](#day-cycle-and-weather). |
| Low | Like medium, but without sun shadows, so the sun leaves the rooms out: otherwise it would go through the roof. |

The profile comes, in order, from `?quality=low|medium|high` in the URL of the game, from the `riwi_graphics_quality` key of `localStorage`, and from the device: phones and touch devices start in medium and everything else in high. The page and the game share the origin, so the landing page writes that key: the consent dialog lets the visitor choose the quality before entering, and the gear button of the expanded experience changes it and reloads the game. Both advise lowering it when the experience closes, turns black or runs slowly.

The lighter profiles also protect the partner wall. The textures downloaded at run time are shrunk to 1024 px in high, 512 px in medium and 256 px in low (`RenderQuality.texture_max_size()`).

The export script also injects `.github/scripts/godot-web-recovery.js` into the page. It caps the pixel ratio (1.5 on touch devices and 1 in the low profile), and when the browser loses the WebGL context it sets `riwi_graphics_quality` to `low`, reloads once and, if it happens again, shows a notice with the name of the GPU and a "Reintentar" button. When the browser has WebGL2 disabled, which Chrome does after the GPU fails several times, it explains that the browser has to be closed and opened again.

## First screen of the installed game

The desktop and Android builds open `ui/lobby/lobby.tscn` instead of the campus. The presets add the `installed` feature, and `project.godot` overrides the main scene for it; the web and the editor open the campus directly. The screen is light on purpose, so it works on devices where the campus fails:

- **Analytics permission.** Same rule as the web page: without it the visitor cannot enter. `AnalyticsConsent` keeps the decision under `riwi_analytics_consent`. Withdrawing it deletes the visitor UUID and the queued events and keeps the progress.
- **Graphics quality.** High, medium or low. A change made inside the campus loads the world again.
- **Updates.** `GameUpdater` runs here, so a version that cannot open the campus can still be replaced.
- **Crash report.** `StartupWatch` records how far the start got: `loading`, `building` and `drawing`, until the campus has been drawn for five seconds. If the last start did not finish, the screen lowers the quality to low and shows a report to copy, with the device, the GPU, the stage and the last lines of the log. On Android 11 and later it adds why the system closed the game, and since Android 13 the libraries of a native crash. The game never sends the report, and identifiers are removed from it.

## Renderer of the Android app

The Android app uses the Mobile renderer, over Vulkan, and falls back to OpenGL on phones without Vulkan. The OpenGL driver of the PowerVR BXM-8-256, the GPU of phones such as the Moto G54 and G73, is reported to close Godot games as soon as they draw a mesh with the Compatibility renderer ([godot#91916](https://github.com/godotengine/godot/issues/91916)), so a lower quality does not help. The web build opens on those phones, because the browser translates the shaders first, although the high quality can lose the WebGL context.

`project.godot` also turns off the pipeline cache on phones: the Vulkan driver of the same GPU [can crash when it reads a cache saved by an earlier start](https://forums.imgtec.com/t/powervr-b-series-1-15-6133110-on-bxm-8-256-dimensity-7020-ten-vulkan-driver-issues-with-evidence/4334). Check a change of materials or lights in both renderers, because the Mobile one shows the sun a little softer. To see it on a computer, run the project with `--rendering-method mobile`.

Vulkan compiles a pipeline for each kind of material the first time it is drawn, which takes minutes on that GPU. `RenderWarmup` (in `experience/startup/`) draws one kind per frame behind a loading screen, so the bar moves, and logs the slow ones for the crash report. To keep the number of pipelines low, the app never changes the antialiasing at run time, so the 2x of `project.godot` applies to every quality. Shaders for the app can use two varyings at most, because phones allow 16 and Godot takes the others.

The app uses eight worker threads on every phone (`threading/worker_pool/max_threads.mobile`). With one per core, a phone with few cores can stop forever at the loading screen: the thread that loads the world and the one that draws both wait for a free worker to compile a shader.

The frame pacing of Android (Swappy) is off. It lowers the frame rate to a steady step when the frames are slow, and after the long preparation of the graphics a Moto G54 stayed at 15 FPS until the visitor left the app and came back. The game is silent until that preparation ends.

### Options while the experience runs

`GraphicsOptions` (in `world/quality/`) keeps three options that change on the spot, on top of the profile:

- **World resolution.** The 3D world is drawn with a share of the pixels of the screen, and the interface stays sharp. A phone starts with the share that is closest to 720 pixels on its short side.
- **Sun shadows.** On or off in medium and low. In high they stay on, because Sky3D manages them.
- **Frames per second.** A switch shows the counter and eight buttons choose its place. On the web page, the left and right sides are free of its buttons.

They are in the debug menu everywhere. The installed game also has them in `SettingsPanel`, which the **Ajustes** button and the back button of Android open over the world, so closing it does not load anything.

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
| Medium | The `LightSky` takes its colours from `SkyPalette`, greyed and dimmed by the weather. One directional light follows `SunPath` and becomes the moon at night. Fog is the built-in fog. | 700 |
| Low | Same as medium, without sun shadows. | 220, simulated at 30 fps |

Medium and Low never run a sky shader that reads the time: the colours and the light are recomputed on the CPU four times per second, or at 30 Hz while the weather fades or lightning flashes. The rain is a `GPUParticles3D` of velocity-aligned quads that follows the camera, never a full-screen pass. The weather is scaled down on phones, not removed.

### Forcing a state

A forced state shows any phase and condition without waiting for the real weather. It freezes the clock, never contacts the backend, and the overlay says it is forced. The value is a list with one phase (`night`, `dawn`, `day`, `dusk`) and one condition, in any order; a missing half keeps the current one.

| Where | How |
| --- | --- |
| Web | `?env=night,rain` in the URL of the game or of the page that embeds it (both share the origin) |
| Editor or desktop | `--env=night,rain` as a user argument (`godot --path apps/godot -- --env=night,rain`), or `RIWI_ENV=night,rain` in `apps/godot/.env` |

The forced hours are 22:00 for `night`, 06:15 for `dawn`, 10:30 for `day` and 17:24 for `dusk`.

### Decisions

- **Real time.** The day cycle runs in real time with the real clock as the starting point. The previous cycle of 120 minutes per day is gone. A faster demo cycle can be added later without touching the data flow.
- **Enveloping rain.** `RainSounds` changes what is heard with the place: outside, the open rain; under a roof, the drops on it, louder the deeper inside, and the rain of the street coming in from every door, window or arch. An open door lets more through. Water drips by the edge of a roof.
- **Campus lights.** `NightLights` switches on every street lamp at night: all of them lay a pool of light on the ground, and the nearest ones are real lights without shadows, eight on high, three on medium and none on low. `NightSpill` lights the plaza from the covered passage, and `LitSign` the letters of the RIWI sign, each in its own colour.
- **Wet ground.** `WetGround` darkens the streets and makes them shine after some seconds of rain, and lets them dry little by little. `Puddles` is a sheet of water drawn only while the ground is wet: on High it mirrors what is on the screen, on Medium only the sky, and Low has none. `RainSplashes` breaks the drops where they land, found with a ray from above, so nothing splashes under a roof.
- **Low.** Low keeps the weather in colour, fog and a light rain instead of dropping it.
- **Wet ground.** Not done: it would need changes to the materials of the GLB models.
- **Rain under roofs.** The drops are not drawn inside the campus (`CampusArea`), but they are seen falling outside through the arches and the doors. It still rains in the covered areas of the Fábrica.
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
