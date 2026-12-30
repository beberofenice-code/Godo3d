class_name HealthCenter
extends TownPart
## Mission 13, the health center on the south street. The key lies under one of three flower pots, a card says which. Inside
## nobody is left: they pulled the nurse out through the window. On her desk lies a page in six pieces, how a vaccine is made.
## Later on he brings her back here, see scripts/bagakay/nest.gd.

const ORDERS := ["read_page", "go_out"]
const KEY := "key_health"
const DOOR := Vector3(31.95, 1.3, 28.4)
const CARD := Vector3(32.86, 1.5, 28.2)
const PAGE := Vector3(33.62, 0.775, 23.55)
## What grows in them. The key lies under the last one.
const POTS := [["pot_fern", Vector3(33.75, 0, 28.62)], ["pot_flowers", Vector3(35.15, 0, 28.62)], ["pot_cactus", Vector3(34.45, 0, 28.62)]]
const RIGHT := 2
const SCRAPE_LOUD := 12.0
const NOTHING := ["Nothing but dry earth. Somebody forgot this one. Somebody did not mean to.", "A beetle. These wanted water every day."]
## Out of Nicole's house, on the street.
const OUTSIDE := 28.6

## He has gone out to see who rings, and heard where it went.
var has_left := false
var has_key := false
var is_read := false
var moved: Array = [false, false, false]

var _pots: Array[Node3D] = []
var _until_look := 0.0

@onready var _screen: PageScreen = $"../PageScreen"


func lay_out() -> void:
	guest("HealthOne", Vector3(38.5, 0, 31.4), 1.4, [Vector3(38, 0, 30.8), Vector3(30, 0, 32.4), Vector3(44, 0, 32)])
	_level.lock(_level.door("Health"), KEY, "Unlock the health center", "Locked. There is a card beside the door.")
	spot(CARD, Vector3(0.6, 0.6, 0.3), "Card", func() -> String: return "" if has_key else "Read the card",
			func() -> void: player.hud.show_message("\"Back soon. Midwife: the key is under the one I never water.\"")).alone = true
	for i in POTS.size():
		_pots.append(use("bagakay/" + POTS[i][0], POTS[i][1], 40.0 * i, Vector3(0.42, 0.62, 0.42), "Pot%d" % (i + 1), _ask_pot.bind(i), _move_pot.bind(i)))
	spot(PAGE + Vector3.UP * 0.1, Vector3(0.7, 0.3, 0.9), "Page", func() -> String: return "Read the page again" if is_read else "Look at the torn page", _look).alone = true
	var lies := _level.show_thing("bagakay/torn_page", PAGE, 4.0)
	lies.visibility_range_end = 14.0
	_screen.solved.connect(func() -> void: SharedWorld.order(self, "read_page"))
	_level.bandage(Vector3(33.75, 0.77, 24.0), 25.0, "HealthBandage")
	_level.bandage(Vector3(36.95, 0.905, 25.05), 70.0, "HealthBandage2")
	_level.cell(Vector3(31.3, 0.78, 21.9), 30.0, 30, "HealthBullets")


func _houses() -> Houses:
	return _level.part("Houses")


func _ask_pot(i: int) -> String:
	return "" if moved[i] or has_key else "Move the pot"


func _move_pot(i: int) -> void:
	moved[i] = true
	Sounds.at(self, "chair_scrape", POTS[i][1], -6.0, 24.0)
	var goes := create_tween()
	goes.tween_property(_pots[i], "position:z", POTS[i][1].z + 0.34, 0.35).set_ease(Tween.EASE_OUT)
	if i != RIGHT:
		LooseThings.it.heard(POTS[i][1], SCRAPE_LOUD)
		say_to_him(NOTHING[i])
		return
	has_key = true
	_level.give(KEY, "The key of the health center. A cactus needs no nurse.")


func _look() -> void:
	if not is_read and alive().any(func(one: Infected) -> bool: return one.global_position.distance_to(player.global_position) < 6.0):
		_level.talk(["Not while they are here."])
		return
	_screen.open(player, PAGE, is_read)


func read_page() -> void:
	if is_read:
		return
	is_read = true
	_level.talk(["Harry: \"So it can be done. Something cold, something black, and the blood of somebody.\"",
		"Harry: \"But only she knows how much of each. I have to find her.\"",
		"The bars of the window are bent outward. A black trail begins under it."])
	_level.checkpoint("the health center")


func _physics_process(delta: float) -> void:
	_until_look -= delta
	if _until_look > 0.0 or has_left or is_held_up() or not _houses().has_rung:
		return
	_until_look = 0.2
	if _level.any_in(func(at: Vector3) -> bool: return at.z > OUTSIDE):
		SharedWorld.agree(self, "go_out")


func go_out() -> void:
	has_left = true
	_level.doorbell.is_silent = false
	_level.talk(["Nobody stands at the door.",
		"Nicole's friend, from the window: \"It has gone up the street! To the health center! The nurse is alone in there!\""])


func next_step() -> GoalKeeper.Step:
	if not _houses().has_rung or is_read:
		return null
	if not has_left:
		return GoalKeeper.Step.new("rings", 12, "Go and see who rings", "Nicole's front door.")
	if not _level.door("Health").was_opened:
		if has_key:
			return GoalKeeper.Step.new("health_door", 13, "Unlock the health center", "You have the key.")
		return GoalKeeper.Step.new("health", 13, "Get into the health center", "On the south street, past the crossing with the East Street. There is a card beside its door.",
				"Three pots stand before it. The key is under the one that needs no water: the cactus.")
	return GoalKeeper.Step.new("page", 13, "Read the torn page on the desk", "By the candle, in the front room.", "Tap one piece and then another: they change places. The large words on top go from the left to the right.")


func save_state() -> Dictionary:
	return {"left": has_left, "key": has_key, "read": is_read, "moved": moved}


func load_state(state: Dictionary) -> void:
	has_left = state.left
	has_key = state.key
	is_read = state.read
	moved = state.moved


func after_resume() -> void:
	# A save from before there was a health center.
	if (_level.part("Park") as ParkChase).stage == ParkChase.Stage.DONE:
		has_left = true
		is_read = true
	for i in moved.size():
		if moved[i]:
			_pots[i].position.z = POTS[i][1].z + 0.34
