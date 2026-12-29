class_name FreeWard
extends CrabenPart
## Mission 16 of Craben, "The free ward", on the third floor: the men who had no money. Eleven come in three waves. The ward
## has two doors and two beds on wheels, and a bed before a door holds it for a while. Three patients are alive behind the
## beds. Harry takes them to the women's ward, and each of them gives him something.

const ORDERS := ["talk_to", "move_bed", "gives_way", "begin", "next_wave", "fall_quiet", "sit", "has_arrived"]
const DIRECTOR_KEY := "key_director"
const GATE_LOCKED := "THIRD FLOOR. A gate over the whole stair, and it is locked."
const GATES := [["StairsA", Vector3(-11.5, 5.6, -16.0), Vector3(2.8, 3.2, 0.5)], ["StairsC", Vector3(17.0, 5.6, -4.0), Vector3(1.8, 3.2, 0.5)]]
const UP_SAYS := "The third floor. It is cold up here, and nobody has ever painted the walls."

const WARD := Rect2(-16, -40, 22, 10)
const DOORS: Array[String] = ["x -13 -30", "x 2 -30"]
const NURSES_DOOR := "z 6 -35"
const SHUT: Array[String] = ["x -13 -14", "x 18 -6"]
## Before which door, and where the bed stands when nobody needs it.
const AT_DOOR: Array[Vector3] = [Vector3(-13, TOP, -30.76), Vector3(2, TOP, -30.76)]
const AT_REST: Array[Vector3] = [Vector3(-13, TOP, -33.25), Vector3(2, TOP, -33.25)]
const BED := Vector3(2.16, 1.0, 0.94)
const PUSHES := 0.9
## So long a bed holds a door they beat on, in s.
const HOLDS := 14.0

const SLEEPERS := [[Vector3(-11.2, TOP, -36.4), 0.3], [Vector3(-6.4, TOP, -37.0), PI], [Vector3(-1.6, TOP, -36.6), 2.4], [Vector3(3.3, TOP, -36.9), 1.2]]
const FROM := [Vector3(-18, TOP, -21), Vector3(18, TOP, -21), Vector3(-8, TOP, -12), Vector3(8, TOP, -12)]
const REST := 11.0
const PATIENTS := [["ward_a", Vector3(-13.6, TOP, -38.9), PI, "Thomas"], ["ward_b", Vector3(-4.0, TOP, -39.0), PI, "Edith"], ["ward_c", Vector3(3.2, TOP, -38.9), PI, "Gabriel"]]
const WOMEN := Rect2(20, -40, 10, 14)
const SEATS: Array[Vector3] = [Vector3(27.62, TOP + 0.10, -29.8), Vector3(27.62, TOP + 0.10, -32.2), Vector3(27.62, TOP + 0.10, -34.6)]

const WAKE_SAYS := "Four of them stand between the beds. Somebody breathes behind the last bed, and that one is alive."
const MORE_SAYS := "Steps in the corridor, and many of them. The beds have wheels."
const STRONG_SAYS := "Now a strong one. Two crawl beside him."
const QUIET_SAYS := "It is quiet. Behind the beds three people get up, slowly."
const BREAKS := "The bed gives way. Push it back!"
const HIDES_SAYS: Array[String] = ["Thomas: \"Quiet. They hear everything.\"", "Edith: \"Are you a doctor? Then go away.\"", "Gabriel: \"Push the bed against the door. We did that too.\""]
const COMES_SAYS: Array[String] = ["Thomas: \"The women's ward has a lock on the inside. I can walk.\"", "Edith: \"Nobody came up here for us before. Not once.\"", "Gabriel: \"We drank only water. The coffee was for the doctors.\""]
const GIVES: Array[String] = ["Thomas gives you six bullets. \"From the guard. He does not need them now.\"", "Edith gives you two bandages. \"I washed them myself.\"", "Gabriel gives you a knife. \"It was for my bread.\""]
const THANKS: Array[String] = ["Thomas: \"Go. We lock the door behind you.\"", "Edith: \"She cries at night, down there. Under the floor.\"", "Gabriel: \"Find the director's room. He wrote everything down.\""]
const HARRY_SAYS := "Harry: \"Three people. Somebody has to get them out of here.\""
const DOOR_SAYS := "She stands behind them, in the light of the corridor, in her white coat. When you look again nobody is there."

enum Stage { GATE, SEARCH, FIGHT, WALK, DONE }

var stage := Stage.GATE
var people: Array[WardPatient] = []
var safe: Array[bool] = [false, false, false]
var beds: Array[WardBed] = []

var _wave := 0
var _until := 0.0
var _told := false


