class_name School
extends TownPart
## Missions 6 and 7, the school: a chain at the gate, a cell for the Stormglass, and in the third room the teacher. There are no
## children here any more: all of them left with the last bus.

const KNOCK_AT := Vector3(48.9, 1.1, -28.6)

var is_open := false
var has_told := false
var teacher: Survivor


func lay_out() -> void:
	var gate := _level.door("SchoolGate")
	_level.lock(gate, Hardware.CUTTERS, "Cut the chain", "A chain, and a lock on it. It needs bolt cutters.")
	gate.item_breaks = true
	gate.opened_message = "The chain falls. The blades are ruined."
	var chain := _level.show_thing("bagakay/chain", Vector3(43, 1.08, -6.12))
	gate.remove_on_open = chain
	var yard: PackedVector3Array = [Vector3(43, 0, -13), Vector3(36, 0, -20), Vector3(43, 0, -24), Vector3(50, 0, -19)]
	guest("YardOne", Vector3(36.4, 0, -15.0), 0.7, yard)
	guest("YardTwo", Vector3(50.0, 0, -17.6), -0.8, [yard[3], yard[0], yard[2]])
	guest("YardThree", Vector3(42.0, 0, -23.4), 2.8, [yard[2], yard[1], yard[3]])
	guest("GradeTwo", Vector3(44.6, 0, -31.2), 0.4, [Vector3(44.6, 0, -31), Vector3(41, 0, -30.4)])
	var door := _level.door("Grade3")
	door.opens_by_hand = false
	door.locked_message = "STAY INSIDE. DO NOT ANSWER THE DOOR. Something heavy stands behind it."
	spot(KNOCK_AT, Vector3(1.2, 2.2, 0.7), "Knock", func() -> String: return "" if is_open else "Knock", _knock)
	teacher = _level.person("teacher", "Teacher", Vector3(52.6, 0.02, -30.6), 2.2)
	teacher.ask = func() -> String: return "Talk to the teacher" if is_open else ""
	teacher.does = _tell
	_level.cell(Vector3(46.1, 0.77, -31.3), 10.0, 30, "GradeTwoBullets")
	_level.bandage(Vector3(37.35, 0.77, -31.2), 40.0, "SchoolBandage")
	_level.cell(Vector3(37.4, 0.77, -30.8), 50.0, 15, "GradeOneBullets")


func _knock() -> void:
	Sounds.at(self, "knock", KNOCK_AT)
	if alive().any(func(one: Infected) -> bool: return one.global_position.distance_to(KNOCK_AT) < 14.0):
		_level.talk(["A voice inside: \"Shh! They are right outside.\""])
		return
	is_open = true
	_level.talk(["A voice inside: \"Whoever rings gets no answer. Whoever knocks may come in.\""])
	await pause(1.8)
	Sounds.at(_level.door("Grade3"), "drawer_knock", DoubleDoor.MIDDLE)
	_open()
	_level.door("Grade3").open()
	teacher.stand_up(player)


func _open() -> void:
	var door := _level.door("Grade3")
	door.opens_by_hand = true
	door.locked_message = ""


func _tell() -> void:
	if has_told:
		_level.talk(["The teacher: \"The house beside Nicole's, on the south street. Say that I sent you.\"" if (_level.part("Generator") as TownPower).is_on
				else "The teacher: \"The generator stands behind the barangay hall. Give us light.\""])
		return
	has_told = true
	_level.talk(["The teacher: \"The children are gone. All of them, with the last bus. I counted twice.\"",
		"The teacher: \"You look for Nicole? She came home from a hospital, years ago. She was so happy here.\"",
		"The teacher: \"That night a friend was with her. They still hide in the house beside hers, on the south street.\"",
		"The teacher: \"They open to nobody. Say that I sent you. But not in this dark: they would never open.\"",
		"The teacher: \"First give us light. The generator stands behind the barangay hall. Somebody tore its wires out.\""])
	_level.checkpoint("the school")


func next_step() -> GoalKeeper.Step:
	if has_told:
		return null
	if not _level.door("SchoolGate").was_opened:
		return GoalKeeper.Step.new("gate", 6, "Cut the chain at the school", "The green gate on Main Street, across from the store.")
	if is_open:
		return GoalKeeper.Step.new("teacher", 7, "Talk to the teacher", "In the third room, beside the candle.")
	return GoalKeeper.Step.new("grade3", 7, "Knock at the third room", "The last door of the school building, on the right. It must be quiet in the yard first.",
			"There is a cell for the Stormglass on the desk of the second room. One of them stands in there.")


func save_state() -> Dictionary:
	return {"open": is_open, "told": has_told}


func load_state(state: Dictionary) -> void:
	is_open = state.open
	has_told = state.told


func after_resume() -> void:
	if is_open:
		_open()
		if teacher.state == Survivor.State.HIDES:
			teacher.stand_up(player)
