## Counts how long the visitor has really been playing.
##
## Time counts as active only while the experience is running, the tab is visible, the page has not collapsed the
## experience and the visitor gave some input in the last [constant IDLE_AFTER] seconds. The caller feeds it with
## [method update] and it never reads a clock by itself, so tests control time.
class_name PlayTimer
extends RefCounted

enum Presence { ACTIVE, IDLE, HIDDEN }

## Seconds without input after which the visitor is idle.
const IDLE_AFTER: float = 60.0

var _presence: Presence = Presence.ACTIVE
var _last_update: float
var _last_input: float
var _pending_active: float = 0.0
var _total_active: float = 0.0

## Current state of the visitor.
var presence: Presence:
	get:
		return _presence

## Active seconds counted since the last [method take_pending].
var pending_active_seconds: float:
	get:
		return _pending_active

## Active seconds counted since the start.
var total_active_seconds: float:
	get:
		return _total_active


## Starts counting at [param now], a monotonic time in seconds. The visitor is considered active at that moment.
func _init(now: float) -> void:
	_last_update = now
	_last_input = now


## Tells the timer that the visitor gave input at [param now].
func register_input(now: float) -> void:
	_last_input = now


## Advances the timer to [param now]. [param is_counting] is [code]false[/code] while the experience is not running,
## for example while the visitor chooses between resuming and restarting, and [param is_hidden] is [code]true[/code]
## while the tab is hidden or the page collapsed the experience.
func update(now: float, is_counting: bool, is_hidden: bool) -> void:
	var elapsed: float = maxf(now - _last_update, 0.0)
	_last_update = now
	if is_hidden:
		_presence = Presence.HIDDEN
	elif now - _last_input > IDLE_AFTER:
		_presence = Presence.IDLE
	else:
		_presence = Presence.ACTIVE
	if _presence == Presence.ACTIVE and is_counting:
		_pending_active += elapsed
		_total_active += elapsed


## Returns the active seconds counted since the previous call and starts a new interval.
func take_pending() -> float:
	var taken: float = _pending_active
	_pending_active = 0.0
	return taken


## Returns the name of [param value] as used in the heartbeat: [code]active[/code], [code]idle[/code] or [code]hidden[/code].
static func presence_name(value: Presence) -> String:
	return Presence.keys()[value].to_lower()