## A bed on wheels. He pushes it before a door, and pulls it back.
class WardBed extends AnimatableBody3D:
	var ward: FreeWard
	var number := 0
	var blocks := false
	var moves := false
	var held := 0.0
	var beats := 0.0
	var shape := CollisionShape3D.new()

	func get_prompt(_who: Player) -> String:
		return "" if moves else "Pull the bed back" if blocks else "Push the bed against the door"

	func interact(_who: Player) -> void:
		if not moves and (blocks or ward.may_push(number)):
			SharedWorld.order(ward, "move_bed", [number, blocks])


func lay_out() -> void:
	for gate: Array in GATES:
		spot(gate[1], gate[2], "Gate" + gate[0], _ask_gate, _open_gates)
	for title: String in ["z -20 -15", "x -28 -20", "z -20 -25"]:
		_level.lock(_level.door_top(title), DIRECTOR_KEY, "Unlock the door", "MEDICAL DIRECTOR. Locked." if title.ends_with("15") else "BOARD ROOM. Locked.")
	for i in 2:
		var bed := WardBed.new()
		bed.ward = self
		bed.number = i
		bed.name = "WardBed%d" % (i + 1)
		bed.sync_to_physics = false
		bed.collision_layer = 1 | LooseThings.REACH_LAYER
		bed.collision_mask = 0
		var box := BoxShape3D.new()
		box.size = BED
		bed.shape.shape = box
		bed.shape.position.y = BED.y / 2.0
		bed.add_child(bed.shape)
		add_child(bed)
		var mesh := show_thing("ward_bed", Vector3.ZERO)
		shine(mesh, 0.35)
		mesh.reparent(bed, false)
		bed.position = AT_REST[i]
		beds.append(bed)
	for i in 8:
		var one := guest(SLEEPLESS, "Free%d" % (i + 1))
		if i < SLEEPERS.size():
			one.turn_up(SLEEPERS[i][0], SLEEPERS[i][1])
	guest(preload("res://scenes/characters/orderly.tscn"), "FreeStrong")
	guest(DRAGGER, "FreeCrawl1")
	guest(DRAGGER, "FreeCrawl2")
	for i in 3:
		var one := WardPatient.make(PATIENTS[i][0], PATIENTS[i][3], PATIENTS[i][1], PATIENTS[i][2])
		one.player = player
		one.seat = Transform3D(Basis(Vector3.UP, PI / 2.0), SEATS[i])
		one.ask = _ask_patient.bind(i)
		one.does = _reach_out.bind(i)
		one.arrived.connect(_on_arrived.bind(i))
		add_child(one)
		people.append(one)
	var key := _level.thing(Pickup.new(), "key", Vector3(8.3, TOP + 0.79, -36.55), 40.0, Vector3(0.7, 0.35, 0.6), "DirectorsKey") as Pickup
	key.item = DIRECTOR_KEY
	key.prompt = "Take the key"
	key.taken_message = "A key with a brass tag: DIRECTOR."
	key.taken.connect(func() -> void: _level.checkpoint("the ward nurse's room"))
	_level.bullets(Vector3(8.9, TOP + 0.79, -36.7), 10.0, 6, "WardBullets1")
	_level.bullets(Vector3(-5.6, TOP + 0.96, -35.4), 30.0, 6, "WardBullets2")
	_level.bandage(Vector3(-5.15, TOP + 0.96, -35.35), 0.0, "WardBandage1")


func is_fighting() -> bool:
	return stage == Stage.FIGHT


func lets_hide() -> bool:
	return stage == Stage.FIGHT or not is_fighting()


func in_ward(at: Vector3) -> bool:
	return at.y > 7.0 and WARD.has_point(Vector2(at.x, at.z))


# ---------------------------------------------------------------- the gates over the stairs

func _ask_gate() -> String:
	return "" if stage != Stage.GATE else "Unlock the gate" if player.items.has(Recovery.KEY_UP) and _level.part("Laboratory").stage == Laboratory.Stage.DONE else "Look at the gate"


func _open_gates() -> void:
	if not player.items.has(Recovery.KEY_UP):
		say_to_him(GATE_LOCKED)
		if is_me():
			Sounds.on(player, "gate_locked")
		return
	if _level.part("Laboratory").stage != Laboratory.Stage.DONE:
		say_to_him("Not without the serum. Whatever is up there, it was a doctor or a patient.")
		return
	stage = Stage.SEARCH
	Sounds.on(player, "key_turn")
	for gate: Array in GATES:
		var body: Node = _level.get_node(gate[0] + "/Gate")
		(body as CollisionObject3D).collision_layer = 0
		var mesh: Node3D = body.get_node("Mesh")
		var way := mesh.create_tween()
		way.tween_property(mesh, "position:y", 2.55, 1.6).set_trans(Tween.TRANS_SINE)
		way.tween_callback(body.queue_free)
	for gate: Array in GATES:
		Sounds.at(self, "gate_squeal", gate[1])
	_level.checkpoint("the stairs")


