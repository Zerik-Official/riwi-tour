# Analytics events

The game sends its analytics events to the backend over the WebSocket it already uses (`/ws/experience`). Nothing is sent, queued or created before the visitor accepts the analytics, see [Page bridge](page-bridge.md). Without `RIWI_BACKEND_URL` the events are dropped silently and nothing is queued.

## Messages

| Direction | `type` | Fields |
| --- | --- | --- |
| Game to backend | `hello` | `uuid`, `session_id`, `experience_version`, `client` (`platform`, `device_class`, `locale`). Sent every time the connection opens |
| Backend to game | `session` | `uuid`, `session_id`, `heartbeat_interval_seconds`, `server_time` (Unix seconds) |
| Game to backend | `events` | `events`: 1 to 50 events, each with `event_id`, `type`, `occurred_at` and `properties`. The `uuid` and the `session_id` come from `hello` |
| Backend to game | `events_ack` | `accepted`: list of `event_id`; `rejected`: list of `{ event_id, code }` |
| Backend to game | `error` | `code`, `message` and, for `rate_limited`, `retry_after_seconds` |

## The emitter

`AnalyticsEmitter` is a node of `AnalyticsSession`. Its `emit(type, properties)` is the only way to produce an event:

- It validates the type and the properties against `EventCatalog`. Only the properties the contract lists for the type are accepted, all of them are required and each one must have its kind. An invalid event is not queued; in the editor it raises an error.
- It generates the `event_id` (UUID v4) and the `occurred_at`, already corrected with the server time.
- It never blocks the render loop and never raises an error to the visitor.

### Batching

A batch leaves when the oldest waiting event is 2 seconds old, as soon as 20 events wait, or at once for `experience_exited` and `experience_completed`. A batch holds at most 50 events and goes out only after the `session` answer of the current connection.

### Acknowledgement and retries

An event leaves the queue only when it appears in `accepted` or `rejected` of an `events_ack`. An event that was sent and not acknowledged is sent again after 10 seconds, or after a reconnection; the backend discards duplicates by `event_id`. A rejected event is dropped and logged once.

### Offline queue

While there is no connection the events stay in a queue of at most **200** events, kept in memory and saved in `localStorage` (key `riwi_event_queue`) every 2 seconds, so a reload does not lose them. Events older than 24 hours are dropped, oldest first, and what is dropped is counted. After reconnecting, the queue is flushed in order.

### Clock

The `session` message carries the server time. The emitter keeps the difference with the device clock, so a wrong device clock does not shift `occurred_at`. Times that compare two device readings, such as `saved_age_seconds`, use the device clock only.

### Rate limits

- The game never produces more than 10 events per second on average (with a burst of 50). When it does, the events with the lowest priority are dropped and counted; `experience_exited`, `experience_completed` and `interest_form_*` are never dropped.
- When the backend answers `error` with `code: rate_limited`, the emitter stops sending for `retry_after_seconds` (5 seconds when it is missing), keeps everything queued and continues afterwards. The visitor never sees it.

## Events emitted by the game today

| Type | When |
| --- | --- |
| `experience_started` | The visitor accepted the analytics and the identity was created |
| `experience_resumed` | The visitor chose **Continuar** |
| `experience_restarted` | The visitor chose **Empezar de nuevo** |
| `connection_lost` | The connection went down (`reason`: `closed`, or `connect_failed` if it never opened) |
| `connection_restored` | The connection came back, with the offline seconds and the queued events |

The other types of the catalog are emitted by the stories of the rooms, the computers, the forms and the session lifecycle using this emitter.

## Debug overlay

`F1` shows the number of queued events, the ones the backend accepted and rejected and the ones dropped.
