class_name Recovery
extends CrabenPart
## Mission 14 of Craben, "Doctor Bella": three voices behind three curtains. Two come out of loudspeakers, and the third rings.
## A patient does not have a bell. She has the keys of the laboratory and of the stairs, and a drop of what is in all of them.

const ORDERS := ["mouth_closes", "lies_there"]
const DOORS: Array[String] = ["z 20 -8", "x 24 -10", "z 20 -13", "x 24 -16", "z 20 -21", "x 28 -26", "z 20 -30", "x 26 -34", "z 20 -37"]
const BELLA := preload("res://scenes/characters/bella.tscn")
## Where a curtain hangs, which way it looks, in degrees, and what stands behind it.
const CURTAINS := [[Vector3(22.4, UP, -28.75), 180.0, Vector3(22.4, UP + 0.80, -27.6)], [Vector3(27.35, UP, -28.6), -90.0, Vector3(28.6, UP + 0.80, -28.6)], [Vector3(27.35, UP, -31.8), -90.0, Vector3(28.6, UP + 0.80, -31.8)]]
const HERS := 1
const KEY_UP := "key_upper"
const KEY_LAB := "key_lab"
const VIRUS := "virus"
const LOCKED := "SURGERY. Locked."
const SAY: Array[String] = ["Behind a curtain: \"Nurse... it hurts...\"", "Behind a curtain: \"Nurse... please come...\" A small bell rings.", "Behind a curtain: \"Nurse... it hurts...\""]
const SPEAKS := "A loudspeaker on an empty bed. It says the same words, over and over. Something has heard you."
const SHE_COMES := "\"At last,\" says Doctor Bella. \"I ring, and somebody comes.\""
const HOW := "Six mouths under her coat. They open when she screams: shoot then."
const RINGS := "She rings the bell. Two of them come."
const LEFT_SAYS := "A mouth has closed. %d left."
const LAST := "One mouth is left!"
const TAKES := "Her bell, the key of the laboratory, the key of the stairs, and a vial. In it something moves."
const HARRY_SAYS := "Harry: \"She was a doctor too. She rang, and nobody came.\""
const FROM := [Vector3(18, UP, -21), Vector3(18, UP, -38), Vector3(12, UP, -28), Vector3(25, UP, -18)]
const SPEAKS_EVERY := 5.0

enum Stage { SEARCH, FIGHT, LIES, DONE }

var stage := Stage.SEARCH
var bella: Bella
var open: Array[bool] = [false, false, false]

var _cloth: ShaderMaterial
var _curtains: Array[StaticBody3D] = []
var _until := 2.0
var _turn := 0
var _helpers := 0
var _rang := 0


func lay_out() -> void:
	for title in DOORS:
		_level.lock(_level.door_up(title), IntensiveCare.KEY, "Unlock Surgery", LOCKED)
	for i in CURTAINS.size():
		var one := use("bed_curtain", CURTAINS[i][0], CURTAINS[i][1], Vector3(2.0, 2.1, 0.3), "Curtain%d" % (i + 1), func() -> String: return "Pull back the curtain", _pull.bind(i), true)
		for shape in one.get_children():
			if shape is CollisionShape3D:
				shape.position.y = 1.15
		var cloth: MeshInstance3D = one.get_node("Mesh")
		if _cloth == null:
			# The lamps of the room are painted into the building only. Without this it hangs there black.
			_cloth = cloth.material_override.duplicate()
			_cloth.set_shader_parameter("shines", 0.6)
		cloth.material_override = _cloth
		_curtains.append(one)
		if i != HERS:
			show_thing("speaker", CURTAINS[i][2], CURTAINS[i][1])
	bella = guest(BELLA, "DoctorBella")
	bella.mouth_shut.connect(func(left: int) -> void:
		if left:
			SharedWorld.order(self, "mouth_closes", [left]))
	for i in 6:
		guest(SLEEPLESS, "Called%d" % (i + 1))
	_level.bullets(Vector3(24.2, UP + 0.94, -39.4), 10.0, 6, "SterileBullets")
	_level.bullets(Vector3(28.2, UP + 0.87, -10.5), 10.0, 6, "ScrubBullets")
	_level.bandage(Vector3(22.8, UP + 0.94, -39.4), 0.0, "SterileBandage1")
	_level.bandage(Vector3(23.2, UP + 0.94, -39.5), 60.0, "SterileBandage2")
	_level.bandage(Vector3(27.4, UP + 0.87, -10.5), 60.0, "ScrubBandage")


