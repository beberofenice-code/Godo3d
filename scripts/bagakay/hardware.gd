class_name Hardware
extends TownPart
## Missions 4 and 5, the hardware store: the stock room has a lock with a code, and the carpenter sits behind it with the bolt cutters.
## The code is the minute at which it rings every morning. The book in the store says when that is, and so does the school.

const ORDERS := ["unlock_stock"]
const CUTTERS := "bolt_cutters"
const CODE := "0610"
const LOCK := Vector3(-32.45, 1.4, 12.385)
const NOTE := "NEW CODE!\n\nThe minute it rings.\nEvery morning\nthe same.\n\nFour numbers.\nYou have all\nheard it."
const GOAL := "Open the stock room"

var is_open := false
var has_told := false
var carpenter: Survivor

@onready var _screen: KeypadScreen = $"../KeypadScreen"


func lay_out() -> void:
	var front := _level.door("Hardware")
	_level.lock(front, Store.KEY, "Unlock the hardware store", "Locked. BAGAKAY HARDWARE.")
	guest("ToolsOne", Vector3(-37.0, 0, 11.4), 0.6, [Vector3(-37, 0, 11), Vector3(-37, 0, 7.4), Vector3(-41, 0, 7.2)])
	guest("ToolsTwo", Vector3(-31.4, 0, 8.0), -1.4, [Vector3(-31.4, 0, 8), Vector3(-31.4, 0, 11.6), Vector3(-36, 0, 8)])
	var door := _level.door("StockRoom")
	door.opens_by_hand = false
	door.locked_message = "It opens with the lock on the wall."
	use("keypad", LOCK, 180.0, Vector3(0.4, 0.5, 0.25), "StockLock", func() -> String: return "" if is_open else "Use the lock", _use_lock, true).alone = true
	_screen.solved.connect(_on_code)
	carpenter = _level.person("carpenter", "Carpenter", Vector3(-36.6, 0.02, 14.7), 2.4)
	carpenter.ask = func() -> String: return "Talk to the carpenter" if is_open else ""
	carpenter.does = _tell
	var tool := _level.thing(Pickup.new(), "bolt_cutters", Vector3(-38.7, 0.785, 13.05), 12.0, Vector3(0.8, 0.25, 0.5), "BoltCutters") as Pickup
	tool.item = CUTTERS
	tool.prompt = "Take the bolt cutters"
	tool.taken_message = "Bolt cutters. They cut one chain."
	tool.taken.connect(_on_cutters)
	_level.bandage(Vector3(-41.8, 0.905, 8.4), 60.0, "ToolsBandage")


func _use_lock() -> void:
	_screen.open(player, LOCK, CODE, NOTE, GOAL)


func _on_code(with: String) -> void:
	if with == CODE and not is_open:
		SharedWorld.order(self, "unlock_stock")


func unlock_stock() -> void:
	if is_open:
		return
	is_open = true
	_screen.step_back()
	Sounds.at(_level.door("StockRoom"), "bolt", DoubleDoor.MIDDLE)
	_open()
	carpenter.stand_up(player)
	player.hud.show_message("The lock clicks. The stock room is open.")


func _open() -> void:
	var door := _level.door("StockRoom")
	door.opens_by_hand = true
	door.unlock()


func _tell() -> void:
	var cure: Cure = _level.part("Cure")
	if cure.is_due():
		cure.give()
		return
	if cure.stage == Cure.Stage.DONE:
		_level.talk(["The carpenter: \"Look at it. Only an arm. I will come when the bell rings, and I will run.\""])
		return
	if (_level.part("Arm") as CarpenterArm).tell():
		return
	if has_told:
		_level.talk(["The carpenter: \"I will come when I hear the church bell. Not before.\""])
		return
	has_told = true
	_level.talk(["The carpenter: \"So you can tell the time. They cannot. That is why I like this lock.\"",
		"The carpenter: \"The teacher is still in the school. The gate has a chain. Take my bolt cutters.\"",
		"The carpenter: \"She waited until all the children were on the bus. Then the bus was full.\""])


func _on_cutters() -> void:
	_level.checkpoint("the hardware store")
	(_level.part("Streets") as Streets).show_her()


func is_done() -> bool:
	return player.items.has(CUTTERS) or _level.door("SchoolGate").was_opened


func next_step() -> GoalKeeper.Step:
	if is_done():
		return null
	if not _level.door("Hardware").was_opened:
		return GoalKeeper.Step.new("hardware", 4, "Go to the hardware store", "At the west end of Main Street, on the left.", "Follow Main Street past the park to the other end. The yellow store on the left, before the bus that blocks the road.")
	if not is_open:
		return GoalKeeper.Step.new("code", 4, "Open the stock room", "The note on the lock says: the minute it rings, every morning. Somebody has written that down.",
				"The storekeeper's book says 6:10. The code is 0610.")
	return GoalKeeper.Step.new("cutters", 5, "Take the bolt cutters", "On the workbench in the stock room, beside the candle.")


func save_state() -> Dictionary:
	return {"open": is_open, "told": has_told}


func load_state(state: Dictionary) -> void:
	is_open = state.open
	has_told = state.told


func after_resume() -> void:
	if is_open:
		_open()
		if carpenter.state == Survivor.State.HIDES:
			carpenter.stand_up(player)
