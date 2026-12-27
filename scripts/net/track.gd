class_name Track
## What another phone tells about something that moves, shown a little late, so that there are nearly always two places to
## go between. How late depends on the line: on the same Wi-Fi hardly, over the internet by as much as its words are held up.

## In ms.
const LEAST := 120.0
const MOST := 500.0
## The time from one word to the next, and a little more.
const BETWEEN := 95.0
## With every word that comes in time it dares to be so much closer again, in ms.
const DARES := 1.0
## So much faster or slower than the clock it runs until it is where it should be. Farther away than this, in ms, it jumps.
const HURRIES := 0.15
const JUMP := 1000.0
const KEEPS := 24

## The oldest first: [the clock of the other phone in ms, what it said]
var told: Array[Array] = []

## Our clock minus the other, by the quickest of its words.
var _lag := 0.0
var _late := LEAST
## How far behind our clock it is shown, and since when.
var _behind := 0.0
var _shown_at := 0


func clear() -> void:
	told.clear()


func hear(what: Array, at_ms: int) -> void:
	var now_ms := Time.get_ticks_msec()
	var lag := float(now_ms - at_ms)
	if told.is_empty():
		_lag = lag
		_late = LEAST
		_behind = lag + LEAST
		_shown_at = now_ms
	elif at_ms <= told.back()[0]:
		return
	# The two clocks do not run quite alike, so it may creep up again.
	_lag = minf(_lag + 0.2, lag)
	_late = clampf(maxf(_late - DARES, lag - _lag + BETWEEN), LEAST, MOST)
	told.append([at_ms, what])
	if told.size() > KEEPS:
		told.pop_front()


## The newest, for whatever must not be shown late. Only after something has been said.
func last() -> Array:
	return told.back()[1]


## [from, to, how far between them]. Empty while nothing has been said.
func now() -> Array:
	if told.is_empty():
		return []
	var now_ms := Time.get_ticks_msec()
	var wanted := _lag + _late
	var step := (now_ms - _shown_at) * HURRIES
	_behind = move_toward(_behind, wanted, step) if absf(_behind - wanted) < JUMP else wanted
	_shown_at = now_ms
	var when := now_ms - _behind
	while told.size() > 2 and told[1][0] <= when:
		told.pop_front()
	var from := told[0]
	var to: Array = told[1] if told.size() > 1 else from
	var part := clampf(inverse_lerp(from[0], to[0], when), 0.0, 1.0) if to[0] > from[0] else 1.0
	return [from[1], to[1], part]
