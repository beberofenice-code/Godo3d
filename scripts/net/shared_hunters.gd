class_name SharedHunters
extends Node
## Co-op: whatever hunts is on one phone at a time, that of the player it is after. There it sees, thinks and strikes as in
## a solo game, so nobody is caught by something that his own screen shows elsewhere. That phone is its keeper.
##
## The other phones show it as a puppet. When one of them finds its own player in front of its eyes, it asks for it, and
## the keeper gives it away unless it is busy. Sounds that only one phone knows of go to the keeper. If the keeper leaves
## the match, the host takes over. Alone this node does nothing.

const TELLS := 12.0
## Of one that stands still.
const REPEATS := 2.0
const ASKS_EVERY := 0.25
## So many metres may lie between what the one who asks sees and what is so.
const TRUSTS := 3.0

const ORDERS := ["give", "wants", "call_on"]
## What a phone may ask of a hunter that it does not keep.
const CALLS := ["hear", "lure", "guard", "guard_no_longer_than", "add_to_round", "sleep", "wake", "call_to", "peel_off", "hurt"]

static var it: SharedHunters

@export var hunters: Array[Hunter] = []

## Of each hunter, in the order above: whose phone keeps it, and how often it has been given away.
var keepers: Array[int] = []
var turns: Array[int] = []

var _tracks: Array[Track] = []
var _giving: Array[bool] = []
var _said: Array[Array] = []
var _said_at: Array[float] = []
var _asked := {}
var _since := 0.0


func _enter_tree() -> void:
	it = self


func _exit_tree() -> void:
	if it == self:
		it = null


func _ready() -> void:
	# Before the hunters themselves.
	process_physics_priority = -1
	set_physics_process(false)


## The level calls it once everything is ready.
func begin() -> void:
	if not Network.in_match():
		return
	for i in hunters.size():
		keepers.append(1)
		turns.append(0)
		_tracks.append(Track.new())
		_giving.append(false)
		_said.append([])
		_said_at.append(0.0)
		hunters[i].puppet = not Network.it.is_host()
	Network.it.hunter_moved.connect(_on_moved)
	set_physics_process(true)


func is_mine(hunter: Hunter) -> bool:
	return keepers.is_empty() or keepers[hunters.find(hunter)] == Network.it.my_id()


## This phone's player is before its eyes, far m away. INF: he is only on its floor.
func ask_for(hunter: Hunter, far: float) -> void:
	var i := hunters.find(hunter)
	if _may_ask([i, "wants"]):
		SharedWorld.tell(self, "wants", [i, turns[i], Network.it.my_id(), far])


## Whatever it is doing, it is after this phone's player now.
func take(hunter: Hunter) -> void:
	var i := hunters.find(hunter)
	if not keepers.is_empty() and not is_mine(hunter) and _may_ask([i, "take"]):
		SharedWorld.order(self, "give", [i, Network.it.my_id(), turns[i] + 1, hunter.hand_over()])


## Something happened that only this phone knows of.
func pass_on(hunter: Hunter, method: String, args: Array) -> void:
	# If all phones know, the keeper knows, too.
	if SharedWorld.applying:
		return
	var i := hunters.find(hunter)
	# A sound can be told again a moment later. A blow counts each time.
	if method == "hurt" or _may_ask([i, method]):
		SharedWorld.tell(self, "call_on", [i, method, args])


func _may_ask(what: Array) -> bool:
	var now := Time.get_ticks_msec()
	if now - int(_asked.get(what, -1000)) < ASKS_EVERY * 1000.0:
		return false
	_asked[what] = now
	return true


func call_on(i: int, method: String, args: Array) -> void:
	if method in CALLS and not hunters[i].puppet and hunters[i].has_method(method):
		hunters[i].callv(method, args)


func wants(i: int, turn: int, who: int, far: float) -> void:
	if keepers[i] != Network.it.my_id() or turns[i] != turn or _giving[i] or not _is_so(i, who, far) or not hunters[i].lets_go(far):
		return
	_giving[i] = true
	SharedWorld.order(self, "give", [i, who, turn + 1, hunters[i].hand_over()])


## Whoever asks sees it where it was a moment ago. If it has been put somewhere else since, he has to ask again.
func _is_so(i: int, who: int, far: float) -> bool:
	return is_inf(far) or Team.others().any(func(mate: Teammate) -> bool: return mate.peer == who and absf(mate.global_position.distance_to(hunters[i].global_position) - far) < TRUSTS)


## On all phones. An empty state: the keeper is gone, and nobody knows what it was up to.
func give(i: int, to: int, turn: int, state: Dictionary) -> void:
	if turn <= turns[i]:
		return
	turns[i] = turn
	keepers[i] = to
	_giving[i] = false
	_tracks[i].clear()
	_said[i] = []
	var mine := to == Network.it.my_id()
	if mine and hunters[i].puppet:
		hunters[i].take_over(state)
	elif not mine:
		hunters[i].puppet = true


func _physics_process(delta: float) -> void:
	_since += delta
	var now := _since >= 1.0 / TELLS
	if now:
		_since = fmod(_since, 1.0 / TELLS)
	for i in hunters.size():
		_said_at[i] += delta
		if keepers[i] != Network.it.my_id():
			if Network.it.is_host() and not GameSession.players.has(keepers[i]) and not _giving[i]:
				_giving[i] = true
				SharedWorld.order(self, "give", [i, 1, turns[i] + 1, {}])
			var step := _tracks[i].now()
			if step:
				hunters[i].follow(step[0], step[1], step[2], delta)
		elif now and GameSession.players.size() > 1:
			var says := hunters[i].tell()
			if says != _said[i] or _said_at[i] > 1.0 / REPEATS:
				_said[i] = says
				_said_at[i] = 0.0
				Network.it.send_hunter(i, turns[i], says)


func _on_moved(from: int, i: int, turn: int, says: Array, at_ms: int) -> void:
	if i >= 0 and i < hunters.size() and keepers[i] == from and turns[i] == turn:
		_tracks[i].hear(says, at_ms)


## What another phone told about something that moves, shown a little late, so that there are nearly always two places to
## go between.
class Track:
	const LATE := 120
	const KEEPS := 12

	## The oldest first: [its clock in ms, what it said]
	var told: Array[Array] = []
	## Our clock minus the other, by the quickest of its messages.
	var _lag := 0.0

	func clear() -> void:
		told.clear()

	func hear(what: Array, at_ms: int) -> void:
		var lag := float(Time.get_ticks_msec() - at_ms)
		if told and at_ms <= told.back()[0]:
			return
		_lag = minf(_lag + 0.2, lag) if told else lag
		told.append([at_ms, what])
		if told.size() > KEEPS:
			told.pop_front()

	## [from, to, how far between them]. Empty while nothing has been said.
	func now() -> Array:
		if told.is_empty():
			return []
		var when := Time.get_ticks_msec() - _lag - LATE
		while told.size() > 2 and told[1][0] <= when:
			told.pop_front()
		var from := told[0]
		var to: Array = told[1] if told.size() > 1 else from
		var part := clampf(inverse_lerp(from[0], to[0], when), 0.0, 1.0) if to[0] > from[0] else 1.0
		return [from[1], to[1], part]
