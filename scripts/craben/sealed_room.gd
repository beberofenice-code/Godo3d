class_name SealedRoom
extends CrabenPart
## Mission 19 of Craben, "Give her her son": Aliebel's wristband lies in drawer 9 of the cold room. It opens the last locker of
## the old changing room, and behind that is the room where Fiona lives. The Mother is not killed. He cuts her braids, lights
## four candles while she hangs under the ceiling, and lays the wristband in the empty blanket.

const ORDERS := ["begin"]
const MOTHER := preload("res://scenes/characters/mother.tscn")
const COLD: Array[String] = ["x 25 -10", "z 20 -15", "x 28 -20"]
const COLD_LOCKED := "COLD ROOM. Locked, and the handle is ice."
const CHANGING: Array[String] = ["z -20 -15", "x -22_2 -20"]
const WRISTBAND := "wristband"
const HIDDEN := "x -27_5 -10"

## The drawers: five boxes, each with one above and one below, numbered from the south.
const DRAWER_X := 28.10
const DRAWER_Z: Array[float] = [-11.9, -13.05, -14.2, -15.35, -16.5]
const HIS := 9
const EMPTY: Array[String] = ["Number %d. A name, and a date in September.", "Number %d. Empty. The sheet is folded.", "Number %d. Somebody has tied the feet together. You shut it."]
const BAND_SAYS := "A band of blue paper, for an arm that small. ALIEBEL. WAITED 3 HOURS 40 MINUTES."
const COLD_SAYS := "It is cold in here, and something breathes under the tables."
const UNDER := [Vector3(23.4, DOWN, -12.6), Vector3(23.4, DOWN, -18.4)]
const DRAGGERS_FROM := [Vector3(18, DOWN, -20), Vector3(18, DOWN, -8), Vector3(25, DOWN, -7)]

const LOCKER := Vector3(-28.0, DOWN, -10.40)
const LOCKER_SAYS := "The last locker of the row. A band of blue paper is stuck on it. Behind it, somebody hums."
const NO_BAND := "It does not move. A cold draft comes through the gap."
const OPENS := "The locker swings open like a door. Behind it is one."

const MIDDLE := Vector3(-25.0, DOWN, -4.6)
const HER_PLACE := Vector3(-25.0, DOWN, -2.7)
const CANDLES: Array[Vector3] = [Vector3(-28.9, DOWN, -8.9), Vector3(-21.2, DOWN, -8.9), Vector3(-28.6, DOWN, -1.7), Vector3(-22.4, DOWN, -1.8)]
const HAIR_SHUTS := "Hair grows over the door behind you."
const IN_SAYS := "Dr. Clara: \"Quiet. You will wake him.\""
const BRAIDS_SAY := "Four braids carry her. Crouch when the scissors open. Then cut the one that sticks in the floor."
const CUT_SAYS: Array[String] = ["The last braid is cut. The lights go out.", "One braid left.", "Two braids left. She comes lower.", "Fiona: \"Please, somebody, my son.\""]
const DARK_SAYS := "She is over you, in the dark. Light the four candles. Get out of the ring on the floor."
const LIT_SAYS := "All four burn. She comes down, and she has the blanket in her arms."
const BLANKET_SAYS := "She stands there and holds it out. Do not hit her. Do not run."
const GIVEN: Array[String] = ["Fiona: \"Aliebel.\"", "Fiona: \"You found him. You wrote his name.\"", "Seven small lights come out of her hair. They go up, one after the other, and home.", "Fiona: \"The big one. He is all who had to wait. I cannot stop him.\""]

enum Stage { SHUT, BAND, OPEN, BRAIDS, DARK, BLANKET, DONE }

var stage := Stage.SHUT
var mother: Mother
var lit: Array[bool] = [false, false, false, false]

var _locker: Node3D
var _band: Pickup
var _tray: MeshInstance3D
var _under: Array[Dragger] = []
var _flames: Array[Node3D] = []
var _glows: Array[OmniLight3D] = []
var _curtain: Hair
var _offer: Use
var _children: Array[Node3D] = []
var _their_light := OmniLight3D.new()
var _sent := false
var _was_cold := false
var _home := 0.0
var _begins := false
var _said_all := false


