# Page bridge

The game runs in an `<iframe>` of the web page, served from the same origin. The two talk through `window.postMessage` with a small set of messages. The page decides what the visitor accepted and how the experience is laid out; the game reports its state and, once the visitor accepts the analytics, the identity of the visit.

## Rules

- Every message is a JSON object with a `type` that starts with `riwi:` and `version: 1`. Anything else is ignored.
- The game only accepts messages whose source is its parent window and whose origin is its own. The page does the same with the iframe and sends with its own origin as the target, so no other site can read or inject messages.
- Without a parent window, which is the case in the editor, on desktop and in the tests, the bridge is inert. Then the editor tracks as if the visitor had accepted, the installed game follows what the visitor chose in its [first screen](services/godot.md#first-screen-of-the-installed-game), and a game opened alone in a browser does not track.

## Messages

From the page to the game:

| Type | Fields | Meaning |
| --- | --- | --- |
| `riwi:consent` | `analytics` (boolean) | The visitor accepted or declined the analytics |
| `riwi:layout` | `mode`: `expanded` or `collapsed` | The experience fills the screen, or the page shows the website with the game still alive |
| `riwi:locale` | `locale`: `es` or `en` | Language of the texts of the game |

From the game to the page:

| Type | Fields | Meaning |
| --- | --- | --- |
| `riwi:state` | `state`: `loading`, `choose`, `active` or `error` | Where the startup is. The page answers every `loading` with the consent, the language and the layout, so nothing is lost if the iframe loads after the page |
| `riwi:ready` | `visitor_uuid`, `session_id`, `experience_version` | The visitor accepted the analytics: the identity exists and the session was created |
| `riwi:error` | `stage`, `code` | The game cannot start |
| `riwi:menu` | `open` (boolean) | The debug menu was opened or closed. While it is open the page takes its buttons and notices off the game |
| `riwi:request_collapse` | none | The game asks the page to show the website, for example to leave the experience |

## Consent and identity

`AnalyticsSession` is a state machine that waits for `riwi:consent`:

```mermaid
stateDiagram-v2
    [*] --> awaiting_consent
    awaiting_consent --> tracking: analytics accepted
    awaiting_consent --> declined: analytics declined
```

- Until the decision, there is no UUID, no session id and no backend connection.
- `tracking` loads or creates the visitor UUID, creates the session id, tells the page with `riwi:ready`, opens the backend connection and greets it with `hello` on every connection.
- `declined` does nothing: the experience works, the progress is still saved in the browser, and nothing is sent.

The decision is taken once per page load.

## Collapsed experience

When the page reports `collapsed`, `LayoutController` pauses the world, stops the rendering, releases the pointer lock and the held movement keys. The `AnalyticsSession` and the backend connection keep running, so the visit does not end only because the visitor is reading the website. When the page reports `expanded` the world continues exactly where it was.

## Page side

`services/experienceBridge.ts` defines and validates the messages and `hooks/useExperienceBridge.ts` connects them to React. `GodotViewer` uses the hook with the layout, the language and the consent of the page.
