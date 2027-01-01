# Backend

El backend **todavía no está implementado en este repositorio**. `apps/backend/` solo reserva la carpeta, y su dueño es quien lo construya. Esta página registra lo que el juego y la web esperan de él, para que ambos lados se desarrollen contra el mismo contrato.

## Stack previsto

FastAPI, SQLAlchemy y WebSockets, con un único servicio que expone las dos interfaces de abajo.

## Qué necesita el juego

Un endpoint WebSocket, `/ws/experience`, para la sesión y la analítica de la experiencia: sesiones, latidos y eventos, definidos en los issues *analytics: define the event contract, sessions and play time* (#11), *backend: handle experience sessions, heartbeats and events over the WebSocket* (#41) y *backend: bootstrap the FastAPI service with SQLAlchemy and the experience WebSocket* (#26). El backend **no guarda el progreso del visitante**: el progreso vive solo en el navegador (ver [Sincronización del progreso](../progress-sync.md)).

Requisitos que vienen del despliegue, no del protocolo:

- Accesible por `wss://`, porque la web se sirve por HTTPS.
- Acepta el origen de la web en la cabecera `Origin` del handshake, ya que ambos viven en entornos distintos.
- Nunca necesita credenciales del juego: el UUID es el único identificador.

## Qué necesita la web

Una API de analítica, usada cuando se define `VITE_API_URL`:

| Endpoint | Propósito |
| --- | --- |
| `POST /analytics/events` | Ingesta anónima de eventos: visita a sala, inicio y fin del tour, consentimiento, llamadas a la acción |
| `GET /admin/metrics/experience`, `GET /admin/metrics/assistant` | Datos agregados para el panel, descritos en [App web](web.md#métricas) |
| `POST /assistant/chat` | Opcional: respuestas del asistente zorrito. La web tiene respuestas locales como respaldo |

Las métricas son anónimas: tiempo por sala, origen UTM y ciudad aproximada, sin almacenar direcciones IP completas.

## Desarrollar el juego sin él

El juego funciona sin backend y guarda el progreso en el almacenamiento del navegador. Para ejercitar el WebSocket a medida que las historias de analítica lo añadan, ejecuta cualquier servidor desechable que implemente los mensajes de los issues anteriores y apunta `RIWI_BACKEND_URL` a él en `apps/godot/.env`. Un servidor así es una herramienta de pruebas y no pertenece al repositorio.
