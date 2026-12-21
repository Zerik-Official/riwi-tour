# Progress sync

This page describes how the game identifies a visitor and saves where they stopped. The progress lives **only in the browser**: nothing about it is sent to the backend.

## Why the progress stays in the browser

The only key to find a progress on a server would be the visitor UUID, and the UUID lives in the same `localStorage` as the progress. A visitor who clears the storage loses both, so a server copy could never restore anything and would only leave orphan rows. The backend therefore stores no progress, and the WebSocket has no `progress` message.

## Visitor identity

Each visitor is identified by a random **UUID v4**. It is generated the first time the visitor accepts the analytics, never before, and stored in `localStorage` under `riwi_visitor_uuid`. It does not encode personal data. It identifies a browser, not a person.

- A stored value is reused only if it is a valid lowercase UUID v4; anything else is replaced by a new one.
- The progress does not depend on the UUID: it is saved even when the visitor declined the analytics, and a new UUID does not clear it.
- Outside the Web, where there is no `localStorage`, the same keys are kept in `user://local_storage.cfg`, which lets the flow be tested from the editor.
- The UUID and the session id are created by `AnalyticsSession` after the page reports the consent, see [Page bridge](page-bridge.md).

## Saved progress

The progress is an immutable snapshot of where the visitor is and where the camera points. It is stored in `localStorage` under `riwi_visitor_progress` as JSON.

| Field | Type | Meaning |
| --- | --- | --- |
| `position_x`, `position_y`, `position_z` | number | Global position of the visitor, in meters |
| `rotation_r` | number | Yaw of the body, in radians |
| `camera_pitch_r` | number | Up and down angle of the camera, in radians; positive looks up. Optional when loading, so progress saved before it existed still loads, as `0` |
| `current_room` | string | The `room_id` of the room the visitor is in, as a string with no numeric code. Empty today: the exterior level has no rooms yet |
| `last_activity_at` | number | Unix time in seconds at which the snapshot was taken |
| `experience_version` | string | The value of `application/config/version` of the game when the snapshot was taken |

A snapshot with a missing, mistyped or non-finite required field is rejected as corrupted, and the game starts as if there were no progress.

### When it is saved

While the experience is `active`, a timer samples the visitor every **2 seconds**. A sample is saved only if it differs from the last one saved: the visitor moved more than **0.05 m**, turned more than **0.01 rad** (body or camera), or changed room. Standing still writes nothing. A new visitor, or one who restarted, is saved immediately.

## Resuming

```mermaid
sequenceDiagram
    participant G as Game
    participant L as localStorage
    G->>L: load uuid and progress
    G->>G: prompt: resume or restart
    loop every 2 s, if changed
        G->>L: save progress
    end
```

- **No progress.** The visitor starts at the respawn point and no prompt is shown.
- **Resume.** The game places the visitor at the saved position, yaw and camera pitch.
- **Restart.** The local progress is deleted, the visitor starts at the respawn point and the new start is saved right away.
- **Another version.** If the saved progress has a different `experience_version` than the running game, resuming is not offered: the saved position may not exist in the new level, so the prompt only offers to start over.
- The startup does not wait for any network. It waits only for the page to say whether the visitor accepted the analytics.
- **Analytics declined.** Nothing is read from or written to the browser storage: the visitor starts at the respawn point and the progress is not saved. The progress belongs to the visitor identity, so it exists only with the consent.

## Notes

- The UUID identifies a browser, not a person. Losing the browser storage means losing the identity and the progress.
- The WebSocket that carries the session and the analytics of the experience is described in [Analytics events](analytics-events.md) and in the [backend](services/backend.md) page.