func lay_out() -> void:
	for title in COLD:
		_level.lock(_level.door_below(title), Director.COLD_KEY, "Unlock the cold room", COLD_LOCKED)
	for title in CHANGING:
		_level.lock(_level.door_below(title), SevenNames.LOCKER_KEY, "Unlock the old changing room", "STAFF LOCKERS. Locked. Nobody has used this one for a while.")
	for i in 10:
		var number := i + 1
		var up := i % 2 == 0
		var at := Vector3(DRAWER_X, DOWN + (1.48 if up else 0.52), DRAWER_Z[int(i / 2.0)])
		spot(at, Vector3(0.4, 0.8, 0.9), "Drawer%d" % number, _ask_drawer.bind(number), _on_drawer.bind(number))
		var card := words(self, str(number), at + Vector3(0.012, 0.24, 0.0), Basis(Vector3.UP, -PI / 2.0), 0.13, Color("20262a"))
		card.visibility_range_end = 9.0
	_tray = show_thing("cold_tray", Vector3(DRAWER_X - 0.1, DOWN + 1.36, DRAWER_Z[4]), -90.0)
	shine(_tray, 0.4)
	_tray.visible = false
	_band = _level.thing(Pickup.new(), "wristband", Vector3(DRAWER_X - 0.35, DOWN + 1.55, DRAWER_Z[4]), 30.0, Vector3(0.8, 0.5, 0.8), "Wristband") as Pickup
	_band.item = WRISTBAND
	_band.prompt = "Take the wristband"
	_band.taken_message = BAND_SAYS
	_band.taken.connect(_on_band)
	_show_band(false)
	for i in 4:
		var one: Dragger = guest(DRAGGER, "Cold%d" % (i + 1))
		if i < 2:
			one.lurk(UNDER[i], PI / 2.0 if i == 0 else -PI / 2.0)
			_under.append(one)
	_level.bullets(Vector3(21.0, DOWN + 0.79, -11.0), 40.0, 6, "ColdBullets")
	_level.bandage(Vector3(21.35, DOWN + 0.79, -10.85), 0.0, "ColdBandage")
	# The last locker of the row stands before a door.
	_level.lock(_level.door_below(HIDDEN), "", "", NO_BAND)
	_locker = Node3D.new()
	_locker.position = LOCKER
	_locker.rotation.y = 0.0
	add_child(_locker)
	var box := show_thing("last_locker", Vector3.ZERO)
	shine(box, 0.65)
	box.reparent(_locker, false)
	box.position = Vector3(1.04, 0, 0)
	box.rotation.y = PI
	spot(LOCKER + Vector3(0.5, 1.0, -0.3), Vector3(1.0, 1.9, 0.35), "LastLocker", _ask_locker, _on_locker)
	_level.bandage(Vector3(-25.2, DOWN + 0.47, -13.6), 30.0, "LockerBandage1")
	_level.bandage(Vector3(-26.4, DOWN + 0.47, -16.2), 70.0, "LockerBandage2")
	_level.bullets(Vector3(-24.6, DOWN + 0.47, -16.2), 10.0, 6, "LockerBullets")
	_shells(Vector3(-27.1, DOWN + 0.47, -13.6), 25.0)
	_room()


func _shells(at: Vector3, turn: float) -> void:
	_level.shells(at, turn, 4, "LockerShells")


