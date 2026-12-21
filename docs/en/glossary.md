# Glossary

## Product

**Visitor**
:   A person who opens the 3D experience. Anonymous: there are no accounts or passwords.

**Tour**
:   The first-person walk through the campus, opened from the landing page after accepting the consent notice.

**Fox assistant**
:   The astronaut fox that answers questions on the landing page, using only the approved knowledge base.

**Consent notice**
:   The notice of personal data treatment under Colombian Law 1581 of 2012 that the visitor must accept before the 3D scene opens.

**UTM parameters**
:   `utm_source`, `utm_medium` and `utm_campaign` in the URL of a campaign link or QR code. The web app captures them and passes them to the game.

**Room**
:   One of the six stops of the campus tour. The exterior level has none yet, so `current_room` is empty.

## Experience

**Visitor UUID**
:   The random UUID v4 that identifies a browser. It carries no personal data.

**Progress**
:   The snapshot of the visitor: position, yaw, camera pitch, room, time and experience version.

**Respawn point**
:   Where a visitor with no usable progress starts.

**Resume** and **restart**
:   The two choices offered to a returning visitor: continue from the saved progress, or delete it and start from the respawn point.

**Experience version**
:   The `application/config/version` of the game. Progress saved by a different version cannot be resumed.

**Startup flow**
:   The three states, `resolving`, `choosing` and `active`, that decide where a visitor starts.

**Yaw** and **pitch**
:   The horizontal and vertical angles of the view. The yaw rotates the visitor body and the pitch tilts the camera up or down.

**Backoff**
:   The growing wait between reconnection attempts: 1 second, doubling up to 15.

**Local first**
:   The principle that the visitor's progress is always saved in the browser and never needs the backend.

## Engineering

**State machine**
:   A node that runs one state at a time. The states ask it to change; they never change themselves.

**Web export**
:   The build of the Godot project for browsers: an HTML page, JavaScript, WebAssembly and a data pack.

**GL Compatibility**
:   The Godot renderer that runs on the Web and on older mobile hardware.

**`JavaScriptBridge`**
:   The Godot API used to call browser functions; the game uses it to reach `localStorage`.

**Sky3D**
:   The addon that renders the sky and the day and night cycle.

**Godot AI**
:   The editor addon that exposes the editor to MCP clients. It is tooling and never ships in a build.

**MCP**
:   Model Context Protocol, the standard that lets an AI client call tools such as the ones of the Godot editor.

**Mock**
:   Local data or a throwaway server that replaces the backend during development.
