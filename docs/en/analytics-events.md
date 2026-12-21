# Analytics events

The game sends its analytics events to the backend over the WebSocket it already uses (`/ws/experience`). Nothing is sent, queued or created before the visitor accepts the analytics, see [Page bridge](page-bridge.md). Without `RIWI_BACKEND_URL` the events are dropped silently and nothing is queued.

## Messages

| Direction | `type` | Fields |
| --- | --- | --- |
| Game to backend | `hello` | `uuid`, `session_id`, `experience_version`, `client` (`platform`, `device_class`, `locale`). Sent every time the connection opens |
| Backend to game | `session` | `uuid`, `session_id`, `heartbeat_interval_seconds`, `server_time` (Unix seconds) |
| Game to backend | `heartbeat` | `seq` (grows by one, starts at 1 each session), `occurred_at`, `active_seconds` since the previous heartbeat, `state` (`active`, `idle` or `hidden`) |
| Game to backend | `bye` | `reason`: `user_exit`, `navigated`, `page_closed` or `error`. Ends the session |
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

## Play time and heartbeats

`HeartbeatSender` measures the visit with a `PlayTimer`. Time counts as **active** only while the experience is running (not while the visitor chooses between resuming and restarting), the tab is visible, the page has not collapsed the experience and the visitor gave some input in the last 60 seconds. The state is:

- `active`: input in the last 60 seconds.
- `idle`: no input for 60 seconds; time stops counting until the next input.
- `hidden`: the tab is not visible (`document.hidden`) or the page collapsed the experience. Time does not count.

Every `heartbeat_interval_seconds` of the `session` answer (15 by default) the game sends one `heartbeat`. Its timer does not depend on the frames or on the processing of the world: in the browser it runs on a `setInterval`, so it keeps going while the experience is collapsed and reports `hidden` with no active seconds. The backend closes a session only after 120 seconds without any message, so a visitor who talks to the assistant keeps the session.

While there is no connection the game keeps producing one heartbeat per interval, each with its own `occurred_at`, and queues them, apart from the events, up to **240** (one hour), in memory. After reconnecting they are sent in order, so no heartbeat is above the cap of the backend and the played time of an outage is kept. If the browser delays the timer, one heartbeat is still produced for every interval that passed. After a `rate_limited` error nothing is sent until `retry_after_seconds` pass.

## The end of the visit

The visit ends with exactly one `experience_exited`. When the browser fires `pagehide` (the tab is closed, the page is reloaded or navigated away), `ExitReporter`:

1. emits `experience_exited` (`reason: page_closed`, the active seconds and the last room) and flushes it over the WebSocket;
2. sends `bye`;
3. sends the same event, with the same `event_id`, with `navigator.sendBeacon` to `POST /analytics/events` as `{ "events": [ ... ] }` with the full envelope (`visitor_uuid`, `session_id`, `source`, `app_version`), so the backend counts it once.

If the page is killed and nothing arrives, the backend closes the session by timeout. Switching to another tab is not an exit: the heartbeat goes on as `hidden`.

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

`F1` shows the active time of the visit, the wall time, the state and the heartbeats in the queue, and the number of queued events, the ones the backend accepted and rejected and the ones dropped.