func is_fighting() -> bool:
	return stage == Stage.FIGHT or stage == Stage.SEARCH and not alive().is_empty()


func in_room(at: Vector3) -> bool:
	return Rect2(20, -34, 10, 8).has_point(Vector2(at.x, at.z)) and at.y > 3.0 and at.y < 7.0


func _pull(which: int) -> void:
	let_through(DOORS)
	open[which] = true
	Sounds.on(player, "cloth")
	_drop_curtain(which)
	if which != HERS:
		Sounds.at(self, "radio_call", CURTAINS[which][2], 4.0, 45.0)
		player.hud.show_message(SPEAKS)
		_call_one()
		return
	stage = Stage.FIGHT
	var at: Vector3 = CURTAINS[HERS][0] + Vector3(-0.15, 0, 0)
	var him := SharedWorld.who(by) if Network.in_match() else player
	var way := (him if him else player).global_position - at
	SharedHunters.hand(bella, by)
	bella.come(at, atan2(-way.x, -way.z))
	bella.fights = true
	bella.ring()
	if in_room(player.global_position):
		player.startle(0.8)
	if player.global_position.distance_to(at) < 2.2:
		player.step_back(player.global_position + Vector3(-1.2, 0, 0), 0.5)
	_level.tell_of(bella, 120.0)
	player.hud.show_message(SHE_COMES)
	await pause(4.0)
	if stage == Stage.FIGHT:
		player.hud.show_message(HOW)


func _drop_curtain(which: int) -> void:
	if is_instance_valid(_curtains[which]):
		_curtains[which].queue_free()


func _call_one() -> void:
	if _helpers < guests.size() - 1:
		_helpers += 1
		send(guests[_helpers], FROM)


func _physics_process(delta: float) -> void:
	if stage == Stage.SEARCH and in_room(player.global_position):
		_until -= delta
		if _until <= 0.0:
			_until = SPEAKS_EVERY
			_speak()
	if stage == Stage.FIGHT or stage == Stage.SEARCH and not alive().is_empty():
		call_all(delta)


func _speak() -> void:
	for k in 3:
		_turn = (_turn + 1) % 3
		if not open[_turn]:
			break
	if open[_turn]:
		return
	if _turn == HERS:
		bella.global_position = CURTAINS[HERS][0]
		Sounds.at(self, "bella_bell", CURTAINS[HERS][2] + Vector3.UP * 0.5, 2.0)
	else:
		Sounds.at(self, "radio_call", CURTAINS[_turn][2], -10.0)
	if player.hud.is_silent():
		player.hud.show_message(SAY[_turn])


func mouth_closes(left: int) -> void:
	bella.show_left(left)
	if _rang == 0 and left <= 4 or _rang == 1 and left <= 2:
		_rang += 1
		bella.ring()
		_call_one()
		_call_one()
		player.hud.show_message(RINGS)
		return
	player.hud.show_message(LAST if left == 1 else LEFT_SAYS % left)


func _on_guest_died() -> void:
	if stage == Stage.FIGHT and bella.dead:
		SharedWorld.agree(self, "lies_there", [bella.beside()])


func lies_there(at: Vector3) -> void:
	if stage != Stage.FIGHT:
		return
	stage = Stage.LIES
	_drop_bell(at)
	_level.checkpoint("the recovery room")
	await pause(3.0)
	player.hud.show_subtitle(HARRY_SAYS)


func _drop_bell(at: Vector3) -> void:
	var one := _level.thing(Pickup.new(), "bell", at, 30.0, Vector3(0.7, 0.45, 0.7), "BellasBell") as Pickup
	one.item = "bell"
	one.prompt = "Take what she carried"
	one.taken_message = TAKES
	one.taken.connect(_on_bell)
	Sounds.at(one, "bella_bell", Vector3.ZERO)


func _on_bell() -> void:
	stage = Stage.DONE
	# If a friend has taken it, he says so.
	if not SharedWorld.applying:
		player.items.append_array([KEY_UP, KEY_LAB, VIRUS])
	_level.checkpoint("the recovery room")


# ---------------------------------------------------------------- kept with the level

func save_state() -> Dictionary:
	return {"stage": stage, "open": open}


func load_state(state: Dictionary) -> void:
	stage = int(state.stage) as Stage
	for i in 3:
		open[i] = state.open[i]
		if open[i]:
			_drop_curtain(i)
	_helpers = guests.filter(func(one: Hunter) -> bool: return one != bella and one.dead).size()


func after_resume() -> void:
	if stage == Stage.LIES:
		_drop_bell(bella.beside())
