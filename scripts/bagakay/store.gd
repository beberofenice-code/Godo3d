class_name Store
extends TownPart
## Missions 2 and 3, the store on the corner: two of them between the shelves, and behind the door of the cold room the storekeeper,
## who opens to a knock and to nothing else.

const KEY := "key_hardware"
const KNOCK_AT := Vector3(34.5, 1.1, 16.05)
const LOG := "Monday 6:10 it rings\nTuesday 6:10 it rings\nWednesday 6:10 it rings\nI opened. Nobody.\nWE HAVE NO BELL."
const LOG_SAYS := "The storekeeper's book: \"Monday, 6:10, it rings. Tuesday, 6:10, it rings. Wednesday, 6:10, it rings. I opened. Nobody. WE HAVE NO BELL.\""

var is_open := false
var has_told := false
var keeper: Survivor


func lay_out() -> void:
	guest("StoreOne", Vector3(33.8, 0, 12.8), 1.9, [Vector3(33.8, 0, 12.6), Vector3(33.8, 0, 8.0), Vector3(36.2, 0, 8.0), Vector3(36.2, 0, 13.0)])
	guest("StoreTwo", Vector3(38.9, 0, 12.2), -0.6, [Vector3(38.8, 0, 12.6), Vector3(38.8, 0, 7.6), Vector3(36.2, 0, 7.6)])
	var door := _level.door("ColdRoom")
	door.opens_by_hand = false
	door.locked_message = "Somebody has shut it from inside."
	spot(KNOCK_AT, Vector3(0.7, 2.2, 1.2), "Knock", _ask, _knock)
	keeper = _level.person("keeper", "Keeper", Vector3(31.4, 0.02, 16.0), -PI / 2.0)
	keeper.ask = func() -> String: return "Talk to the storekeeper" if is_open else ""
	keeper.does = _tell
	var book := _level.paper(LOG)
	_level.thing(book, "register", Vector3(40.6, 1.0, 10.6), -90.0, Vector3(0.6, 0.2, 0.7), "StoreBook")
	book.prompt = "Read the storekeeper's book"
	book.says = LOG_SAYS
	_level.bandage(Vector3(40.55, 1.0, 9.4), 20.0, "StoreBandage")


func _ask() -> String:
	return "" if is_open else "Knock at the cold room"


func _knock() -> void:
	Sounds.at(self, "knock", KNOCK_AT, 0.0)
	if not all_dead():
		_level.talk(["A voice behind the door: \"They are still in there with you. I hear them. Then we talk.\""])
		return
	is_open = true
	_level.talk(["A voice behind the door: \"You knock. You do not ring. Good. Wait.\""])
	await pause(1.6)
	Sounds.at(_level.door("ColdRoom"), "bolt", DoubleDoor.MIDDLE)
	_open()
	_level.door("ColdRoom").open()
	keeper.stand_up(player)


func _open() -> void:
	var door := _level.door("ColdRoom")
	door.opens_by_hand = true
	door.locked_message = ""


func _tell() -> void:
	if has_told:
		_level.talk(["The storekeeper: \"Go. I stay here until I hear the church bell.\""])
		return
	has_told = true
	_level.talk(["The storekeeper: \"It began in one house, one night. By morning it was half the town.\"",
		"The storekeeper: \"Now it is always cold, and the sun does not help. And that bell. Nobody finds it.\"",
		"The storekeeper: \"Others still hide. When the church bell rings, we all come. That was always so here.\"",
		"The storekeeper: \"Take the key of the hardware store. You will need better tools than that.\""])
	_level.give(KEY, "The key of the hardware store. It is at the other end of Main Street.")
	_level.give(Wounds.BANDAGE)
	_level.checkpoint("the store")


func next_step() -> GoalKeeper.Step:
	if has_told:
		return null
	if is_open:
		return GoalKeeper.Step.new("keeper", 3, "Talk to the storekeeper", "In the cold room, behind the store.")
	if not _level.door("Store").was_opened:
		return GoalKeeper.Step.new("store", 2, "Look for people in the store", "BAGAKAY 24, on the left side of Main Street.", "Go down Main Street from the gate. The store with the green stripe is on the left, just before the first corner.")
	if not all_dead():
		return GoalKeeper.Step.new("store_two", 2, "Make the store safe", "Two of them stand between the shelves. Take them one at a time.").at_once()
	return GoalKeeper.Step.new("knock", 3, "Knock at the cold room", "Go through the door at the back of the store. The cold room is on the right.", "The door at the back is beside the counter. Behind it turn right, and look at the white door.")


func save_state() -> Dictionary:
	return {"open": is_open, "told": has_told}


func load_state(state: Dictionary) -> void:
	is_open = state.open
	has_told = state.told


func after_resume() -> void:
	if is_open:
		_open()
		if keeper.state == Survivor.State.HIDES:
			keeper.stand_up(player)