func _room() -> void:
	mother = MOTHER.instantiate()
	mother.player = player
	add_child(mother)
	mother.braid_cut.connect(_on_cut)
	for i in CANDLES.size():
		var stand := use("candle", CANDLES[i], 0.0, Vector3(0.9, 1.3, 0.9), "BigCandle%d" % (i + 1), func() -> String: return "Light the candle" if stage == Stage.DARK and not lit[i] else "", _light.bind(i))
		(stand.get_node("Mesh") as Node3D).scale = Vector3(2.6, 4.6, 2.6)
		shine(stand, 0.4)
		var flame := SevenNames.Flame.new()
		flame.position = Vector3(0, 1.0, 0)
		var twice := Node3D.new()
		twice.scale = Vector3.ONE * 2.6
		twice.position = Vector3(0, 0.98, 0)
		flame.position = Vector3.ZERO
		twice.add_child(flame)
		stand.add_child(twice)
		_flames.append(twice)
		var glow := OmniLight3D.new()
		glow.light_color = Color(1.0, 0.66, 0.30)
		glow.omni_range = 5.5
		glow.light_energy = 1.3
		glow.position = CANDLES[i] + Vector3(0, 1.25, 0)
		add_child(glow)
		_glows.append(glow)
	_offer = spot(Vector3(0, 1.1, -0.5), Vector3(0.9, 1.2, 0.8), "Blanket", func() -> String: return "Lay the wristband in the blanket" if mother.is_offering else "", _give)
	_offer.reparent(mother, false)
	_offer.position = Vector3(0, 1.1, -0.35)
	for i in 7:
		var one := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.055
		ball.height = 0.11
		ball.radial_segments = 10
		ball.rings = 6
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.albedo_color = Color("a8e4ff") * 1.35
		ball.material = paint
		one.mesh = ball
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(one)
		_children.append(one)
	_their_light.light_color = Color("a8e4ff")
	_their_light.omni_range = 5.0
	_their_light.light_energy = 0.9
	add_child(_their_light)
	_show_lights()


func is_fighting() -> bool:
	return stage in [Stage.BRAIDS, Stage.DARK, Stage.BLANKET] or _sent and not all_dead()


func in_room(at: Vector3) -> bool:
	return at.y < -3.0 and at.y > -5.0 and at.x < -20.2 and at.x > -30.0 and at.z > -9.5 and at.z < 0.0


func in_cold(at: Vector3) -> bool:
	return at.y < -3.0 and at.x > 20.2 and at.z < -10.2 and at.z > -20.0


# ---------------------------------------------------------------- the cold room

func _ask_drawer(number: int) -> String:
	return "" if number == HIS and stage != Stage.SHUT else "Open drawer %d" % number


func _on_drawer(number: int) -> void:
	Sounds.at(self, "cold_drawer", Vector3(DRAWER_X, DOWN + 1.0, DRAWER_Z[int((number - 1) / 2.0)]))
	if number != HIS:
		say_to_him(EMPTY[number % EMPTY.size()] % number)
		return
	stage = Stage.BAND
	player.hud.show_message("Number 9. The sheet is very small. A blue band lies on it.")
	_tray.visible = true
	_tray.position.x = DRAWER_X + 0.5
	create_tween().tween_property(_tray, "position:x", DRAWER_X - 0.45, 1.1).set_trans(Tween.TRANS_SINE)
	await pause(1.0)
	_show_band(true)


func _show_band(on: bool) -> void:
	if is_instance_valid(_band):
		_band.visible = on
		_band.collision_layer = LooseThings.REACH_LAYER if on else 0


func _on_band() -> void:
	_sent = true
	for i in _under.size():
		call_out(i)
	for i in [2, 3]:
		send(guests[i], DRAGGERS_FROM)
	let_in()


func let_in() -> void:
	for title in COLD:
		_level.door_below(title).unlock()


func _on_guest_died() -> void:
	if _sent and all_dead():
		_level.checkpoint("the cold room")


# ---------------------------------------------------------------- behind the lockers

func _ask_locker() -> String:
	return "" if stage > Stage.BAND else "Hold the wristband to the locker" if player.items.has(WRISTBAND) else "Look at the last locker"


func _on_locker() -> void:
	if not player.items.has(WRISTBAND):
		say_to_him(LOCKER_SAYS)
		return
	stage = Stage.OPEN
	Sounds.at(self, "gate_squeal", LOCKER + Vector3.UP, 0.0, 45.0)
	player.hud.show_message(OPENS)
	_swing(true)
	_level.checkpoint("the old changing room")


func _swing(seen: bool) -> void:
	var door := _level.door_below(HIDDEN)
	door.opens_by_hand = true
	door.unlock()
	if seen:
		create_tween().tween_property(_locker, "rotation:y", 1.85, 1.5).set_trans(Tween.TRANS_BACK)
	else:
		_locker.rotation.y = 1.85