func _drop_gates() -> void:
	for gate: Array in GATES:
		var body := _level.get_node_or_null(gate[0] + "/Gate")
		if body:
			body.queue_free()


# ---------------------------------------------------------------- beds before doors

func may_push(which: int) -> bool:
	var door := _level.door_top(DOORS[which])
	if door.is_open and alive().any(func(one: Hunter) -> bool: return one.global_position.distance_to(door.global_position) < DoubleDoor.TOO_NEAR):
		player.hud.show_message("Too late to shut the doors.")
		return false
	return true


func move_bed(which: int, back: bool) -> void:
	if beds[which].moves or beds[which].blocks != back:
		return
	if back:
		pull(which)
	else:
		push(which)


func push(which: int) -> void:
	var bed := beds[which]
	var door := _level.door_top(DOORS[which])
	if door.is_open:
		door.shut(0.3)
	bed.moves = true
	bed.shape.disabled = true
	door.holds_them = true
	Sounds.at(bed, "bed_rolls", Vector3.UP * 0.5, 2.0, 30.0)
	if _over(AT_DOOR[which]):
		Settings.buzz(120)
		player.step_back(Vector3(AT_DOOR[which].x, player.global_position.y, AT_DOOR[which].z - 1.2), 0.4)
	await _roll(bed, AT_DOOR[which], PUSHES)
	bed.blocks = true
	bed.held = 0.0


func pull(which: int) -> void:
	var bed := beds[which]
	bed.moves = true
	bed.blocks = false
	bed.shape.disabled = true
	Sounds.at(bed, "bed_rolls", Vector3.UP * 0.5, 0.0, 24.0)
	await _roll(bed, AT_REST[which], PUSHES)
	_level.door_top(DOORS[which]).holds_them = false


