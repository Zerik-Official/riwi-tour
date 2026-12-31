# Juego (Godot)

El tour 3D de la sede. Es un proyecto de Godot 4.8 escrito en GDScript tipado, renderizado con GL Compatibility para que funcione en Web (la app de Android usa el [renderer Mobile](#renderer-de-la-app-de-android)), con Jolt como motor de física.

## Estado

El juego recorre **las calles alrededor de la sede de RIWI Barranquilla**: la Calle 40 y la Carrera 50 con sus fachadas y el lote en L de la sede en obra. Al lado está la **Fábrica de Cultura**, construida a partir de sus planos: el visitante puede entrar por su portón abierto, cruzar la plaza y subir por la escalera roja en espiral a todos los pisos. Ambos modelos se generan en Blender y se importan como GLB con sus mallas de colisión. La identidad del visitante, el guardado del progreso y el aviso de reanudar están implementados; las salas, los eventos de analítica y la guía no.

## Estructura

```
apps/godot/
├── project.godot
├── .env.example                      # RIWI_BACKEND_URL para desarrollo local
├── actors/visitor/                   # Visitante en primera persona
│   ├── visitor.gd / .tscn            # CharacterBody3D: gravedad, caminar, saltar, place_at()
│   ├── visitor_look.gd               # Mirada con ratón y táctil
│   └── visitor_movement_settings.*   # Recurso ajustable
├── experience/                       # Identidad, progreso y backend
│   ├── analytics/                    # AnalyticsSession: consentimiento, UUID, id de sesión y conexión al backend
│   ├── bridge/                       # PageBridge, PageMessage y LayoutController: hablan con la página web
│   ├── startup/                      # StartupWatch, CrashReport and RenderWarmup: how the installed game opens
│   ├── update/                       # GameUpdater: offers and installs the new versions of the installed game
│   ├── experience_session.gd         # Orquesta el progreso y el flujo de arranque
│   ├── uuid_v4.gd                    # Genera y valida UUID v4
│   ├── session_context.gd            # Datos compartidos por los estados de arranque
│   ├── states/                       # choosing y active
│   ├── visitor_identity.gd           # UUID del visitante guardado en el navegador
│   ├── visitor_progress.gd           # Instantánea inmutable del progreso
│   ├── progress_store.gd             # Guarda el progreso
│   ├── browser_storage.gd            # localStorage en Web, un archivo en el resto
│   ├── backend_connection.gd         # WebSocket con reconexión, para las historias de analítica
│   ├── backend_rest_url.gd           # Origen HTTP derivado de la URL WebSocket
│   ├── remote_texture_loader.gd      # Descarga, caché por sha256 y subida de texturas compartidas
│   ├── image_file_info.gd            # Formato y tamaño leídos de la cabecera de una imagen
│   └── environment_config.gd         # Lectura de .env y del ajuste del proyecto
├── state_machine/                    # StateMachine y State reutilizables
├── ui/
│   ├── touch_controls/               # Joystick, área de mirada y botón de salto
│   ├── debug_overlay/                # Menú de F1: clima, hora, vuelo, destinos y estado
│   ├── fps_counter/                  # Fotogramas por segundo, en el lugar que elige el visitante
│   ├── settings_panel/               # Ajustes del juego instalado sobre el mundo
│   ├── resume_prompt/                # Continuar o empezar de nuevo
│   ├── theme/                        # Tema de los paneles y sus texturas
│   ├── touch_scale.gd                # Agranda la interfaz en los teléfonos
│   └── ui_translations.gd            # Textos en español e inglés
├── world/
│   ├── campus/                       # campus_world.tscn, la escena principal
│   ├── exterior/                     # exterior_level.tscn y los modelos riwi_exterior*.gltf; los del este cargan por distancia
│   ├── fabrica/                      # fabrica_level.tscn y el modelo fabrica_cultura.glb
│   ├── computer/                     # Escena Computer, ComputerFocus y sus estados, aviso y menú
│   ├── sede/                         # sede_level.tscn: los muebles de Software Factory, en la sede, y PropField
│   ├── environment/                  # Ciclo de día y clima sincronizados con Barranquilla, y la lluvia
│   ├── partner_wall/                 # Muro de logos de aliados alimentado por GET /experience/partners
│   ├── foliage/                      # Árboles de las calles y su viento
│   ├── night/                        # Farolas y letrero de RIWI que se encienden de noche
│   ├── audio/                        # Sonido: calle, salas, lluvia, pasos y objetos
│   ├── quality/                      # Perfiles de render, del más rico al más ligero
│   └── effects/sun_flare/            # Destello de lente al mirar al sol
└── addons/                           # sky_3d, virtual_joystick_DX, godot_ai
```

La escena principal, `world/campus/campus_world.tscn`, contiene el cielo, las calles, la Fábrica, el `EnvironmentSync`, el `RainEffect`, el `SunFlare`, el `PartnerWall`, el `Visitor`, los `TouchControls`, el `ResumePrompt`, el `ExperienceSession`, el `PageBridge`, el `LayoutController`, el `AnalyticsSession` y el `DebugOverlay`. Su script solo los conecta entre sí.

## Visitante

`Visitor` es un `CharacterBody3D` con una cámara en la cabeza. Lee las acciones `move_forward`, `move_back`, `move_left`, `move_right` y `jump`, así que el teclado, un mando y los controles táctiles lo manejan igual.

- `place_at(target, yaw, pitch)` teletransporta al visitante, aplica la vista y detiene cualquier movimiento. La inclinación se limita al máximo configurado. La sesión lo usa para restaurar el progreso.
- `camera_pitch` expone el ángulo arriba y abajo de la cámara.
- `apply_touch_look(drag)` reenvía un arrastre táctil a la cámara.

El movimiento se ajusta en `visitor_movement_settings.tres`, un recurso `VisitorMovementSettings`. Sus valores por defecto:

| Ajuste | Por defecto | Significado |
| --- | --- | --- |
| `walk_speed` | 3,5 m/s | Velocidad máxima al caminar |
| `acceleration` / `deceleration` | 18 / 22 m/s² | Qué tan rápido alcanza o pierde la velocidad |
| `gravity_scale` | 1,0 | Multiplicador de la gravedad del proyecto |
| `jump_velocity` | 4,5 m/s | Velocidad vertical de un salto |
| `mouse_sensitivity` | 0,0025 rad/px | Mirada con ratón |
| `touch_sensitivity` | 0,005 rad/px | Mirada táctil |
| `field_of_view` | 58° | Campo de visión vertical |
| `upright_field_of_view` | 72° | El mismo en un teléfono en vertical |
| `max_pitch_degrees` | 80° | Límite de la cámara hacia arriba y abajo |

## Entrada

| Acción | Asignaciones por defecto |
| --- | --- |
| `move_forward`, `move_back`, `move_left`, `move_right` | `W` `S` `A` `D`, las flechas y el stick izquierdo |
| `jump` | `Espacio` y el botón inferior de un mando |
| `toggle_debug` | `F1` |
| `interact` | `E`, o el botón del aviso en una pantalla táctil |
| `ui_cancel` | `Esc` libera el cursor del ratón |

En escritorio, un clic en el juego captura el ratón para mirar. En una pantalla táctil el ratón nunca se captura y aparece la capa `TouchControls`: un joystick virtual en la mitad izquierda, un área de mirada en la mitad derecha y un botón de salto en la esquina, dimensionados a partir del lado más corto de la pantalla para adaptarse a móviles y tabletas.

En la web el motor calcula el arrastre de un dedo contra la posición anterior del dedo que llegó primero en el evento del navegador, así que al mover el joystick y el dedo de la mirada a la vez la cámara saltaba hacia el joystick. Por eso `TouchLookArea` guarda la posición de su propio dedo y calcula el desplazamiento. En escritorio, la página pide el bloqueo del puntero con `unadjustedMovement`, que evita los movimientos bruscos del ratón que Chrome en Windows a veces reporta con el puntero bloqueado, y si no está soportado pide el bloqueo normal.

## Capa de experiencia

`ExperienceSession` es el punto de entrada de todo lo relacionado con el visitante. Expone la fase del arranque, la hora del último guardado y la sala actual, y emite `progress_captured` y `phase_changed`. Exporta `capture_interval` y las dos tolerancias de cambio, que son los valores descritos en [Sincronización del progreso](../progress-sync.md).

`AnalyticsSession` es dueña del UUID del visitante, del id de sesión y de la conexión al backend, y los crea solo después de que la página informa el consentimiento de analítica. La página y el juego hablan por el [Puente con la página](../page-bridge.md).

El flujo de arranque, los datos y los mensajes están documentados en [Arquitectura](../architecture.md#flujo-de-arranque) y [Sincronización del progreso](../progress-sync.md).

### Máquina de estados

`StateMachine` ejecuta un `State` a la vez. Un estado nunca cambia de estado por sí mismo: emite `transition_requested` y la máquina hace el cambio, llamando a `exit()` en el estado anterior y a `enter()` en el nuevo. Úsala para cualquier flujo con más de dos estados.

### Interfaz

| Escena | Capa | Propósito |
| --- | --- | --- |
| `TouchControls` | 1 | Entrada táctil; visible solo en pantallas táctiles |
| `DebugOverlay` | 100 | `F1`, o el botón del insecto de la experiencia expandida en los deploys de `dev`: botones para cambiar el clima y la hora o volver a los reales, el vuelo (`V`) y su velocidad, los destinos (`F2`, `F3`, `F4`) y, al desplegar **Estado**, FPS, posición, rotación, inclinación de la cámara, sala, estado de la analítica, UUID, sesión y estado de la conexión, tiempo desde el último guardado, el estado del cielo (hora local, fase, condición del clima y resultado de la última consulta) y el estado del muro de aliados |
| `ResumePrompt` | 90 | La elección a pantalla completa **Continuar** / **Empezar de nuevo** |

Los paneles comparten el tema `ui/theme/riwi_theme.tres`. Sus texturas se dibujan con HTML y Tailwind v4 en `apps/web/godot-ui/sprites.tsx`; tras cambiarlas, `npm run godot:ui` en `apps/web` las vuelve a escribir en `ui/theme/textures/` con el Chrome o Edge instalado.

Todo el texto que ve el visitante está en español.

## Software Factory

`world/sede/sede_level.tscn` son los muebles de Software Factory, la sala a la derecha de la recepción de la sede: los escritorios con sus sillas y computadores, una mesa pequeña, un tablero, un ventilador, dos tótems, un cartel, dos canecas y el televisor, organizados como en la escena de créditos de AlegrIA-3D y con las medidas de los videos de la sala. La sala en sí, `models/software_factory_campus.glb`, pertenece a `world/exterior/campus_interior.tscn`, que se carga cuando el visitante se acerca al edificio y también trae la sonda `SoftwareFactoryAmbience`, que le da a la sala sus reflejos; los muebles están siempre en `campus_world.tscn` porque los computadores y las pantallas se registran al iniciar el juego, y no se dibujan a más de 16 m.

- **Objetos.** El juego usa los GLB de `props/packed/`: cada objeto es una sola malla con una paleta de colores, así que cuesta un draw en vez de unos treinta. Los modelos completos de `props/` son la fuente de los scripts de Blender y no se exportan a Web.
- **Puestos de trabajo.** `packed/workstations.glb` reúne las mesas, los computadores y las sillas a tamaño real, en metros. Cada largo de mesa es un modelo propio, no uno estirado, con una caja para cables por puesto. Un puesto (`Station*`) es una sola malla con monitor, teclado, mouse, torre y cables, que bajan por la caja de la mesa hasta la torre. `packed/workstation_live.glb` es el mismo puesto con la pantalla aparte.
- **Luz.** Las lámparas iluminan la sala con un mapa de luz horneado (`models/baked_light.res` de `exterior/`), que incluye la sombra de los muebles: si cambian de lugar hay que hornearlo de nuevo.
- **`PropField`.** Dibuja muchas copias de un objeto con un `MultiMesh` por cada malla del objeto, así que los muebles cuestan unas pocas docenas de draws y no más de mil. `piece` elige una sola malla de un archivo con varias. Con `solid` activo agrega una caja de colisión por copia. Las sillas y los computadores no son sólidos, y ninguna copia proyecta sombra en tiempo real.
- **El televisor.** Es una instancia normal porque reproducirá video: su pantalla es la malla `Riwi_TV_Screen`, un plano con UV 0–1, y la de un computador es `Riwi_Monitor_Screen`. De los 33 puestos, 30 los dibuja un `PropField`, así que sus pantallas no se pueden direccionar una por una. El video en sí pertenece a la historia de las pantallas (#32).
- **Cómo llegar.** Por la recepción, o con el menú de depuración, cuyos destinos son la calle (`F2`), software factory (`F3`) y la vista aérea (`F4`); las teclas F funcionan mientras el menú está abierto. `Spawn` marca el lugar justo detrás de la puerta.
- **El ascensor.** `world/interaction/elevator.tscn` está al fondo de la sala. Su panel llama la cabina o la envía al otro piso, y su puerta solo abre cuando la cabina está ahí. Otro panel y otra puerta hacen lo mismo arriba. Desde adentro, el panel de la cabina lleva al visitante al otro piso.

## Segundo piso

La escalera del hall y el ascensor suben al piso de las aulas, hecho a partir de su plano de evacuación y de los videos de cada sala. Desde la Calle 40 hasta el final del pasillo: Meeting Room 2, el lounge y Meeting Room 1, la cafetería con la máquina dispensadora, Meeting Room 3, Be-Labs y los baños de mujeres y de hombres. El resto del pasillo no está modelado.

- **Estructura.** `campus_upper.py` la construye con el resto del interior, como `CampusInteriorUpperWest` y `CampusInteriorUpperEast` de `riwi_campus_interior.gltf`, cada una con su propia capa en la luz horneada.
- **Ventiladores de techo.** `world/exterior/ceiling_fan.gd` gira las aspas de `ceiling_fan.glb`, sobre la recepción y en el piso de arriba; `turns_per_second` fija la velocidad.
- **Muebles.** `world/exterior/upper/upper_floor.tscn` tiene los muebles, las puertas de vidrio, las persianas, los letreros, las lámparas y las zonas de las salas. Lo escribe `campus_upper_scene.py`: cambia el script, no la escena. Si se mueven muebles hay que hornear la luz de nuevo.
- **Ventanas y persianas.** Cada ventana es un `WindowCasement` de dos hojas con vidrio: abiertas contra la pared en el pasillo y cerradas en las salas. En las aulas cuelga delante una `RollerBlind`, que se mueve desde su cadena; la ventana no se puede usar con la persiana abajo y se cierra cuando esta baja.
- **Macetas colgantes.** `HangingPlants` (`world/foliage/`) mece sus lianas con `hanging_sway.gdshader`.
- **Qué se puede usar.** `InteractionDirector` ofrece la puerta, ventana, persiana o panel más cercano al centro de la vista, y `LineOfSight` descarta lo que está detrás de una pared. Los computadores siguen la misma regla.
- **Qué se dibuja.** `FloorVisibility` oculta los muebles de un piso mientras la cámara está a una altura desde la que no se ven. Arriba, las calles de alrededor siguen cargadas y visibles, porque las ventanas dan a ellas (`CampusArea.is_enclosed`).
- **Pantallas y salas.** Los televisores son las pantallas `meeting-room-1/tv-01`, `meeting-room-2/tv-01` y `meeting-room-3/tv-01`; mientras el backend no las conozca muestran el contenido por defecto. Las zonas `meeting-room-1` a `meeting-room-3` y `be-labs` informan dónde está el visitante, pero el recorrido no las exige.

## Computadores

Un `Computer` (`world/computer/computer.tscn`) es un puesto de trabajo con un `device_id` estable, un `InteractionArea` y un `FocusPoint` donde se coloca la cámara frente a la pantalla. Se puede poner en cualquier sala: dos computadores con el mismo id, o ninguno, muestran una advertencia de configuración en el editor y un error al iniciar el juego. `is_on` lo fija el backend (#32); un computador apagado muestra la pantalla oscura y no ofrece el aviso. La sala de la sede tiene tres, `sala-1/pc-01` a `pc-03`.

`ComputerFocus` lleva el uso de un computador como un `StateMachine`:

| Estado | Qué pasa |
| --- | --- |
| `roaming` | El visitante camina. Cerca de un computador encendido aparece `InteractionPrompt` (`E · Usar el computador` en escritorio, un botón táctil en móvil) y `interact` empieza el uso. |
| `entering` | El visitante queda quieto (`Visitor.controls_enabled`), los controles táctiles se ocultan, se libera el cursor y la cámara se desliza hasta la pantalla. Se reporta `computer_opened`. |
| `using` | `ComputerMenu` está abierto. `Esc` o la opción de salir se va. |
| `leaving` | La cámara vuelve, el visitante recupera los controles y el modo del cursor y se reporta `computer_closed` con `seconds_open`. |

Siempre se puede salir, así que una conexión caída nunca deja al visitante atascado. El menú muestra la opción de registro solo cuando hay un formulario disponible.

## Formulario de interés

La opción "Registro" del menú del computador abre `InterestForm` (`ui/interest_form/`), que envía el registro a `POST /registrations`, el mismo contrato del formulario web, con `source: "experience"`, el id del computador como `source_ref` y el UUID del visitante como `visitor_uuid` (se omite si se rechazó la analítica). El origen sale de `RIWI_BACKEND_URL`; sin él la opción se oculta.

- Lo que escribe el visitante vive en un `RegistrationDraft` en memoria y se borra al cerrar el formulario o tras un envío exitoso. Nunca se escribe en disco, en el overlay de depuración ni en la consola.
- El formulario solo revisa lo barato (campos obligatorios y la forma del correo). Los errores `422` del backend se muestran junto a cada campo en español, y un código desconocido muestra un mensaje genérico.
- `FormFlow` es un `StateMachine`: `editing`, `sending`, `failed` y `sent`. `Guardar` está deshabilitado hasta aceptar los términos y mientras hay una petición en vuelo. Los errores de red, `429` y `503` conservan los datos y ofrecen `Reintentar` (tras `retry_after` en un `429`).
- `Esc` y `Cancelar` cierran el formulario en cualquier momento, abandonando una petición en vuelo.
- Eventos: `interest_form_opened`, `interest_form_submitted`, `interest_form_failed` (códigos como `email:invalid_format` o `unavailable`, nunca datos personales) y `consent_accepted`.
- El texto y la versión de los términos viven en `TermsNotice`. Son provisionales hasta que exista la definición de consentimiento (#15); reemplazarlos es el único cambio necesario.

## Salas

Un `RoomZone` (`world/rooms/`) es un `Area3D` que marca una sala de la sede. Su `room_id` es el mismo texto que el progreso guarda como sala actual y que la analítica reporta como `room_id`; `is_required` indica si el recorrido la cuenta como una sala que el visitante debe pisar. El editor avisa cuando el id está vacío. Software factory es `sala-1`, la única obligatoria, y el [segundo piso](#segundo-piso) tiene cuatro más; las calles y los pasillos no tienen zona.

El `RoomTracker` del mundo del campus vigila todas las zonas y no conoce la analítica: emite `room_entered`, `room_exited` (con `seconds_in_room`), `room_changed` y `completed`, y la escena los conecta.

- El tiempo en una sala se mide con los segundos activos de la visita, así que el tiempo inactivo u oculto no cuenta.
- Pasar de una sala a otra reporta la salida de la primera antes de la entrada de la segunda.
- La sala actual se guarda con el progreso y se muestra en el overlay F1.
- La experiencia se completa una sola vez: cuando el visitante pisó todas las salas requeridas (`rooms_visited`) o cuando envía el formulario de interés (`registration_submitted`). Una visita que termina antes es un abandono y el evento de salida lleva la última sala.
- Con una sola sala requerida, entrar a ella completa la experiencia. Si esa es la regla final es una decisión de producto por confirmar.

## Pantallas

Los monitores y el TV de la sala de la sede muestran lo que decide el backend. Un `DisplayScreen` (`world/screens/`) es un nodo reutilizable: se pone junto a la malla de una pantalla, se le da el `screen_id` con el que la conoce el backend y el nombre de la malla, y reemplaza el material de la malla por el `screen.gdshader` compartido (textura, ajuste `cover` o `contain`, un parámetro `power` y emisión de luz). Los computadores de la sala llevan su propio `DisplayScreen`; el TV tiene uno como hijo.

- `DisplayDirectory` pide `GET /experience/displays` al iniciar y cada minuto con `If-None-Match`, conserva el último catálogo cuando un intento falla y registra una advertencia por intento fallido.
- `DisplayDirector` aplica el catálogo: `effective_power` enciende o apaga cada pantalla con un fundido, `Computer.is_on` sigue el estado de su computador (un computador apagado muestra la pantalla oscura y no ofrece el aviso), y una pantalla con `content: null` muestra la imagen por defecto incluida en el build. La escena nunca espera al backend.
- Las imágenes pasan por `RemoteTextureLoader` (verificación de hash, límites de tamaño, caché en `user://screen_textures` por `sha256`). Los videos son archivos Ogg Theora que baja `ScreenVideoLoader` a `user://screen_videos` y reproduce un `VideoStreamPlayer` dentro de un `SubViewport`, solo mientras el visitante está a menos de `video_range` metros y con máximo dos videos a la vez; lejos, la pantalla vuelve a mostrar la imagen por defecto.
- Una descarga que falla, está corrupta, pesa de más o no tiene el hash declarado se descarta y se conserva el contenido anterior. Un id de pantalla o de computador que el catálogo no conoce se reporta una vez y se queda con lo predeterminado.
- El overlay F1 muestra la revisión del catálogo, el número de pantallas de la escena y el estado del último refresco.
- El mensaje `displays_updated` del WebSocket aún no se usa: un cambio llega a la experiencia dentro del intervalo de refresco.

## Muro de aliados

`world/partner_wall/partner_wall.tscn` es el tablero de la recepción, impreso en la pared a la derecha de la campana: el encabezado, los logotipos de la Alcaldía y de RIWI, y la ventana de un navegador con un **número fijo de espacios**, doce en tres filas de cuatro, que son los hijos de su nodo `Slots`. Cada espacio muestra el logo de una empresa aliada de RIWI. La escena no depende de su lugar, así que se puede mover a cualquier pared. Su imagen y los logos por defecto los dibuja `npm run godot:ui` a partir de `apps/web/godot-ui/decals.tsx`.

| Pieza | Responsabilidad |
| --- | --- |
| `PartnerWall` | Es dueño de los espacios, las páginas y el muro por defecto, y conecta las piezas siguientes. |
| `PartnerDirectory` | Pide `GET /experience/partners` al iniciar y luego cada `refresh_interval` con `If-None-Match`, así que una lista sin cambios cuesta un `304`. Expone la `revision` y el estado de la última actualización. |
| `PartnerLogo` | Un aliado validado de la lista. Una entrada sin URL de logo o sin `sha256` válido se descarta por sí sola. |
| `RemoteTextureLoader` | Descarga, caché y subida de la textura **compartidas**. Ver más abajo. |
| `partner_logo.gdshader` | El único shader de todos los espacios. Imprime el logo como tinta sobre la pared: el fondo blanco de una imagen desaparece y un logo blanco pasa a ser oscuro. |
| `BackendRestUrl` | Deriva el origen HTTP de la URL WebSocket: `wss://host/ws/experience` pasa a `https://host`. |

El muro nunca bloquea la experiencia. Empieza con el tablero por defecto incluido en la build, con los cuatro aliados pintados en la pared real, y cambia los logos a medida que llegan. Sin URL de backend, solo se muestra el muro por defecto.

- **Espacios.** Los aliados llenan los espacios en orden. Un espacio sin aliado muestra la pared. Con más aliados que espacios, el muro pasa de página cada `page_interval` segundos y descarga la siguiente con antelación. Una lista vacía devuelve el muro por defecto.
- **Fallos.** Una actualización fallida de la lista, o un logo que no se puede cargar, deja el muro como estaba: los últimos logos descargados, o los de por defecto. Cada logo se trata por separado, así que un fallo nunca afecta a los demás. Una actualización fallida registra una sola advertencia y el siguiente intento se hace tras `MIN_REFRESH_INTERVAL` (60 s).
- **Shader.** Cada espacio tiene su propio `ShaderMaterial` sobre el mismo shader. El logo se ajusta con `contain`, así que nunca se recorta, sobre un panel neutro que se ve a través de sus partes transparentes, con una ligera emisión para que se lea en la sombra. Las texturas llevan mipmaps.
- **Actualización.** El intervalo es `refresh_interval` (300 s por defecto) y nunca baja de 60 s, como se acordó con el backend. Una respuesta cuya `revision` es la que ya se muestra se ignora.
- **Overlay de depuración.** Con `F1`, el overlay añade la `revision` de los aliados, la página, cuántos logos de la página visible están cargados y el estado de la última actualización (actualizado, sin cambios, fallido con su motivo, o sin backend).

### Descarga y caché compartidas

`RemoteTextureLoader` es la única clase que descarga imágenes remotas para la experiencia, y las pantallas del juego la reutilizarán. Quien la usa llama a `request(url, sha256, declared_bytes)` y recibe `texture_ready` o `texture_failed`.

- **Caché.** Los archivos se guardan en `user://`, en la carpeta de `cache_directory` (`user://partner_logos` para el muro), con el `sha256` como nombre. Un archivo en la caché se lee del disco y no se vuelve a descargar, lo que también funciona sin conexión. Un archivo descargado solo se guarda en la caché cuando se decodifica bien. `prune_cache()` borra los archivos que la lista actual ya no usa, de modo que un `sha256` nuevo reemplaza a su archivo. Usa una carpeta por consumidor.
- **Validación.** El tamaño anunciado por el backend y el descargado se comparan con `max_download_bytes` (1 MiB); los bytes deben dar el `sha256` declarado; el tipo se detecta por el contenido (PNG, JPEG o WebP, nunca SVG) y la cabecera se lee antes de decodificar, así que una imagen mayor que `max_source_dimension` (4096 px) o cortada se descarta sin decodificarla. Cada fallo se informa con un motivo de `Failure`, y `is_permanent()` distingue un archivo malo, que no se reintenta mientras siga en la lista, de un error de red, que se reintenta en la siguiente actualización.
- **Coste.** Como máximo `max_parallel_downloads` (2) archivos se descargan a la vez y se decodifica una imagen por fotograma. Las imágenes se reducen a `max_texture_dimension`, que fija la calidad de render, y reciben mipmaps.

### Decisiones

El issue las dejó abiertas. Estos son los valores por defecto, y se pueden cambiar sin tocar el backend:

| Decisión | Por defecto |
| --- | --- |
| Espacios | 8, en dos filas de cuatro. Añade o quita hijos `MeshInstance3D` bajo `Slots` para cambiarlo. |
| Más aliados que espacios | El muro rota de página cada 20 s. El backend también puede limitar la lista. |
| Lugar | Provisional: la acera contra la cerca del lote de la sede. |
| Interacción | Ninguna. La respuesta pública no incluye el sitio web de un aliado. |

### Qué debe ofrecer el backend

La build web corre en el navegador, así que el backend y el host de los archivos deben responder al preflight de CORS de la cabecera `If-None-Match` (`Access-Control-Allow-Headers`), exponer `ETag` a la página (`Access-Control-Expose-Headers`) y enviar `Access-Control-Allow-Origin` en los archivos de logo. Sin `ETag` el muro sigue funcionando, pero descarga la lista completa cada vez en lugar de recibir un `304`.

## Calidad de render

El shader de Sky3D lee la hora y la dirección del sol, así que Godot redibuja su mapa de radiancia en cada fotograma, y el glow y el lens flare añaden pasadas a pantalla completa. Algunas GPU de teléfono pierden el contexto WebGL o fallan al dibujarlo. `world/quality/render_quality.gd` aplica uno de tres perfiles al iniciar el mundo:

| Perfil | Qué dibuja |
| --- | --- |
| Alta | Todo: Sky3D con nubes y ciclo de día, glow y lens flare. |
| Media | Sky3D se reemplaza por `LightSky`, una esfera con un degradado, el sol, nubes que se mueven y estrellas. El sol conserva sus sombras hasta 45 m, y no hay glow, reflejos ni lens flare. El ciclo de día y el clima se manejan con valores de color planos, ver [Ciclo de día y clima](#ciclo-de-dia-y-clima). |
| Baja | Como la media, pero sin sombras del sol, así que el sol no ilumina las salas: si no, atravesaría el techo. |

El perfil sale, en orden, de `?quality=low|medium|high` en la URL del juego, de la clave `riwi_graphics_quality` de `localStorage` y del dispositivo: los teléfonos y los táctiles empiezan en media y el resto en alta. La página y el juego comparten el origen, así que la landing escribe esa clave: el diálogo de consentimiento deja elegir la calidad antes de entrar, y el botón de engranaje de la experiencia expandida la cambia y recarga el juego. Ambos aconsejan bajarla si la experiencia se cierra, se ve en negro o va lenta.

Los perfiles más ligeros también protegen el muro de aliados. Las texturas descargadas en ejecución se reducen a 1024 px en alta, 512 px en media y 256 px en baja (`RenderQuality.texture_max_size()`).

El script de exportación también inyecta `.github/scripts/godot-web-recovery.js` en la página. Limita la relación de píxeles (1,5 en táctiles y 1 en el perfil bajo), y cuando el navegador pierde el contexto WebGL pone `riwi_graphics_quality` en `low`, recarga una vez y, si vuelve a ocurrir, muestra un aviso con el nombre de la GPU y un botón "Reintentar". Cuando el navegador tiene WebGL2 desactivado, algo que Chrome hace tras varios fallos de la GPU, explica que hay que cerrar el navegador por completo y volver a abrirlo.

## Primera pantalla del juego instalado

Las builds de escritorio y Android abren `ui/lobby/lobby.tscn` en vez de la sede. Los presets añaden la característica `installed`, y `project.godot` cambia la escena principal para ella; la web y el editor abren la sede directamente. La pantalla es liviana a propósito, para que funcione en los dispositivos donde la sede falla:

- **Permiso de analítica.** La misma regla de la página web: sin él, el visitante no puede entrar. `AnalyticsConsent` guarda la decisión en `riwi_analytics_consent`. Retirarlo borra el UUID del visitante y los eventos en cola, y conserva el progreso.
- **Calidad gráfica.** Alta, media o baja. Un cambio hecho dentro de la sede vuelve a cargar el mundo.
- **Actualizaciones.** `GameUpdater` corre aquí, así que una versión que no logra abrir la sede todavía se puede reemplazar.
- **Informe del cierre.** `StartupWatch` anota hasta dónde llegó el arranque: `loading`, `building` y `drawing`, hasta que la sede lleva cinco segundos dibujándose. Si el último arranque no terminó, la pantalla baja la calidad a baja y muestra un informe para copiar, con el dispositivo, la GPU, la etapa y las últimas líneas del registro. Desde Android 11 añade por qué el sistema cerró el juego, y desde Android 13 las librerías de un cierre nativo. El juego nunca envía el informe, y se le quitan los identificadores.

## Renderer de la app de Android

La app de Android usa el renderer Mobile, sobre Vulkan, y pasa a OpenGL en los teléfonos sin Vulkan. El controlador OpenGL de la PowerVR BXM-8-256, la GPU de teléfonos como el Moto G54 y el G73, cierra, según los reportes, los juegos de Godot en cuanto dibujan una malla con el renderer Compatibility ([godot#91916](https://github.com/godotengine/godot/issues/91916)), así que bajar la calidad no ayuda. La build web sí abre en esos teléfonos, porque el navegador traduce antes los shaders, aunque la calidad alta puede perder el contexto WebGL.

`project.godot` también apaga la caché de pipelines en los teléfonos: el controlador Vulkan de la misma GPU [puede cerrarse al leer una caché guardada por un arranque anterior](https://forums.imgtec.com/t/powervr-b-series-1-15-6133110-on-bxm-8-256-dimensity-7020-ten-vulkan-driver-issues-with-evidence/4334). Revisa en los dos renderers cualquier cambio de materiales o luces, porque Mobile muestra el sol un poco más suave. Para verlo en un computador, ejecuta el proyecto con `--rendering-method mobile`.

Vulkan compila un pipeline por cada tipo de material la primera vez que se dibuja, y en esa GPU eso tarda minutos. `RenderWarmup` (en `experience/startup/`) dibuja un tipo por cuadro detrás de una pantalla de carga, para que la barra avance, y anota los lentos para el informe del cierre. Para tener pocos pipelines, la app nunca cambia el antialiasing en ejecución, así que el 2x de `project.godot` vale para todas las calidades. Los shaders de la app pueden usar dos varyings como máximo, porque los teléfonos admiten 16 y Godot ocupa los demás.

La app usa ocho hilos de trabajo en todos los teléfonos (`threading/worker_pool/max_threads.mobile`). Con uno por núcleo, un teléfono con pocos núcleos puede quedarse para siempre en la pantalla de carga: el hilo que carga el mundo y el que dibuja esperan los dos a que uno libre compile un shader.

La regulación de fotogramas de Android (Swappy) está apagada. Baja los FPS a un escalón estable cuando los fotogramas son lentos, y tras la larga preparación de los gráficos un Moto G54 se quedaba en 15 FPS hasta salir de la app y volver. El juego no suena hasta que esa preparación termina.

### Opciones durante la experiencia

`GraphicsOptions` (en `world/quality/`) guarda tres opciones que cambian al momento, por encima del perfil:

- **Resolución del mundo.** El mundo 3D se dibuja con una parte de los píxeles de la pantalla y la interfaz sigue nítida. Un teléfono empieza con la parte más cercana a 720 píxeles en su lado corto.
- **Sombras del sol.** Encendidas o apagadas en media y baja. En alta siempre están, porque las maneja Sky3D.
- **Fotogramas por segundo.** Un interruptor muestra el contador y ocho botones eligen su lugar. En la página web, los lados izquierdo y derecho están libres de sus botones.

Están en el menú de depuración en todas partes. El juego instalado también las tiene en `SettingsPanel`, que el botón **Ajustes** y el botón atrás de Android abren sobre el mundo, así que cerrarlo no carga nada.

## Ciclo de día y clima

El campus muestra el momento real de Barranquilla: su día o su noche y su clima. `EnvironmentSync` (en `world/environment/`) tiene el comportamiento y `RenderQuality` decide cuánto de eso aguanta cada dispositivo. La hora y el clima son solo visuales: nada de este código toca al visitante, la cámara, el movimiento ni el progreso guardado, y las partículas de lluvia no tienen colisión.

### Flujo de datos

1. El juego arranca de inmediato con un **día despejado a la hora del dispositivo convertida a America/Bogota** (UTC-5, sin horario de verano). Nunca espera al backend.
2. `EnvironmentClient` consulta `GET /experience/environment` (issue #54) en segundo plano. La dirección es el origen de la URL WebSocket del backend con `ws` convertido en `http` y `wss` en `https`, así que `wss://api.example.com/ws/experience` pasa a ser `https://api.example.com/experience/environment`. La experiencia nunca llama a un proveedor de clima y la build no lleva clave ni URL de proveedor. Sin URL del backend solo corre el estado por defecto.
3. Consulta cada 5 minutos (`poll_seconds`, nunca menos de 60 s). Un intento fallido registra **una** advertencia y se reintenta a los 60 s.
4. Cada respuesta pone el reloj del día en `local_time` (menos la edad de una respuesta en caché cuando el reloj del dispositivo coincide con `generated_at`) y arranca una transición al nuevo clima. Después el reloj corre solo en tiempo real, así que un fallo deja la experiencia con el último estado conocido y su propio reloj.

`DayClock` nunca salta: una corrección lo mueve por el camino más corto del día a una hora de reloj por segundo, así que una deriva es invisible y una zona horaria distinta es un barrido rápido del cielo. `WeatherBlend` hace la transición entre dos `WeatherProfile` en 8 segundos.

La respuesta se usa a la defensiva: un `weather` que es `null`, tiene una `condition` desconocida o lleva más de 3 horas `stale` conserva la última condición válida (o el despejado por defecto). Una respuesta sin `local_time` utilizable cuenta como un intento fallido. Solo `condition` maneja el aspecto; los demás números del clima todavía no se usan.

### Fases y condiciones

El aspecto es una función continua de la hora local, el amanecer y el atardecer, así que noche, alba, día y ocaso se funden sin cortes. La fase del overlay sale del reloj (el alba y el ocaso duran 45 minutos a cada lado del amanecer y del atardecer), y el overlay muestra también la fase que reportó el backend.

| Condición | Nubes | Luz | Niebla | Lluvia |
| --- | --- | --- | --- | --- |
| `clear` | Base del día despejado de la escena | Completa | Base | No |
| `partly_cloudy` | Más cobertura | Algo más tenue | Base | No |
| `cloudy` | Casi cubierto, más gris | Cerca de la mitad | Base | No |
| `fog` | Cubierto | Tenue | Espesa, poca visibilidad | No |
| `drizzle` | Cubierto | Tenue | Bruma ligera | Ligera |
| `rain` | Cubierto, oscuro | Más tenue | Bruma | Media |
| `heavy_rain` | Cubierto, más oscuro | Muy tenue | Más bruma | Fuerte |
| `thunderstorm` | Cubierto, lo más oscuro | Muy tenue | Más bruma | Fuerte, y un relámpago cada 5 a 16 segundos |

Los números viven en `WeatherCatalog`, la única fuente de verdad. El día despejado es el aspecto con el que se ajustó el exterior (AgX, niebla 0,0015, el destello del sol), y las demás condiciones solo se alejan de él.

### Por perfil de calidad

| Perfil | Cielo y luz | Partículas de lluvia con la lluvia más fuerte |
| --- | --- | --- |
| Alta | Sky3D sigue los datos: recibe la latitud, la longitud y la zona horaria de Barranquilla, el reloj le pone la hora y el clima cambia su cobertura de nubes, la energía de la luz, la exposición y el disco solar. La niebla del clima es la niebla integrada del `Environment`. El destello del sol se apaga con las nubes. | 2400 |
| Media | El `LightSky` toma sus colores de `SkyPalette`, grises y atenuados por el clima. Una luz direccional sigue a `SunPath` y hace de luna de noche. La niebla es la integrada. | 700 |
| Baja | Igual que la media, sin sombras del sol. | 220, simuladas a 30 fps |

Media y Baja nunca ejecutan un shader de cielo que lea el tiempo: los colores y la luz se recalculan en la CPU cuatro veces por segundo, o a 30 Hz mientras el clima cambia o cae un relámpago. La lluvia es un `GPUParticles3D` de quads alineados con la velocidad que sigue a la cámara, nunca una pasada a pantalla completa. En los teléfonos el clima se reduce, no se quita.

### Forzar un estado

Un estado forzado muestra cualquier fase y condición sin esperar al clima real. Congela el reloj, nunca contacta al backend y el overlay indica que está forzado. El valor es una lista con una fase (`night`, `dawn`, `day`, `dusk`) y una condición, en cualquier orden; la mitad que falte conserva la actual.

| Dónde | Cómo |
| --- | --- |
| Web | `?env=night,rain` en la URL del juego o de la página que lo incrusta (comparten origen) |
| Editor o escritorio | `--env=night,rain` como argumento de usuario (`godot --path apps/godot -- --env=night,rain`), o `RIWI_ENV=night,rain` en `apps/godot/.env` |

Las horas forzadas son las 22:00 para `night`, las 06:15 para `dawn`, las 10:30 para `day` y las 17:24 para `dusk`.

### Decisiones

- **Tiempo real.** El ciclo de día corre en tiempo real con el reloj real como punto de partida. El ciclo anterior de 120 minutos por día desaparece. Un ciclo más rápido para demos se puede añadir después sin tocar el flujo de datos.
- **Lluvia envolvente.** `RainSounds` cambia lo que se oye según el lugar: afuera la lluvia abierta; bajo techo, las gotas sobre la cubierta, más fuertes cuanto más adentro, y la lluvia de la calle entrando desde cada puerta, ventana o arco. Una puerta abierta deja pasar más. Junto al borde de un techo se oye gotear.
- **Luces del campus.** `NightLights` enciende de noche todas las farolas: cada una deja un círculo de luz en el suelo, y las más cercanas son luces reales sin sombras, ocho en alta, tres en media y ninguna en baja. `NightSpill` ilumina la plaza desde el pasillo cubierto, y `LitSign` las letras del letrero de RIWI, cada una con su color.
- **Piso mojado.** `WetGround` oscurece y hace brillar las calles en unos segundos de lluvia y las deja secar poco a poco. `Puddles` es una lámina de agua que solo se dibuja con el piso mojado: en Alta refleja lo que hay en pantalla, en Media solo el cielo y en Baja no hay. `RainSplashes` rompe las gotas donde caen, con un rayo desde arriba, así que nada salpica bajo techo.
- **Baja.** Baja conserva el clima en color, niebla y una lluvia ligera en lugar de quitarlo.
- **Suelo mojado.** No se hizo: exigiría cambiar los materiales de los modelos GLB.
- **Lluvia bajo techo.** Las gotas no se dibujan dentro de la sede (`CampusArea`), pero sí se ven caer afuera por los arcos y las puertas. En las zonas cubiertas de la Fábrica todavía llueve.
- **Amanecer y atardecer.** Sky3D calcula su propio sol con la astronomía de la ciudad, así que en el perfil alto el sol puede diferir unos minutos del amanecer y del atardecer del backend. Los demás perfiles siguen los valores del backend.

## Configuración

| Ajuste | Dónde | Efecto |
| --- | --- | --- |
| `RIWI_BACKEND_URL` | `apps/godot/.env` | URL WebSocket del backend al trabajar en el editor. Tiene prioridad sobre el ajuste del proyecto. |
| `RIWI_ENV` | `apps/godot/.env` | Fuerza una fase y una condición, por ejemplo `night,rain`, ver [Forzar un estado](#forzar-un-estado). |
| `riwi/backend_url` | Ajustes del proyecto | La URL de una build exportada, escrita por el workflow de build. Ver [Despliegue](../deployment.md#url-del-backend). |
| `application/config/version` | Ajustes del proyecto | La **versión de la experiencia**. Súbela cuando un cambio invalide las posiciones guardadas, como un nuevo diseño del nivel; los visitantes con progreso anterior solo podrán empezar de nuevo. |

Sin URL, el juego nunca intenta conectar y el cielo corre con el reloj del dispositivo y un día despejado.

## Convenciones

Las reglas de este proyecto están en `.agents/AGENTS.md`. Las que dan forma al código:

- Tipa cada variable, constante, parámetro, valor de retorno y parámetro de señal.
- Archivos en `snake_case`, `class_name` en `PascalCase`, estado privado con prefijo `_`. Expón el comportamiento con métodos tipados y pequeños.
- Documenta las APIs públicas y el comportamiento no evidente con bloques `##`, en inglés. Nunca uses cadenas `"""`.
- Prefiere composición y señales a la herencia profunda. Agrupa los scripts por dominio y deja cada escena junto a su script.
- Construye escenas y recursos con las herramientas MCP de Godot cuando sea posible, en lugar de editar `.tscn` y `.tres` a mano.
- El addon Sky3D reescribe su hora del día en la escena cada vez que el editor guarda `campus_world.tscn`. Revisa el diff de ese archivo y revierte el ruido antes de hacer commit.

## Addons

| Addon | Propósito |
| --- | --- |
| Sky3D | Cielo y luz de día y de noche |
| Virtual Joystick DX | El joystick en pantalla de los controles táctiles |
| Godot AI | Herramientas del editor para clientes MCP. Solo del editor: el CI lo elimina antes de importar y la exportación lo excluye |