# ---------------------------------------------------------------- the Mother

func _physics_process(delta: float) -> void:
	if stage < Stage.BRAIDS and not _was_cold and in_cold(player.global_position):
		_was_cold = true
		player.hud.show_message(COLD_SAYS)
	if _sent:
		call_all(delta)
	if stage == Stage.OPEN and not _begins and _level.any_in(_far_in):
		if _level.all_in(_far_in):
			SharedWorld.agree(self, "begin")
		elif _far_in(player.global_position) and not _said_all:
			# Her hair would shut the others out.
			_said_all = true
			player.hud.show_message(NOT_ALL)
	if absf(player.global_position.y - DOWN) < 2.0:
		_move_lights(delta)


func _far_in(at: Vector3) -> bool:
	return in_room(at) and at.z > -8.6


func begin() -> void:
	if _begins:
		return
	_begins = true
	stage = Stage.BRAIDS
	_shut_in(true)
	player.hud.show_subtitle(IN_SAYS)
	mother.appear(HER_PLACE, 0.0, Mother.Part.WAITS)
	save_now("the sealed room")
	await pause(3.0)
	mother.set_part(Mother.Part.BRAIDS)
	player.hud.show_message(BRAIDS_SAY)


func _shut_in(on: bool) -> void:
	var door := _level.door_below(HIDDEN)
	if on:
		if door.is_open:
			door.shut(0.3)
		door.opens_by_hand = false
		door.locked_message = "Hair. It does not let go."
		_curtain = Hair.over(1.2, 2.2)
		door.add_child(_curtain)
		_curtain.position.z = 0.10
		Sounds.at(door, "growth", Vector3.UP)
		player.hud.show_message(HAIR_SHUTS)
	else:
		door.opens_by_hand = true
		door.locked_message = ""
		door.unlock()
		if _curtain:
			_curtain.shrink(2.2)
			_curtain = null


func _on_cut(left: int) -> void:
	player.hud.show_message(CUT_SAYS[left]) if left != 3 else player.hud.show_subtitle(CUT_SAYS[3])
	if left == 0:
		_go_dark()


func _go_dark() -> void:
	stage = Stage.DARK
	mother.set_part(Mother.Part.WAITS)
	_dim(true)
	save_now("the sealed room")
	await pause(3.6)
	if stage != Stage.DARK:
		return
	mother.set_part(Mother.Part.CEILING)
	player.hud.show_message(DARK_SAYS)


## The lamps down here, and only the painted ones. The generator runs on.
func _dim(on: bool) -> void:
	if on:
		Sounds.on(player, "power_down", -4.0)
		for part in Power.DIES:
			Power.glimmer(part.x)
			if part.y > 0.0:
				await pause(part.y)
		if stage in [Stage.DARK, Stage.BLANKET]:
			Power.glimmer(0.03)
	else:
		var way := create_tween()
		way.tween_method(Power.glimmer, 0.03, 1.0, 2.6)


func _light(which: int) -> void:
	lit[which] = true
	Sounds.on(player, "match", 0.0)
	_show_lights()
	var left := lit.count(false)
	if left > 0:
		player.hud.show_message("%d more." % left)
		return
	stage = Stage.BLANKET
	mother.set_part(Mother.Part.WAITS)
	Sounds.at(mother, "mother_cries", Vector3.UP * 1.5, 2.0, 40.0)
	player.hud.show_message(LIT_SAYS)
	save_now("the sealed room")
	await pause(3.4)
	if stage != Stage.BLANKET:
		return
	mother.appear(HER_PLACE, PI, Mother.Part.BLANKET)
	await pause(3.0)
	player.hud.show_message(BLANKET_SAYS)


func _show_lights() -> void:
	for i in lit.size():
		_flames[i].visible = lit[i]
		_glows[i].visible = lit[i]
	var there := stage in [Stage.OPEN, Stage.BRAIDS, Stage.DARK, Stage.BLANKET] or _home > 0.0
	for i in _children.size():
		_children[i].visible = there
	_their_light.visible = there


