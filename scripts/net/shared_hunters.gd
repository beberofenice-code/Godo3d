class_name SharedHunters
extends Node
## Co-op: whatever hunts is on one phone at a time, that of the player it is after. There it sees, thinks and strikes as in
## a solo game, so nobody is caught by something that his own screen shows elsewhere. That phone is its keeper.
##
## The other phones show it as a puppet. When one of them finds its own player in front of its eyes, it asks for it, and
## the keeper gives it away unless it is busy. Sounds that only one phone knows of go to the keeper. If the keeper leaves
## the match, or its line is cut, the host takes over. Alone this node does nothing.

## Times a second, of one that stands still. Any other is told of with every step of this phone's player.
const REPEATS := 2.0
const ASKS_EVERY := 0.25
## So many metres may lie between what the one who asks sees and what is so.
const TRUSTS := 3.0

const ORDERS := ["give", "wants", "call_on", "fall", "show"]
## What a phone may ask of a hunter that it does not keep.
const CALLS := ["listen_there", "hear", "lure", "guard", "guard_no_longer_than", "add_to_round", "sleep", "wake", "call_to", "peel_off", "hurt", "shock", "zapped"]

static var it: SharedHunters

@export var hunters: Array[Hunter] = []
## Craben: all of them in the level, and orders bring them and take them away, see hand().
@export var scripted := false

## Of each hunter, in the order above: whose phone keeps it, and how often it has been given away.
var keepers: Array[int] = []
var turns: Array[int] = []

var _tracks: Array[Track] = []
var _giving: Array[bool] = []
var _said: Array[Array] = []
var _said_at: Array[float] = []
var _asked := {}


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
	if scripted:
		hunters.assign(owner.find_children("*", "Hunter", true, false))
	for one in hunters:
		_add(one)
	Network.it.hunter_moved.connect(_on_moved)
	set_physics_process(true)


func _add(hunter: Hunter) -> void:
	keepers.append(1)
	# Nothing that was told before the hospital has started again may count.
	turns.append(Network.it.world_age * 100000)
	_tracks.append(Track.new())
	_giving.append(false)
	_said.append([])
	_said_at.append(0.0)
	hunter.puppet = not Network.it.is_host()
	hunter.scripted = scripted


## One that was not there at first, on every phone in the same order.
func enroll(hunter: Hunter) -> void:
	if is_physics_processing():
		hunters.append(hunter)
		_add(hunter)


## Scripted, within an order: from now on it is on the phone of this one, whom it is after.
static func hand(hunter: Hunter, to: int) -> void:
	if it == null or it.keepers.is_empty():
		return
	var i := it.hunters.find(hunter)
	it.give(i, to if to else 1, it.turns[i] + 1, {})


## Scripted: it has had enough, on every phone.
func has_fallen(hunter: Hunter) -> void:
	SharedWorld.order(self, "fall", [hunters.find(hunter), hunter.global_position, hunter.rotation.y, hunter.how_it_falls()])


func fall(i: int, at: Vector3, facing: float, how: int) -> void:
	hunters[i].fall_at(at, facing, how)


## Its keeper has no use for it any more: it is after somebody else from now on.
func pass_to(hunter: Hunter, to: int) -> void:
	var i := hunters.find(hunter)
	if i < 0 or keepers.is_empty() or _giving[i] or keepers[i] == to:
		return
	_giving[i] = true
	SharedWorld.order(self, "give", [i, to, turns[i] + 1, hunter.hand_over()])


## Something its keeper does, for all who only see it.
static func act(hunter: Hunter, method: String, args := []) -> void:
	if it and not it.keepers.is_empty() and it.is_mine(hunter):
		SharedWorld.tell(it, "show", [it.hunters.find(hunter), method, args])


func show(i: int, method: String, args: Array) -> void:
	if hunters[i].puppet and method in hunters[i].shows():
		hunters[i].callv(method, args)


## The level starts again.
func stop() -> void:
	if is_physics_processing():
		set_physics_process(false)
		Network.it.hunter_moved.disconnect(_on_moved)
		keepers.clear()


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
	if method == "hurt" or method == "zapped" or _may_ask([i, method]):
		SharedWorld.tell(self, "call_on", [i, method, args])


func _may_ask(what: Array) -> bool:
	var now := Time.get_ticks_msec()
	if now - int(_asked.get(what, -1000)) < ASKS_EVERY * 1000.0:
		return false
	_asked[what] = now
	return true


func call_on(i: int, method: String, args: Array) -> void:
	if method in CALLS and not hunters[i].puppet and hunters[i].has_method(method):
		# Nobody else knows of it yet.
		var was := SharedWorld.applying
		SharedWorld.applying = false
		hunters[i].callv(method, args)
		SharedWorld.applying = was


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


## Those this phone keeps. Together with the place of its player, because online every message counts, see OnlinePeer.
func tell() -> void:
	for i in keepers.size():
		if keepers[i] != Network.it.my_id() or GameSession.players.size() < 2:
			continue
		if scripted and (hunters[i].away or hunters[i].is_gone_for_good() or hunters[i].is_resting()):
			continue
		var says := hunters[i].tell()
		if says != _said[i] or _said_at[i] > 1.0 / REPEATS:
			_said[i] = says
			_said_at[i] = 0.0
			Network.it.send_hunter(i, turns[i], says)


func _physics_process(delta: float) -> void:
	for i in hunters.size():
		_said_at[i] += delta
		if keepers[i] != Network.it.my_id():
			if Network.it.is_host() and _is_gone(keepers[i]) and not _giving[i]:
				_giving[i] = true
				SharedWorld.order(self, "give", [i, 1, turns[i] + 1, {}])
			var step := _tracks[i].now()
			if step:
				hunters[i].follow(step[0], step[1], step[2], delta)


## He has left, or his line is cut. Then the monster must not stand still for all the others.
func _is_gone(id: int) -> bool:
	return not GameSession.players.has(id) or GameSession.players[id].get("away", false)


func _on_moved(from: int, i: int, turn: int, says: Array, at_ms: int) -> void:
	if i >= 0 and i < hunters.size() and keepers[i] == from and turns[i] == turn:
		_tracks[i].hear(says, at_ms)
