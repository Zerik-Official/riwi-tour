# Eventos de analítica

El juego envía sus eventos de analítica al backend por el WebSocket que ya usa (`/ws/experience`). No se envía, no se encola y no se crea nada antes de que el visitante acepte la analítica, ver [Puente con la página](page-bridge.md). Sin `RIWI_BACKEND_URL` los eventos se descartan en silencio y no se encola nada.

## Mensajes

| Dirección | `type` | Campos |
| --- | --- | --- |
| Juego a backend | `hello` | `uuid`, `session_id`, `experience_version`, `client` (`platform`, `device_class`, `locale`). Se envía cada vez que la conexión se abre |
| Backend a juego | `session` | `uuid`, `session_id`, `heartbeat_interval_seconds`, `server_time` (segundos Unix) |
| Juego a backend | `heartbeat` | `seq` (crece de uno en uno, empieza en 1 en cada sesión), `occurred_at`, `active_seconds` desde el latido anterior, `state` (`active`, `idle` o `hidden`) |
| Juego a backend | `bye` | `reason`: `user_exit`, `navigated`, `page_closed` o `error`. Termina la sesión |
| Juego a backend | `events` | `events`: de 1 a 50 eventos, cada uno con `event_id`, `type`, `occurred_at` y `properties`. El `uuid` y el `session_id` salen de `hello` |
| Backend a juego | `events_ack` | `accepted`: lista de `event_id`; `rejected`: lista de `{ event_id, code }` |
| Backend a juego | `error` | `code`, `message` y, para `rate_limited`, `retry_after_seconds` |

## El emisor

`AnalyticsEmitter` es un nodo de `AnalyticsSession`. Su `emit(type, properties)` es la única forma de producir un evento:

- Valida el tipo y las propiedades contra `EventCatalog`. Solo se aceptan las propiedades que el contrato lista para el tipo, todas son obligatorias y cada una debe ser del tipo correcto. Un evento inválido no se encola; en el editor produce un error.
- Genera el `event_id` (UUID v4) y el `occurred_at`, ya corregido con la hora del servidor.
- Nunca bloquea el bucle de render y nunca le muestra un error al visitante.

### Lotes

Un lote sale cuando el evento más antiguo en espera tiene 2 segundos, apenas hay 20 eventos esperando, o de inmediato para `experience_exited` y `experience_completed`. Un lote tiene como máximo 50 eventos y sale solo después de la respuesta `session` de la conexión actual.

### Confirmación y reintentos

Un evento sale de la cola solo cuando aparece en `accepted` o `rejected` de un `events_ack`. Un evento enviado y no confirmado se envía otra vez a los 10 segundos, o tras una reconexión; el backend descarta los duplicados por `event_id`. Un evento rechazado se descarta y se registra una sola vez.

### Cola sin conexión

Mientras no hay conexión los eventos quedan en una cola de máximo **200** eventos, en memoria y guardada en `localStorage` (clave `riwi_event_queue`) cada 2 segundos, así que recargar no los pierde. Los eventos de más de 24 horas se descartan, los más viejos primero, y lo descartado se cuenta. Al reconectar, la cola se envía en orden.

### Reloj

El mensaje `session` trae la hora del servidor. El emisor guarda la diferencia con el reloj del dispositivo, así que un reloj equivocado no desplaza `occurred_at`. Los tiempos que comparan dos lecturas del dispositivo, como `saved_age_seconds`, usan solo el reloj del dispositivo.

### Límites de frecuencia

- El juego nunca produce más de 10 eventos por segundo de promedio (con una ráfaga de 50). Si lo hace, los eventos de menor prioridad se descartan y se cuentan; `experience_exited`, `experience_completed` y `interest_form_*` nunca se descartan.
- Cuando el backend responde `error` con `code: rate_limited`, el emisor deja de enviar durante `retry_after_seconds` (5 segundos si falta), conserva todo en la cola y continúa después. El visitante nunca lo ve.

## Tiempo de juego y latidos

`HeartbeatSender` mide la visita con un `PlayTimer`. El tiempo cuenta como **activo** solo mientras la experiencia está corriendo (no mientras el visitante elige entre continuar y empezar de nuevo), la pestaña es visible, la página no colapsó la experiencia y el visitante dio alguna entrada en los últimos 60 segundos. El estado es:

- `active`: hubo entrada en los últimos 60 segundos.
- `idle`: sin entrada durante 60 segundos; el tiempo deja de contar hasta la siguiente entrada.
- `hidden`: la pestaña no es visible (`document.hidden`) o la página colapsó la experiencia. El tiempo no cuenta.

Cada `heartbeat_interval_seconds` de la respuesta `session` (15 por defecto) el juego envía un `heartbeat`. Su temporizador no depende de los frames ni del procesamiento del mundo: en el navegador corre con un `setInterval`, así que sigue mientras la experiencia está colapsada y reporta `hidden` sin segundos activos. El backend cierra una sesión solo tras 120 segundos sin ningún mensaje, así que un visitante que habla con el asistente conserva la sesión.

Mientras no hay conexión el juego sigue produciendo un latido por intervalo, cada uno con su propio `occurred_at`, y los encola, aparte de los eventos, hasta **240** (una hora), en memoria. Al reconectar se envían en orden, así que ningún latido supera el tope del backend y se conserva el tiempo jugado durante la caída. Si el navegador retrasa el temporizador, igual se produce un latido por cada intervalo que pasó. Tras un error `rate_limited` no se envía nada hasta que pasen `retry_after_seconds`.

## El fin de la visita

La visita termina con exactamente un `experience_exited`. Cuando el navegador dispara `pagehide` (se cierra la pestaña, se recarga la página o se navega a otra), `ExitReporter`:

1. emite `experience_exited` (`reason: page_closed`, los segundos activos y la última sala) y lo envía de inmediato por el WebSocket;
2. envía `bye`;
3. envía el mismo evento, con el mismo `event_id`, con `navigator.sendBeacon` a `POST /analytics/events` como `{ "events": [ ... ] }` con el sobre completo (`visitor_uuid`, `session_id`, `source`, `app_version`), para que el backend lo cuente una sola vez.

Si la página se mata y no llega nada, el backend cierra la sesión por tiempo de espera. Cambiar a otra pestaña no es una salida: el latido sigue como `hidden`.

## Eventos que el juego emite hoy

| Tipo | Cuándo |
| --- | --- |
| `experience_started` | El visitante aceptó la analítica y se creó la identidad |
| `experience_resumed` | El visitante eligió **Continuar** |
| `experience_restarted` | El visitante eligió **Empezar de nuevo** |
| `connection_lost` | La conexión se cayó (`reason`: `closed`, o `connect_failed` si nunca se abrió) |
| `connection_restored` | La conexión volvió, con los segundos sin conexión y los eventos en cola |

Los demás tipos del catálogo los emiten las historias de las salas, los computadores, los formularios y el ciclo de vida de la sesión usando este emisor.

## Overlay de depuración

`F1` muestra el tiempo activo de la visita, el tiempo de reloj, el estado y los latidos en cola, y cuántos eventos hay en cola, los que el backend aceptó y rechazó y los descartados.
