# Puente con la página

El juego corre en un `<iframe>` de la página web, servido desde el mismo origen. Los dos hablan con `window.postMessage` y un conjunto pequeño de mensajes. La página decide qué aceptó el visitante y cómo se muestra la experiencia; el juego informa su estado y, cuando el visitante acepta la analítica, la identidad de la visita.

## Reglas

- Cada mensaje es un objeto JSON con un `type` que empieza por `riwi:` y `version: 1`. Todo lo demás se ignora.
- El juego solo acepta mensajes cuya fuente es su ventana padre y cuyo origen es el suyo. La página hace lo mismo con el iframe y envía con su propio origen como destino, así que ningún otro sitio puede leer ni inyectar mensajes.
- Sin ventana padre, que es el caso del editor, de escritorio y de las pruebas, el puente queda inerte. Entonces el editor hace seguimiento como si el visitante hubiera aceptado, el juego instalado sigue lo que el visitante eligió en su [primera pantalla](services/godot.md#primera-pantalla-del-juego-instalado), y un juego abierto solo en un navegador no lo hace.

## Mensajes

De la página al juego:

| Tipo | Campos | Significado |
| --- | --- | --- |
| `riwi:consent` | `analytics` (booleano) | El visitante aceptó o rechazó la analítica |
| `riwi:layout` | `mode`: `expanded` o `collapsed` | La experiencia ocupa la pantalla, o la página muestra el sitio con el juego todavía vivo |
| `riwi:locale` | `locale`: `es` o `en` | Idioma de los textos del juego |

Del juego a la página:

| Tipo | Campos | Significado |
| --- | --- | --- |
| `riwi:state` | `state`: `loading`, `choose`, `active` o `error` | En qué punto va el arranque. La página responde cada `loading` con el consentimiento, el idioma y el layout, así que no se pierde nada si el iframe carga después de la página |
| `riwi:ready` | `visitor_uuid`, `session_id`, `experience_version` | El visitante aceptó la analítica: la identidad existe y la sesión se creó |
| `riwi:error` | `stage`, `code` | El juego no puede arrancar |
| `riwi:menu` | `open` (booleano) | Se abrió o se cerró el menú de depuración. Mientras está abierto la página quita sus botones y avisos de encima del juego |
| `riwi:request_collapse` | ninguno | El juego pide a la página mostrar el sitio, por ejemplo para salir de la experiencia |

## Consentimiento e identidad

`AnalyticsSession` es una máquina de estados que espera `riwi:consent`:

```mermaid
stateDiagram-v2
    [*] --> awaiting_consent
    awaiting_consent --> tracking: analítica aceptada
    awaiting_consent --> declined: analítica rechazada
```

- Hasta la decisión no hay UUID, ni id de sesión, ni conexión al backend.
- `tracking` carga o crea el UUID del visitante, crea el id de sesión, avisa a la página con `riwi:ready`, abre la conexión al backend y la saluda con `hello` en cada conexión.
- `declined` no hace nada: la experiencia funciona, el progreso sigue guardándose en el navegador y no se envía nada.

La decisión se toma una vez por carga de la página.

## Experiencia colapsada

Cuando la página informa `collapsed`, `LayoutController` pausa el mundo, detiene el render, suelta el bloqueo del puntero y las teclas de movimiento que estén presionadas. La `AnalyticsSession` y la conexión al backend siguen corriendo, así que la visita no termina solo porque el visitante esté leyendo el sitio. Cuando la página informa `expanded` el mundo continúa exactamente donde estaba.

## Lado de la página

`services/experienceBridge.ts` define y valida los mensajes y `hooks/useExperienceBridge.ts` los conecta con React. `GodotViewer` usa el hook con el layout, el idioma y el consentimiento de la página.
