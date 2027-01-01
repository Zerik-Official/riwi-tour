# Arquitectura

## Componentes

```mermaid
flowchart LR
    visitor["Visitante<br/>navegador"]
    subgraph web["App web (React + TypeScript)"]
        landing["Landing y /admin"]
        viewer["GodotViewer<br/>iframe"]
    end
    game["Juego<br/>exportación Web de Godot 4.8"]
    backend["Backend (previsto)<br/>FastAPI + SQLAlchemy"]
    storage[("localStorage")]

    visitor --> landing
    landing --> viewer
    viewer -- "carga /godot/index.html?utm_*" --> game
    game -- "uuid y progreso" --> storage
    game -. "WebSocket /ws/experience" .-> backend
    landing -. "REST /analytics/*" .-> backend
```

Las líneas punteadas son conexiones al backend, que todavía no forma parte del repositorio. Sin él, el panel de administración no está disponible y el juego guarda el progreso en `localStorage`.

| Componente | Responsabilidad | Es dueño de |
| --- | --- | --- |
| App web | Landing, asistente zorrito, aviso de consentimiento, panel de analítica y el visor que aloja el juego | Los parámetros UTM y los eventos de analítica de la sesión |
| Juego | Tour 3D en primera persona, identidad del visitante, guardado y reanudación del progreso | El UUID del visitante y el progreso guardado en el navegador |
| Backend | Guarda las sesiones y la analítica (previsto); nunca el progreso del visitante | La base de datos |

## Comunicación

- La web incrusta el juego en un `<iframe>` a pantalla completa y le pasa los parámetros UTM en la query de `/godot/index.html`. El juego está aislado de la app React a propósito: nunca corre en la misma página.
- El juego y la web comparten el origen del navegador, por lo que comparten `localStorage`. El juego usa las claves `riwi_visitor_uuid` y `riwi_visitor_progress`.
- El juego hablará con el backend por WebSocket para la sesión y la analítica, con mensajes JSON; el progreso nunca sale del navegador, ver [Sincronización del progreso](progress-sync.md). La web habla con el backend por REST.
- La página simuladora de `apps/web/public/godot/index.html` envía eventos `postMessage` (`riwi:godot_ready`, `riwi:room_viewed`) a su página padre. El juego real todavía no los envía.

## El juego

El juego es un único proyecto de Godot organizado por dominio. Cada escena está junto a su script y los archivos se nombran como la clase que definen.

| Carpeta | Contenido |
| --- | --- |
| `actors/visitor/` | El visitante en primera persona: movimiento, mirada y el recurso con los ajustes |
| `experience/` | Identidad, progreso, almacenamiento, la conexión WebSocket y la sesión que los une |
| `experience/states/` | Los estados del flujo de arranque |
| `state_machine/` | Las clases reutilizables `StateMachine` y `State` |
| `ui/` | Controles táctiles, overlay de depuración, aviso de reanudar e indicador de conexión |
| `world/` | La escena principal y el modelo de las calles exteriores |
| `addons/` | Plugins de terceros: Sky3D, Virtual Joystick DX y Godot AI |

Decisiones de diseño:

- **Composición y señales.** Clases pequeñas con una sola responsabilidad. Los hijos notifican hacia arriba con señales y los padres ordenan hacia abajo con llamadas tipadas.
- **Máquinas de estados para los flujos.** Los flujos con más de dos estados usan nodos `StateMachine` y `State`, nunca banderas booleanas. El flujo de arranque es uno.
- **Local primero.** Perder la conexión nunca interrumpe la visita. El progreso se guarda en el navegador con cada cambio y nunca necesita al backend.
- **GDScript tipado** con comentarios de documentación `##`, identificadores en inglés y textos para el jugador en español.

## Flujo de arranque

Cuando carga el nivel, `ExperienceSession` carga el progreso guardado y ejecuta el flujo de arranque como una máquina de dos estados.

```mermaid
stateDiagram-v2
    [*] --> choosing
    choosing --> active: continuar o empezar de nuevo
    choosing --> active: nada que reanudar
    active --> active: muestreo cada 2 s
```

| Estado | Qué hace |
| --- | --- |
| `choosing` | Congela al visitante. Sin progreso guardado, arranca en el punto de respawn. Con progreso, muestra el aviso **Continuar** o **Empezar de nuevo**. Un progreso guardado por otra versión de la experiencia solo se puede reiniciar. |
| `active` | Descongela al visitante y lo coloca en el inicio elegido. Muestrea al visitante cada 2 segundos, y guarda cada cambio en el navegador. |

El detalle de los datos y los mensajes está en [Sincronización del progreso](progress-sync.md).

## Registro

El juego imprime líneas cortas con prefijo en la consola: `[Experience]` para la sesión y `[Backend]` para la conexión. En una build Web se ven en la consola del navegador.
