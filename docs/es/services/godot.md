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
│   ├── experience_session.gd         # Orquesta la sesión y el flujo de arranque
│   ├── session_context.gd            # Datos compartidos por los estados de arranque
│   ├── states/                       # resolving, choosing y active
│   ├── visitor_identity.gd           # UUID v4
│   ├── visitor_progress.gd           # Instantánea inmutable del progreso
│   ├── progress_store.gd             # Guarda el progreso
│   ├── browser_storage.gd            # localStorage en Web, un archivo en el resto
│   ├── backend_connection.gd         # WebSocket con reconexión
│   └── environment_config.gd         # Lectura de .env y del ajuste del proyecto
├── state_machine/                    # StateMachine y State reutilizables
├── ui/
│   ├── touch_controls/               # Joystick, área de mirada y botón de salto
│   ├── debug_overlay/                # Overlay de F1
│   ├── resume_prompt/                # Continuar o empezar de nuevo
│   └── connection_indicator/         # Banner "Sin conexión"
├── world/
│   ├── campus/                       # campus_world.tscn, la escena principal
│   ├── exterior/                     # exterior_level.tscn y el modelo riwi_exterior.glb
│   ├── fabrica/                      # fabrica_level.tscn y el modelo fabrica_cultura.glb
│   ├── environment/                  # Ciclo de día y clima sincronizados con Barranquilla, y la lluvia
│   ├── quality/                      # Perfiles de render, del más rico al más ligero
│   └── effects/sun_flare/            # Destello de lente al mirar al sol
└── addons/                           # sky_3d, virtual_joystick_DX, godot_ai
```

La escena principal, `world/campus/campus_world.tscn`, contiene el cielo, las calles, la Fábrica, el `EnvironmentSync`, el `RainEffect`, el `SunFlare`, el `Visitor`, los `TouchControls`, el `ResumePrompt`, el `ConnectionIndicator`, el `ExperienceSession` y el `DebugOverlay`. Su script solo los conecta entre sí.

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

`ExperienceSession` es el punto de entrada de todo lo relacionado con el visitante. Expone el UUID del visitante, el estado de la conexión, la hora del último guardado y la sala actual, emite `progress_captured` y `connection_status_changed`, y ofrece `retry_connection()`. Exporta `capture_interval`, `restore_timeout` y las dos tolerancias de cambio, que son los valores descritos en [Sincronización del progreso](../progress-sync.md).

El flujo de arranque, los datos y los mensajes están documentados en [Arquitectura](../architecture.md#flujo-de-arranque) y [Sincronización del progreso](../progress-sync.md).

### Máquina de estados

`StateMachine` ejecuta un `State` a la vez. Un estado nunca cambia de estado por sí mismo: emite `transition_requested` y la máquina hace el cambio, llamando a `exit()` en el estado anterior y a `enter()` en el nuevo. Úsala para cualquier flujo con más de dos estados.

### Interfaz

| Escena | Capa | Propósito |
| --- | --- | --- |
| `TouchControls` | 1 | Entrada táctil; visible solo en pantallas táctiles |
| `DebugOverlay` | 100 | `F1`, o el botón del insecto de la experiencia expandida en los deploys de `dev`: FPS, posición, rotación, inclinación de la cámara, sala, UUID, estado de la conexión, tiempo desde el último guardado y el estado del cielo (hora local, fase, condición del clima y resultado de la última consulta) |
| `ConnectionIndicator` | 80 | Banner que aparece mientras el backend no es alcanzable, con un botón **Reintentar** |
| `ResumePrompt` | 90 | Mensaje de carga a pantalla completa y la elección **Continuar** / **Empezar de nuevo** |

Todo el texto que ve el visitante está en español.

## Calidad de render

El shader de Sky3D lee la hora y la dirección del sol, así que Godot redibuja su mapa de radiancia en cada fotograma, y el glow y el lens flare añaden pasadas a pantalla completa. Algunas GPU de teléfono pierden el contexto WebGL o fallan al dibujarlo. `world/quality/render_quality.gd` aplica uno de tres perfiles al iniciar el mundo:

| Perfil | Qué dibuja |
| --- | --- |
| Alta | Todo: Sky3D con nubes y ciclo de día, glow y lens flare. |
| Media | Sky3D se reemplaza por el cielo procedural de Godot, un degradado con el sol. El sol conserva sus sombras, y no hay glow, reflejos ni lens flare. El ciclo de día y el clima se manejan con valores de color planos, ver [Ciclo de día y clima](#ciclo-de-dia-y-clima). |
| Baja | Como la media, pero con un color de cielo plano y sin sombras del sol. |

El perfil sale, en orden, de `?quality=low|medium|high` en la URL del juego, de la clave `riwi_graphics_quality` de `localStorage` y del dispositivo: los táctiles empiezan en media y el resto en alta. La página y el juego comparten el origen, así que la landing escribe esa clave: el diálogo de consentimiento deja elegir la calidad antes de entrar, y el botón de engranaje de la experiencia expandida la cambia y recarga el juego. Ambos aconsejan bajarla si la experiencia se cierra, se ve en negro o va lenta.

El script de exportación también inyecta `.github/scripts/godot-web-recovery.js` en la página. Limita la relación de píxeles (1,5 en táctiles y 1 en el perfil bajo), y cuando el navegador pierde el contexto WebGL pone `riwi_graphics_quality` en `low`, recarga una vez y, si vuelve a ocurrir, muestra un aviso con el nombre de la GPU y un botón "Reintentar". Cuando el navegador tiene WebGL2 desactivado, algo que Chrome hace tras varios fallos de la GPU, explica que hay que cerrar el navegador por completo y volver a abrirlo.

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
| Media | El cielo procedural toma sus colores de `SkyPalette`, grises y atenuados por el clima. Una luz direccional sigue a `SunPath` y hace de luna de noche. La niebla es la integrada. | 700 |
| Baja | Igual que la media, con un color de fondo plano y sin sombras del sol. | 220, simuladas a 30 fps |

Media y Baja nunca ejecutan un shader que lea el tiempo: los colores y la luz se recalculan en la CPU cuatro veces por segundo, o a 30 Hz mientras el clima cambia o cae un relámpago. La lluvia es un `GPUParticles3D` de quads alineados con la velocidad que sigue a la cámara, nunca una pasada a pantalla completa. En los teléfonos el clima se reduce, no se quita.

### Forzar un estado

Un estado forzado muestra cualquier fase y condición sin esperar al clima real. Congela el reloj, nunca contacta al backend y el overlay indica que está forzado. El valor es una lista con una fase (`night`, `dawn`, `day`, `dusk`) y una condición, en cualquier orden; la mitad que falte conserva la actual.

| Dónde | Cómo |
| --- | --- |
| Web | `?env=night,rain` en la URL del juego o de la página que lo incrusta (comparten origen) |
| Editor o escritorio | `--env=night,rain` como argumento de usuario (`godot --path apps/godot -- --env=night,rain`), o `RIWI_ENV=night,rain` en `apps/godot/.env` |

Las horas forzadas son las 22:00 para `night`, las 06:15 para `dawn`, las 10:30 para `day` y las 17:24 para `dusk`.

### Decisiones

- **Tiempo real.** El ciclo de día corre en tiempo real con el reloj real como punto de partida. El ciclo anterior de 120 minutos por día desaparece. Un ciclo más rápido para demos se puede añadir después sin tocar el flujo de datos.
- **Sin audio de lluvia por ahora.** La experiencia no tiene sonido, así que no se añadió.
- **Luces del campus.** Las farolas y las ventanas que se encienden de noche esperan a los modelos de la sede.
- **Baja.** Baja conserva el clima en color, niebla y una lluvia ligera en lugar de quitarlo.
- **Suelo mojado.** No se hizo: exigiría cambiar los materiales de los modelos GLB.
- **Lluvia bajo techo.** Las partículas no se ocultan, así que la lluvia también cae dentro de zonas cubiertas como la Fábrica.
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