func _roll(bed: WardBed, to: Vector3, seconds: float) -> void:
	var way := bed.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	way.tween_property(bed, "global_position", to, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await way.finished
	bed.moves = false


## Somebody stands where the bed is, or would be.
func _over(at: Vector3) -> bool:
	var off := player.global_position - at
	return absf(off.x) < BED.x / 2.0 + 0.42 and absf(off.z) < BED.z / 2.0 + 0.42 and absf(off.y) < 1.6


func _hold(bed: WardBed, delta: float) -> void:
	if bed.shape.disabled and not bed.moves and not _over(bed.global_position):
		bed.shape.disabled = false
	if not bed.blocks:
		return
	var door := _level.door_top(DOORS[bed.number])
	var beating := 0
	for one in alive():
		var off := one.global_position - door.global_position
		if off.z > 0.0 and off.z < 2.2 and absf(off.x) < 1.6:
			beating += 1
			if not one.puppet:
				one._stuck = 0.0
				one._ignoring = 0.0
	if beating == 0:
		return
	bed.held += delta * (1.0 if beating < 3 else 1.3)
	bed.beats -= delta
	if bed.beats <= 0.0:
		bed.beats = 1.15
		Sounds.at(door, "door_bang", DoubleDoor.MIDDLE, 0.0, 34.0)
		bed.global_position.z = AT_DOOR[bed.number].z - 0.04 - 0.10 * bed.held / HOLDS
	if bed.held > HOLDS:
		bed.held = HOLDS
		SharedWorld.agree(self, "gives_way", [bed.number])


func gives_way(which: int) -> void:
	var bed := beds[which]
	var door := _level.door_top(DOORS[which])
	if not bed.blocks:
		return
	bed.blocks = false
	bed.moves = true
	bed.shape.disabled = true
	door.holds_them = false
	door._way = 1.0
	door.open()
	Sounds.at(door, "door_burst", DoubleDoor.MIDDLE, 2.0, 50.0)
	player.hud.show_message(BREAKS)
	_roll(bed, AT_REST[which], 0.45)


# ---------------------------------------------------------------- three waves

func _physics_process(delta: float) -> void:
	for bed in beds:
		_hold(bed, delta)
	match stage:
		Stage.SEARCH:
			if not _told and player.global_position.y > 7.6 and player.is_on_floor():
				_told = true
				player.hud.show_message(UP_SAYS)
			if _level.any_in(in_ward) or alive().any(func(one: Sleepless) -> bool: return not one.drinks):
				SharedWorld.agree(self, "begin")
		Stage.FIGHT:
			_fight(delta)
		Stage.WALK:
			for i in 3:
				if people[i].state == WardPatient.State.FOLLOWS and not people[i].goes_to_seat and _in_womens(people[i].global_position):
					SharedWorld.agree(self, "sit", [i])


func sit(which: int) -> void:
	people[which].goes_to_seat = true


func _in_womens(at: Vector3) -> bool:
	return at.y > 7.0 and WOMEN.grow(-0.7).has_point(Vector2(at.x, at.z))


func begin() -> void:
	if stage != Stage.SEARCH:
		return
	stage = Stage.FIGHT
	_wave = 0
	_level.door_top(NURSES_DOOR).holds_them = true
	let_through(DOORS + SHUT, true)
	player.hud.show_message(WAKE_SAYS)


func _fight(delta: float) -> void:
	call_all(delta)
	if _until > 0.0:
		_until -= delta
		if _until <= 0.0:
			_send_wave()
		return
	var left := alive().size()
	if _wave < 2 and left <= (1 if _wave == 1 else 0):
		SharedWorld.agree(self, "next_wave", [_wave + 1])
	elif _wave == 2 and left == 0 and all_dead():
		SharedWorld.agree(self, "fall_quiet")


func next_wave(which: int) -> void:
	if stage != Stage.FIGHT or which != _wave + 1:
		return
	_wave = which
	_until = REST
	player.hud.show_message(MORE_SAYS if _wave == 1 else STRONG_SAYS)


func _send_wave() -> void:
	for i: int in ([4, 5, 6, 7] if _wave == 1 else [8, 9, 10]):
		send(guests[i], FROM)


func fall_quiet() -> void:
	if stage != Stage.FIGHT:
		return
	stage = Stage.WALK
	_level.door_top(NURSES_DOOR).holds_them = false
	for bed in beds:
		if bed.blocks:
			pull(bed.number)
	for one in people:
		one.hide_again()
	player.hud.show_message(QUIET_SAYS)
	_level.checkpoint("the men's ward")


# ---------------------------------------------------------------- who is alive

func _ask_patient(which: int) -> String:
	var who: String = PATIENTS[which][3]
	match people[which].state:
		WardPatient.State.HIDES:
			return "Take %s with you" % who if stage == Stage.WALK else "Talk to %s" % who
		WardPatient.State.SAFE:
			return "Talk to %s" % who
	return ""


func _reach_out(which: int) -> void:
	SharedWorld.order(self, "talk_to", [which, Craben.id_of(player)])


func talk_to(which: int, who: int) -> void:
	by = who
	if _ask_patient(which):
		_on_patient(which)


func _on_patient(which: int) -> void:
	var one := people[which]
	if one.state == WardPatient.State.SAFE:
		if is_me():
			player.hud.show_subtitle(THANKS[which])
		return
	if stage != Stage.WALK:
		if is_me():
			player.hud.show_subtitle(HIDES_SAYS[which])
		return
	var before := people.filter(func(other: WardPatient) -> bool: return other.state == WardPatient.State.FOLLOWS and not other.goes_to_seat).size()
	one.keeps = 1.4 + 1.1 * before
	one.follow(by)
	Sounds.at(one, "cloth", Vector3.UP)
	player.hud.show_subtitle(COMES_SAYS[which])


func waiting() -> int:
	return people.filter(func(one: WardPatient) -> bool: return one.state == WardPatient.State.HIDES).size()


func _on_arrived(which: int) -> void:
	SharedWorld.agree(self, "has_arrived", [which, people[which].leads_him])


## who: he brought them here.
func has_arrived(which: int, who: int) -> void:
	if safe[which]:
		return
	safe[which] = true
	var mine := who == Craben.id_of(player)
	if people[which].state != WardPatient.State.SAFE:
		people[which].sit_down()
	match which:
		0:
			_level._on_bullets(6)
		1:
			player.items.append_array([Wounds.BANDAGE, Wounds.BANDAGE])
		2:
			if not mine:
				pass
			elif player.fight.has_room():
				player.fight.take("knife", Arms.KINDS.knife.left)
			else:
				_level._on_bullets(6)
	Sounds.on(player, "take")
	player.hud.show_message(GIVES[which] if which != 2 or not mine or player.fight.count("knife") else "Gabriel gives you six bullets. \"I found them. I do not want them.\"")
	if safe.has(false):
		return
	stage = Stage.DONE
	_level.checkpoint("the women's ward")
	await pause(5.0)
	player.hud.show_subtitle(HARRY_SAYS)
	await pause(5.0)
	if player.hud.is_silent():
		player.hud.show_message(DOOR_SAYS)


# ---------------------------------------------------------------- kept with the level

func save_state() -> Dictionary:
	return {"stage": stage, "safe": safe}


func load_state(state: Dictionary) -> void:
	stage = int(state.stage) as Stage
	if stage == Stage.FIGHT:
		stage = Stage.SEARCH
	if stage > Stage.GATE:
		_drop_gates()
		_told = true
	for i in 3:
		safe[i] = state.safe[i]
		if safe[i]:
			people[i].sit_down(true)
