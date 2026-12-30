class_name Sick
extends TownPart
## Mission 28, in the church with barred doors. Four of those who came were scratched on their way, and the black lines climb
## toward the heart, each at its own speed. He looks at their arms, and gives them the vaccine: whoever is worst first. His
## light holds the lines back. One dose stays over.

signal over

const ORDERS := ["choose", "stop_giving", "has_got_it", "too_late"]
## Who may have it. Nicole's friend is well, and the carpenter has had his.
const MAY := {"Keeper": ["the storekeeper", ""], "Cook": ["the cook", "_slim"], "Teacher": ["the teacher", "_slim"], "Driver": ["the driver", ""], "Nurse": ["the nurse", "_slim"]}
const SICK := 4
## So far they are when it begins, and so long until the heart, in s.
const LINES := [[0.60, 55.0], [0.46, 85.0], [0.32, 115.0], [0.20, 140.0]]
const HEART := 1.1
const LIGHT_PUSHES := 0.05
const REACH := 3.4
const HITS := 0.30
const GIVES_FOR := 2.4
const STAYS := 2.8
const GOES := 2.5
const CALLS_AT := 0.80
const BULLETS := 30

class Case:
	var title: String
	var who: Survivor
	var name: String
	var grown := -0.1
	var speed := 0.0
	var is_sick := false
	var is_seen := false
	var has_called := false
	var goes := -1.0
	var arm := BoneAttachment3D.new()
	var look := ShaderMaterial.new()

var is_on := false
var is_done := false
var cases: Array[Case] = []

var _giving: Case
## Who gives it.
var _gives_it: Node3D
var _gives := 0.0
var _failed := false
var _until_hiss := 0.0


func is_fighting() -> bool:
	return is_on


## All of them sit in the pews.
func begin() -> void:
	is_on = true
	is_done = false
	_failed = false
	if cases.is_empty():
		_draw_them()
	for one in cases:
		one.grown = -0.1
		one.who.ask = Callable()
	if SharedWorld.leads():
		var order := range(cases.size())
		order.shuffle()
		SharedWorld.order(self, "choose", [order])


## The host has drawn the lots.
func choose(order: Array) -> void:
	for i in cases.size():
		var one := cases[order[i]]
		one.is_sick = i < SICK
		one.is_seen = false
		one.has_called = false
		one.goes = -1.0
		one.grown = LINES[i][0] if one.is_sick else -0.1
		one.speed = (HEART - one.grown) / (LINES[i][1] / Difficulty.of("tough")) if one.is_sick else 0.0
		_paint(one)
		one.who.ask = _ask.bind(one)
		one.who.does = _use.bind(one)
	var friend := _level.someone("Friend")
	friend.ask = func() -> String: return "Talk to Nicole's friend" if is_on else ""
	friend.does = func() -> void: _level.talk(["Nicole's friend: \"Not me. My blood knows it, the nurse said. Look at the others!\""])
	_level.talk(["The nurse: \"They got at us on the way. Whoever has the lines, hold out your arm!\"",
		"The nurse: \"Look at the arms. The higher the lines, the less time. Your light slows them down.\""])


func _draw_them() -> void:
	for title: String in MAY:
		var one := Case.new()
		one.title = title
		one.who = _level.someone(title)
		one.name = MAY[title][0]
		one.look.shader = CarpenterArm.LINES
		CarpenterArm.put_on(one.who, one.arm, one.look, load("res://assets/bagakay/arm_lines%s.res" % MAY[title][1]))
		cases.append(one)


func _paint(one: Case) -> void:
	one.look.set_shader_parameter("grown", one.grown)
	one.look.set_shader_parameter("wide", 0.0065)


func left() -> int:
	return cases.filter(func(one: Case) -> bool: return one.is_sick and one.goes < 0.0).size()


func _ask(one: Case) -> String:
	if not is_on or _giving:
		return ""
	if not one.is_seen:
		return "Look at the arm"
	return "Give the vaccine" if one.is_sick and one.goes < 0.0 else ""


func _says(one: Case, line: String) -> void:
	_level.talk(["%s: \"%s\"" % [one.name[0].to_upper() + one.name.substr(1), line]])


