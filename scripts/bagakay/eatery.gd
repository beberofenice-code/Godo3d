class_name Eatery
extends TownPart
## Mission 9, the carinderia: two people sit in its kitchen, and the door is nailed shut from outside. Every pull at a board
## is heard in the street. It opens when the boards are off and nobody is left who came.

const ORDERS := ["let_out"]
const DOOR := Vector3(9.95, 0, 10.0)
const BOARDS := 3
const PULLS := 4
const PULL_EVERY := 0.75
const AT_ONCE := 3
const IN_ALL := 5
const EVERY := 4.5
const FROM: Array[Vector3] = [Vector3(-3, 0, 0), Vector3(5, 0, -1.5), Vector3(17, 0, 1), Vector3(2.7, 0, 13), Vector3(23, 0, 0)]
const PULL_LOUD := 18.0
const CALLS := Vector3(6.6, 1.5, 10.4)

var is_free := false
var has_told := false
var boards := BOARDS
var pulls := 0
var is_on := false
var cook: Survivor
var driver: Survivor

var _planks: Array[MeshInstance3D] = []
var _until_pull := 0.0
var _until_next := 0.0
var _until_knock := 4.0
var _sent := 0


func lay_out() -> void:
	for i in IN_ALL:
		guest("Eats%d" % (i + 1), Vector3(-20 + i, 0, 41), 0.0, [Vector3(8, 0, 8)], false)
	var door := _level.door("Kitchen")
	door.opens_by_hand = false
	door.locked_message = "Boards are nailed across it."
	for i in BOARDS:
		var plank := _level.show_thing("bagakay/beam", DOOR + Vector3(0, 0.55 + 0.52 * i, -0.13 - 0.01 * i))
		plank.scale = Vector3(0.6, 1.0, 0.55)
		plank.rotation.z = [0.12, -0.16, 0.08][i]
		_planks.append(plank)
	spot(DOOR + Vector3(0, 1.1, -0.2), Vector3(1.3, 1.9, 0.5), "Boards", _ask_boards, _pull)
	cook = _level.person("cook", "Cook", Vector3(8.3, 0.02, 11.4), 0.3)
	driver = _level.person("driver", "Driver", Vector3(7.0, 0.02, 11.7), 0.0)
	cook.ask = func() -> String: return "Talk to the cook" if is_free else ""
	cook.does = _tell
	driver.ask = func() -> String: return "Talk to the driver" if is_free else ""
	driver.does = func() -> void: _level.talk(["The driver: \"My jeepney stands outside. It does not start. I have tried, believe me.\""])
	_level.bandage(Vector3(7.15, 1.01, 9.35), 25.0, "EateryBandage")
	_level.cell(Vector3(11.1, 0.81, 12.3), 40.0, 30, "EateryBullets")


func is_fighting() -> bool:
	return is_on


func _lamps() -> bool:
	return (_level.part("Generator") as TownPower).is_on


func _ask_boards() -> String:
	if is_free or boards == 0:
		return ""
	return "Pull off the boards" if _until_pull <= 0.0 else RESTS