## The seven stay with her. In the dark they show which candle does not burn yet. In the end they go up.
func _move_lights(delta: float) -> void:
	_show_lights()
	var now := Time.get_ticks_msec() / 1000.0
	var round_what := MIDDLE + Vector3.UP * 0.9
	var wide := 1.9
	if stage in [Stage.BRAIDS, Stage.BLANKET]:
		round_what = mother.global_position + Vector3.UP * 2.1
		wide = 0.75
	elif stage == Stage.DARK and lit.has(false):
		var best := lit.find(false)
		for i in lit.size():
			if not lit[i] and CANDLES[i].distance_to(player.global_position) < CANDLES[best].distance_to(player.global_position):
				best = i
		round_what = CANDLES[best] + Vector3.UP * 1.35
		wide = 0.45
	if _home > 0.0:
		_home += delta
	for i in _children.size():
		var way := now * 0.7 + i * TAU / 7.0
		var to := round_what + Vector3(sin(way) * wide, 0.16 * sin(now * 1.7 + i * 2.0), cos(way) * wide)
		if _home > 0.0:
			to += Vector3.UP * maxf(0.0, _home - 1.0 - i * 0.7) * 1.4
			if to.y > DOWN + 3.0:
				_children[i].visible = false
		_children[i].global_position = _children[i].global_position.lerp(to, 1.0 - exp(-2.6 * delta))
	_their_light.global_position = _their_light.global_position.lerp(round_what + Vector3.UP * 0.2, 1.0 - exp(-2.6 * delta))
	if _home > 8.0:
		_home = 0.0


func _give() -> void:
	if stage != Stage.BLANKET:
		return
	stage = Stage.DONE
	player.items.erase(WRISTBAND)
	mother.set_part(Mother.Part.RESTS)
	_home = 0.1
	_dim(false)
	_shut_in(false)
	Sounds.on(player, "paper", -4.0)
	Sounds.at(self, "chapel_chord", MIDDLE + Vector3.UP, -2.0, 40.0)
	var run: LastRun = _level.part("LastRun")
	run.get_ready()
	for line in GIVEN:
		player.hud.show_subtitle(line)
		await pause(4.4)
	run.begin()


# ---------------------------------------------------------------- kept with the level

func save_state() -> Dictionary:
	return {"stage": stage, "lit": lit, "sent": _sent, "tray": is_instance_valid(_tray) and _tray.visible}


func load_state(state: Dictionary) -> void:
	stage = int(state.stage) as Stage
	_sent = state.sent
	if stage >= Stage.BAND:
		_was_cold = true
		_tray.visible = true
		_tray.position.x = DRAWER_X - 0.45
		_show_band(not state.sent)
	if _sent:
		let_in()
		for one in _under:
			if one.is_lurking() and not one.dead:
				one.come_out()
	if stage >= Stage.OPEN:
		_swing(false)
	if stage in [Stage.BLANKET, Stage.DONE]:
		lit = [true, true, true, true]
	if stage == Stage.DONE:
		mother.appear(HER_PLACE, 0.0, Mother.Part.RESTS)
	_show_lights()


## In the middle of the fight he starts again with the part where he was.
func after_resume() -> void:
	if stage not in [Stage.BRAIDS, Stage.DARK, Stage.BLANKET]:
		return
	_begins = true
	_shut_in(true)
	match stage:
		Stage.BRAIDS:
			mother.appear(HER_PLACE, 0.0, Mother.Part.WAITS)
			await pause(2.6)
			mother.set_part(Mother.Part.BRAIDS)
			player.hud.show_message(BRAIDS_SAY)
		Stage.DARK:
			mother.appear(HER_PLACE, 0.0, Mother.Part.WAITS)
			mother.braids_left = 0
			await _dim(true)
			await pause(1.6)
			mother.set_part(Mother.Part.CEILING)
			player.hud.show_message(DARK_SAYS)
		Stage.BLANKET:
			mother.appear(HER_PLACE, 0.0, Mother.Part.WAITS)
			await _dim(true)
			await pause(1.6)
			mother.set_part(Mother.Part.BLANKET)
			player.hud.show_message(BLANKET_SAYS)
