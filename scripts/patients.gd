class_name Patients
extends Node3D
## The midnight run, four patients. They are the reason why the front doors open: with three of them safe in the lobby,
## Pedro calls. He has an ambulance. Then scripts/exterior.gd takes over. The fourth is in the morgue, behind drawer 13 of
## the case log, and nobody has to find him.

signal boarded(aboard: int)

const NEEDED := 3
## So far off he has to be before one of them goes down to the lobby, in m.
const OUT_OF_SIGHT := 9.0
## Farther than this nobody sees them.
const SEEN_FROM := 34.0
## So near to the back of the ambulance he goes on alone: under the porch, so that nobody has to stand in his way.
const NEAR_CAR := 4.5
const CALLS_AFTER := 2.0
const NEXT_LINE := 5.5
const ORDERS := ["freed", "follow", "board", "ring_in"]

@export var player: Player
@export var boilers: BoilerRoom
## The radio on the security desk.
@export var speaker: Node3D

## The front doors are open.
var evacuating := false
var has_called := false

## The clip after the ride shows this one itself, see scripts/october_clip.gd.
var _doubled := ""
var _all: Dictionary[String, Patient] = {}
var _was_loaded := false
var _here_for := 0.0


func _ready() -> void:
	if ShiftDirector.is_on():
		# Another night.
		queue_free()
		return
	for patient: Patient in find_children("*", "Patient", false):
		_all[patient.id] = patient


func of(id: String) -> Patient:
	return _all[id]


func is_safe(id: String) -> bool:
	return _all[id].is_safe()


func safe() -> int:
	return _all.values().filter(func(one: Patient) -> bool: return one.is_safe()).size()


func aboard() -> int:
	return _all.values().filter(func(one: Patient) -> bool: return one.state >= Patient.State.BOARDING).size()


## Nobody stays behind.
func all_aboard() -> bool:
	return safe() > 0 and aboard() == safe()


## In the order of the log.
func names() -> PackedStringArray:
	var here := PackedStringArray()
	for one: Patient in _all.values():
		if one.is_safe():
			here.append(one.title)
	return here


## Somebody else is there in his place, on the bench. Returns which seat it is.
func double(id: String) -> int:
	_doubled = id
	var one := _all[id]
	if one.sits_on() >= RescueAmbulance.ON_BENCH:
		for other: Patient in _all.values():
			if other.sits_on() == 0:
				other.change_to(one.sits_on())
		one.change_to(0)
	one.visible = false
	return maxi(one.sits_on(), 0)


func led_by(who: Player) -> Patient:
	var id := Network.it.my_id() if Network.in_match() else 1
	for one: Patient in _all.values():
		if one.state == Patient.State.FOLLOWING and one.leader == id and who == player:
			return one
	return null


func _physics_process(delta: float) -> void:
	for one: Patient in _all.values():
		var off := one.global_position - player.global_position
		one.visible = absf(off.y) < 3.0 and off.length() < SEEN_FROM and one.id != _doubled
		if one.state == Patient.State.FREE and (off.length() > OUT_OF_SIGHT or absf(off.y) > 3.0):
			one.wait_in_lobby()
	if not has_called and boilers.crawl.state == VeinCrawl.State.SEALED and safe() >= NEEDED and FrontDoors.LOBBY.has_point(player.global_position):
		_here_for += delta
		if _here_for > CALLS_AFTER and not player.frozen:
			SharedWorld.order(self, "ring_in")


## The rest goes over the network, see SharedWorld.
func freed(id: String, whose: int) -> void:
	var one := _all[id]
	if one.is_safe():
		return
	one.set_free(player if _is_me(whose) else null)
	await get_tree().create_timer(3.0, false, true).timeout
	if safe() < NEEDED:
		player.hud.show_message("%s will hide in the lobby. %d of %d patients." % [one.title, safe(), NEEDED])
	elif safe() == NEEDED:
		player.hud.show_message("%s will hide in the lobby. That makes three." % one.title)
	else:
		player.hud.show_message("%s will hide in the lobby. That is all four of the midnight run." % one.title)


func follow(id: String, whose: int) -> void:
	var one := _all[id]
	if one.state != Patient.State.WAITING and one.state != Patient.State.FOLLOWING:
		return
	one.walk_behind(whose)
	if _is_me(whose):
		player.hud.show_subtitle("%s: I am right behind you." % one.short_name())


func board(id: String, car: NodePath) -> void:
	var one := _all[id]
	if one.state != Patient.State.FOLLOWING:
		return
	one.climb_into(get_node(car), aboard())
	boarded.emit(aboard())


## Pedro, on the radio of the desk.
func ring_in() -> void:
	if has_called:
		return
	has_called = true
	Sounds.at(speaker, "radio_call", Vector3.ZERO, 0.0, 30.0)
	var who := "DRIVER" if Team.plays("pedro") else "PEDRO"
	var lines := ["Hello? Anybody? It is %s. I got out, and I found an ambulance." % ("Pedro" if who == "PEDRO" else "the night driver"),
			"Get the patients to the front doors and cut them open. I am on my way."]
	if safe() == NEEDED:
		lines.append("You have three? The log said four. Case 13. But three is enough, do not wait for me to say it twice.")
	for line: String in lines:
		player.hud.show_subtitle("%s: %s" % [who, line])
		await get_tree().create_timer(NEXT_LINE, false, true).timeout


## Dr. Jose had whoever led him. He has run back.
func send_back() -> void:
	for one: Patient in _all.values():
		if one.state == Patient.State.FOLLOWING:
			one.wait_in_lobby()


func save_state() -> Dictionary:
	var here := {}
	for id in _all:
		here[id] = _all[id].is_safe()
	here["called"] = has_called
	return here


func load_state(state: Dictionary) -> void:
	_was_loaded = true
	for id in _all:
		if state.get(id, false):
			_all[id].wait_in_lobby()
	has_called = state.get("called", false)


## The orders are enough for a squad.
func shared_state() -> Dictionary:
	return {}


## A save from before they were here: whoever he has walked past counts as freed.
func catch_up(passed: Dictionary[String, bool]) -> void:
	if _was_loaded:
		return
	for id in passed:
		if passed[id]:
			_all[id].wait_in_lobby()


func _is_me(whose: int) -> bool:
	return not Network.in_match() or whose == Network.it.my_id()