func _pull() -> void:
	if not _lamps():
		_level.talk(["A voice behind the boards: \"Not in the dark! They sit in the dark!\""])
		return
	if not is_on:
		is_on = true
		_until_next = 2.5
		_sent = 0
		_level.talk(["A voice behind the boards: \"They will hear that! Hurry!\""])
	_until_pull = PULL_EVERY
	pulls += 1
	LooseThings.it.heard(whose().global_position, PULL_LOUD)
	if is_me():
		player.jolt(Vector3(0.006, 0.004, 0.006))
	var plank := _planks[boards - 1]
	if pulls < PULLS:
		Sounds.at(self, "drawer_knock", DOOR + Vector3.UP * 1.2, 0.0, 30.0)
		var turn := plank.rotation.z
		var shakes := create_tween()
		shakes.tween_property(plank, "rotation:z", turn + 0.07, 0.08)
		shakes.parallel().tween_property(plank, "position:z", plank.position.z - 0.02, 0.08)
		shakes.tween_property(plank, "rotation:z", turn + 0.02, 0.14)
		return
	pulls = 0
	boards -= 1
	Sounds.at(self, "board_snap", DOOR + Vector3.UP * 1.2, 2.0, 40.0)
	Settings.buzz(40)
	var falls := create_tween().set_parallel()
	falls.tween_property(plank, "position", Vector3(DOOR.x - 0.5 + 0.3 * boards, 0.07 + 0.05 * (2 - boards), DOOR.z - 0.5), 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	falls.tween_property(plank, "rotation", Vector3(-PI / 2.0, 0.25 * (boards - 1), 0), 0.45)
	if boards == 0:
		_level.talk(["The last board is off. Nobody opens while they are here."] if _sent < IN_ALL or not alive().is_empty() else ["The last board is off."])


func _physics_process(delta: float) -> void:
	_until_pull = maxf(0.0, _until_pull - delta)
	if is_free or is_held_up():
		return
	if not is_on:
		_knock(delta)
		return
	call_all(delta)
	if not SharedWorld.leads():
		return
	_until_next -= delta
	if _until_next <= 0.0 and _sent < IN_ALL and alive().size() < AT_ONCE:
		_until_next = EVERY
		send(guests[_sent], FROM)
		_sent += 1
	if boards == 0 and _sent >= IN_ALL and alive().is_empty():
		SharedWorld.agree(self, "let_out")


## Somebody knocks from inside, as long as he does not come. It leads him there.
func _knock(delta: float) -> void:
	_until_knock -= delta
	if _until_knock > 0.0 or not _lamps():
		return
	_until_knock = 7.0
	var far := player.global_position.distance_to(CALLS)
	if far < 34.0:
		Sounds.at(self, "knock", CALLS, 3.0, 40.0)
		if far < 9.0 and player.hud.is_silent():
			_level.talk(["A voice in the kitchen: \"Is somebody there? We are in here! Two of us!\""])


func let_out() -> void:
	is_on = false
	is_free = true
	_level.talk(["A voice behind the door: \"Is it quiet? It is quiet. Open!\""])
	await pause(1.6)
	if not is_inside_tree():
		return
	_open()
	Sounds.at(_level.door("Kitchen"), "bolt", DoubleDoor.MIDDLE)
	_level.door("Kitchen").open()
	cook.stand_up(player)
	driver.stand_up(player)
	_level.checkpoint("the carinderia")


func _open() -> void:
	var door := _level.door("Kitchen")
	door.opens_by_hand = true
	door.locked_message = ""
	for plank in _planks:
		if plank.position.y > 0.3:
			plank.visible = false


func _tell() -> void:
	if has_told:
		_level.talk(["The cook: \"We stay in here, and we keep the light on. Go and look after the carpenter.\""])
		return
	has_told = true
	_level.talk(["The cook: \"Three days! It rang at every door of this street, and nobody could come to us.\"",
		"The cook: \"The carpenter nailed us in. We thought he had lost his mind.\"",
		"The driver: \"His arm was scratched. There were black lines, and they climbed up while he hammered.\"",
		"The driver: \"He said: now I cannot get in to you. Do you understand? He did it for us.\"",
		"The cook: \"He is in his stock room. Please look at that arm.\""])
	_level.checkpoint("the carinderia")


func next_step() -> GoalKeeper.Step:
	if has_told:
		return null
	if is_free:
		return GoalKeeper.Step.new("cook", 9, "Talk to the cook", "In the kitchen of the carinderia.")
	if is_on:
		if boards > 0:
			return GoalKeeper.Step.new("boards", 9, "Pull off the boards (%d of %d)" % [BOARDS - boards, BOARDS], "Break those who come first. Then go on pulling.").at_once()
		return GoalKeeper.Step.new("eats", 9, "Break those who came", "The door opens once it is quiet.").at_once()
	return GoalKeeper.Step.new("eatery", 9, "Find out who knocks", "It comes from Main Street, near the alley. The sign says CARINDERIA.",
			"Two people sit in the kitchen of the carinderia. Pull the boards off their door. You will be heard.")


## The fight is not saved.
func save_state() -> Dictionary:
	return {"free": is_free, "told": has_told}


func load_state(state: Dictionary) -> void:
	is_free = state.free
	has_told = state.told


func after_resume() -> void:
	if (_level.part("Houses") as Houses).has_told:
		is_free = true
		has_told = true
	if is_free:
		boards = 0
		_open()
		for one: Survivor in [cook, driver]:
			if one.state == Survivor.State.HIDES:
				one.stand_up(player)
