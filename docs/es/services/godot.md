# Juego (Godot)

El tour 3D de la sede. Es un proyecto de Godot 4.7 escrito en GDScript tipado, renderizado con GL Compatibility para que funcione en Web, con Jolt como motor de física.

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
│   ├── debug_overlay/                # Overlay de F1
│   ├── resume_prompt/                # Continuar o empezar de nuevo
│   └── ui_translations.gd            # Textos en español e inglés
├── world/
│   ├── campus/                       # campus_world.tscn, la escena principal
│   ├── exterior/                     # exterior_level.tscn y el modelo riwi_exterior.glb
│   ├── fabrica/                      # fabrica_level.tscn y el modelo fabrica_cultura.glb
│   ├── partner_wall/                 # Muro de logos de aliados alimentado por GET /experience/partners
│   ├── quality/                      # Perfil de render más ligero para dispositivos táctiles
│   └── effects/sun_flare/            # Destello de lente al mirar al sol
└── addons/                           # sky_3d, virtual_joystick_DX, godot_ai
```

La escena principal, `world/campus/campus_world.tscn`, contiene el cielo, las calles, la Fábrica, el `SunFlare`, el `PartnerWall`, el `Visitor`, los `TouchControls`, el `ResumePrompt`, el `ExperienceSession`, el `PageBridge`, el `LayoutController`, el `AnalyticsSession` y el `DebugOverlay`. Su script solo los conecta entre sí.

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
| `max_pitch_degrees` | 80° | Límite de la cámara hacia arriba y abajo |

## Entrada

| Acción | Asignaciones por defecto |
| --- | --- |
| `move_forward`, `move_back`, `move_left`, `move_right` | `W` `S` `A` `D`, las flechas y el stick izquierdo |
| `jump` | `Espacio` y el botón inferior de un mando |
| `toggle_debug` | `F1` |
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
| `DebugOverlay` | 100 | `F1`, o el botón del insecto de la experiencia expandida en los deploys de `dev`: FPS, posición, rotación, inclinación de la cámara, sala, UUID, tiempo desde el último guardado y el estado del muro de aliados |
| `ResumePrompt` | 90 | La elección a pantalla completa **Continuar** / **Empezar de nuevo** |

Todo el texto que ve el visitante está en español.

## Muro de aliados

`world/partner_wall/partner_wall.tscn` es una escena reutilizable: un tablero con un título y un **número fijo de espacios**, ocho en dos filas de cuatro, que son los hijos de su nodo `Slots`. Cada espacio muestra el logo de una empresa aliada de RIWI. El muro está colocado de forma provisional en `campus_world.tscn`, sobre la acera contra la cerca del lote de la sede y de cara a la calle, hasta que se modele el edificio de la sede. Mover o rotar ese nodo mueve todo el muro; no hay que cambiar código.

| Pieza | Responsabilidad |
| --- | --- |
| `PartnerWall` | Es dueño de los espacios, las páginas y el muro por defecto, y conecta las piezas siguientes. |
| `PartnerDirectory` | Pide `GET /experience/partners` al iniciar y luego cada `refresh_interval` con `If-None-Match`, así que una lista sin cambios cuesta un `304`. Expone la `revision` y el estado de la última actualización. |
| `PartnerLogo` | Un aliado validado de la lista. Una entrada sin URL de logo o sin `sha256` válido se descarta por sí sola. |
| `RemoteTextureLoader` | Descarga, caché y subida de la textura **compartidas**. Ver más abajo. |
| `partner_logo.gdshader` | El único shader de todos los espacios. |
| `BackendRestUrl` | Deriva el origen HTTP de la URL WebSocket: `wss://host/ws/experience` pasa a `https://host`. |

El muro nunca bloquea la experiencia. Empieza con el muro por defecto incluido en la build, un `default_logo.webp` en cada espacio, y cambia los logos a medida que llegan. Sin URL de backend, solo se muestra el muro por defecto.

- **Espacios.** Los aliados llenan los espacios en orden. Un espacio sin aliado muestra un panel neutro. Con más aliados que espacios, el muro pasa de página cada `page_interval` segundos y descarga la siguiente con antelación. Una lista vacía devuelve el muro por defecto.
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
| Media | Sky3D se reemplaza por el cielo procedural de Godot, un degradado con el sol. El día se detiene en la hora actual, el sol conserva sus sombras, y no hay glow, reflejos ni lens flare. |
| Baja | Como la media, pero con un color de cielo plano y sin sombras del sol. |

El perfil sale, en orden, de `?quality=low|medium|high` en la URL del juego, de la clave `riwi_graphics_quality` de `localStorage` y del dispositivo: los táctiles empiezan en media y el resto en alta. La página y el juego comparten el origen, así que la landing escribe esa clave: el diálogo de consentimiento deja elegir la calidad antes de entrar, y el botón de engranaje de la experiencia expandida la cambia y recarga el juego. Ambos aconsejan bajarla si la experiencia se cierra, se ve en negro o va lenta.

Los perfiles más ligeros también protegen el muro de aliados. Las texturas descargadas en ejecución se reducen a 1024 px en alta, 512 px en media y 256 px en baja, y la emisión de los logos solo se dibuja en alta (`RenderQuality.texture_max_size()` y `RenderQuality.emission_scale()`).

El script de exportación también inyecta `.github/scripts/godot-web-recovery.js` en la página. Limita la relación de píxeles (1,5 en táctiles y 1 en el perfil bajo), y cuando el navegador pierde el contexto WebGL pone `riwi_graphics_quality` en `low`, recarga una vez y, si vuelve a ocurrir, muestra un aviso con el nombre de la GPU y un botón "Reintentar". Cuando el navegador tiene WebGL2 desactivado, algo que Chrome hace tras varios fallos de la GPU, explica que hay que cerrar el navegador por completo y volver a abrirlo.

## Configuración

| Ajuste | Dónde | Efecto |
| --- | --- | --- |
| `RIWI_BACKEND_URL` | `apps/godot/.env` | URL WebSocket del backend al trabajar en el editor. Tiene prioridad sobre el ajuste del proyecto. |
| `riwi/backend_url` | Ajustes del proyecto | La URL de una build exportada, escrita por el workflow de build. Ver [Despliegue](../deployment.md#url-del-backend). |
| `application/config/version` | Ajustes del proyecto | La **versión de la experiencia**. Súbela cuando un cambio invalide las posiciones guardadas, como un nuevo diseño del nivel; los visitantes con progreso anterior solo podrán empezar de nuevo. |

Sin URL, el juego nunca intenta conectar.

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