func _use(one: Case) -> void:
	if not one.is_seen:
		one.is_seen = true
		Sounds.on(player, "cloth", -4.0)
		if not one.is_sick:
			_level.talk(["Clean. Not a scratch."])
		else:
			_level.talk(["Black lines, %s." % ("almost at the shoulder" if one.grown > 0.75 else "over the elbow" if one.grown > 0.5 else "halfway to the elbow" if one.grown > 0.3 else "at the wrist")])
		return
	_giving = one
	_gives = 0.0
	_gives_it = _level.whom(_level.by)
	if _gives_it == player:
		Sounds.on(player, "blade_clink", -10.0)
		player.hud.show_message("Stay close...")


func _is_lit(one: Case) -> bool:
	return _level.is_lit(one.arm.global_position, REACH, HITS)


func even() -> Array:
	return cases.map(func(one: Case) -> float: return one.grown)


func be_even(how: Array) -> void:
	for i in mini(how.size(), cases.size()):
		if cases[i].is_sick and cases[i].goes < 0.0:
			cases[i].grown = how[i]


func _physics_process(delta: float) -> void:
	if not is_on or _failed:
		return
	for one in cases:
		if one.goes >= 0.0:
			one.goes += delta
			one.grown = move_toward(one.grown, -0.1, delta * 1.2 / GOES)
			_paint(one)
	if is_held_up():
		return
	even_out(delta)
	_until_hiss -= delta
	for one in cases:
		if one.is_sick and one.goes < 0.0:
			_climb(one, delta)
			if _failed:
				return
	if _giving:
		_give(delta)


func _climb(one: Case, delta: float) -> void:
	if _is_lit(one):
		one.grown = maxf(0.1, one.grown - LIGHT_PUSHES * delta)
		if _until_hiss <= 0.0:
			_until_hiss = 1.5
			Sounds.at(self, "hair_burns", to_local(one.arm.global_position), -12.0, 12.0)
	elif one != _giving:
		one.grown += one.speed * delta
	_paint(one)
	if one.grown > CALLS_AT and not one.has_called:
		one.has_called = true
		_says(one, "It is at my shoulder! Please!")
	if one.grown >= HEART:
		SharedWorld.agree(self, "too_late", [cases.find(one)])


func _give(delta: float) -> void:
	if not SharedWorld.leads():
		return
	if not is_instance_valid(_gives_it) or _gives_it not in _level.standing() or _gives_it.global_position.distance_to(_giving.who.global_position) > STAYS:
		SharedWorld.order(self, "stop_giving")
		return
	_gives += delta
	if _gives >= GIVES_FOR:
		SharedWorld.order(self, "has_got_it", [cases.find(_giving)])


func stop_giving() -> void:
	_giving = null
	if _gives_it == player:
		player.hud.show_message("Too far away. Once more.")


func has_got_it(which: int) -> void:
	var one := cases[which]
	_giving = null
	one.goes = 0.0
	Sounds.at(self, "veins_slither", to_local(one.who.global_position + Vector3.UP), -2.0, 20.0)
	Settings.buzz(50)
	if left() > 0:
		_says(one, {"Keeper": "Warm. For the first time in days I am warm.", "Cook": "They go! Look, they go!", "Teacher": "Thank you. Go on, the others!",
				"Driver": "I said it was nothing. It was not nothing.", "Nurse": "It works on me too. Write that down, somebody."}[one.title])
		return
	_finish()


func too_late(which: int) -> void:
	var one := cases[which]
	_failed = true
	_giving = null
	_level.talk(["The lines have reached the heart of %s." % one.name])
	player.frozen = true
	_level.go_back_soon()


func _finish() -> void:
	is_done = true
	await _level.talk(["The nurse: \"All four. The lines go, on every one of them.\"", "The nurse: \"One dose is left.\"", "Nicole's friend: \"I know who it is for.\""])
	if not is_inside_tree():
		return
	is_on = false
	if _level.gun:
		_level.gun.add(BULLETS)
		await _level.talk(["The storekeeper: \"Here, for that gun of yours. You will need it.\""])
	if is_inside_tree():
		over.emit()


func next_step() -> GoalKeeper.Step:
	if not is_on or is_done:
		return null
	return GoalKeeper.Step.new("sick", 28, "Give the vaccine to the sick (%d of %d)" % [SICK - left(), SICK], "Look at the arms in the pews. The lines that are highest reach the heart first. Your light holds them back.",
			"Four of these are sick: the storekeeper, the cook, the teacher, the driver, the nurse. Whoever calls you first has the least time.").at_once()
