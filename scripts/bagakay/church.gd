class_name Church
extends TownPart
## Missions 25 to 29, the church. He shuts the doors on Nicole, bars the side door and rings the bell. Those who still live come
## running, and what is left of the town comes with them. When all of them are in he bars the front doors, and gives the sick
## the vaccine, see scripts/bagakay/sick.gd. Then she breaks the doors. The bell shakes her, and while it does the big shot of
## the Stormglass cracks the black on her: three times. She falls to her knees, and he gives her the last dose. How they leave,
## scripts/bagakay/ride.gd tells.

const ORDERS := ["shut_in", "bar_it", "all_in_here", "begin_sick", "start_sick", "break_in", "she_enters", "shake_her", "cracked_once", "she_kneels", "it_is_over"]

enum Stage { BEFORE, SHUT_IN, READY, HOLD, SHUTS, BARRED, SICK, NICOLE, DOSE, QUIET, OVER }

const INSIDE := Rect2(-54, -36, 23.6, 20.6)
const ROPE := Vector3(-32.9, 0, -32.8)
const FRONT := Vector3(-30.28, 0, -23.0)
const SIDE := Vector3(-52.15, 0, -16.28)
const NEEDS := 3
const PULL_EVERY := 1.7
## With all of them running it is not over at once: seconds after the bell, whom, from where, and on which seat.
const COMING := [
	["Keeper", 7.0, Vector3(-22, 0, 16), Vector3(-45.42, 0.02, -26.4)],
	["Cook", 15.0, Vector3(-6, 0, 0), Vector3(-45.42, 0.02, -25.2)],
	["Teacher", 24.0, Vector3(-4, 0, 0), Vector3(-45.42, 0.02, -19.6)],
	["Driver", 33.0, Vector3(-6, 0, 0), Vector3(-45.42, 0.02, -20.8)],
	["Carpenter", 42.0, Vector3(-30, 0, 3), Vector3(-43.87, 0.02, -26.0)],
	["Friend", 52.0, Vector3(-14, 0, 0), Vector3(-43.87, 0.02, -20.0)],
	["Nurse", 60.0, Vector3(-22, 0, 16), Vector3(-43.87, 0.02, -24.8)],
]
const FROM: Array[Vector3] = [Vector3(-23, 0, -6), Vector3(-23, 0, -30), Vector3(-34, 0, -9.4), Vector3(-20, 0, 1), Vector3(-44, 0, 0)]
## So many at once, and so many in all. A phone cannot draw more.
const AT_ONCE := 4
const IN_ALL := 9
const EVERY := 6.5
const HER := "Nicole"
## The bell carries so far into her, in m.
const BELL_REACHES := 26.0
const BELL_RESTS := 5.5
## With less than one big shot left, somebody throws him a cell.
const HELPS := 30

var stage := Stage.BEFORE
var side_barred := false
var pulls := 0
## So often the big shot has met her while the bell shook her.
var cracks := 0
var is_in: Array[String] = []

var _since := 0.0
var _until_pull := 0.0
var _until_next := 3.0
var _sent := 0
var _rope: MeshInstance3D
var _bell := AudioStreamPlayer3D.new()
var _beam: MeshInstance3D
var _side_beam: MeshInstance3D
var _dose: Use
var _has_told_shot := false
var _shakes: Tween


func lay_out() -> void:
	for i in AT_ONCE:
		guest("Comes%d" % (i + 1), Vector3(-20 + i, 0, 40), 0.0, [Vector3(-34, 0, -23), Vector3(-46, 0, -23)], false)
	_rope = _level.show_thing("bagakay/rope", ROPE)
	_bell.stream = preload("res://assets/bagakay/sounds/church_bell.wav")
	_bell.bus = &"SFX"
	_bell.unit_size = 22.0
	_bell.max_distance = 160.0
	_bell.max_polyphony = 3
	_bell.position = Vector3(-32.8, 9.0, -32.7)
	add_child(_bell)
	spot(ROPE + Vector3.UP * 1.3, Vector3(0.7, 1.6, 0.7), "Rope", _ask_rope, _pull)
	spot(FRONT + Vector3(-0.35, 1.1, 0), Vector3(0.6, 1.2, 2.2), "FrontBar", _ask_front, _bar_front)
	spot(SIDE + Vector3(0, 1.1, -0.35), Vector3(1.2, 1.2, 0.6), "SideBar", _ask_side, _bar_side)
	_beam = _level.show_thing("bagakay/beam", FRONT + Vector3(-0.22, 1.15, 0), 90.0)
	_side_beam = _level.show_thing("bagakay/beam", SIDE + Vector3(0, 1.15, -0.22))
	_side_beam.scale = Vector3(0.62, 1, 1)
	_beam.visible = false
	_side_beam.visible = false
	_level.door("Church").closed.connect(_on_shut)
	_level.nicole.cracked.connect(_on_cracked)
	(_level.part("Sick") as Sick).over.connect(func() -> void: SharedWorld.agree(self, "break_in"))
	var side := _level.door("ChurchSide")
	side.bolted = true
	side.bolt_side = -1.0
	side.bolted_message = "It is bolted from inside."
	_level.bandage(Vector3(-49.4, 0.905, -28.9), 15.0, "ChurchBandage")
	_level.bandage(Vector3(-51.95, 1.13, -22.8), 70.0, "AltarBandage")
	_level.cell(Vector3(-52.0, 1.13, -23.4), 20.0, 30, "AltarBullets")


static func is_inside(at: Vector3) -> bool:
	return INSIDE.has_point(Vector2(at.x, at.z))


func is_fighting() -> bool:
	return stage in [Stage.HOLD, Stage.SHUTS, Stage.BARRED, Stage.NICOLE, Stage.DOSE, Stage.QUIET]


# ---------------------------------------------------------------- the doors

## He has shut them, from inside, and she is not in here with him.
func _on_shut() -> void:
	if stage != Stage.BEFORE or not (_level.part("Park") as ParkChase).is_last() or not SharedWorld.leads() or is_inside(_level.nicole.global_position) and not _level.nicole.away:
		return
	if _level.all_in(is_inside):
		SharedWorld.order(self, "shut_in")
	elif _level.any_in(is_inside):
		SharedWorld.order(_level, "says_all", [NOT_ALL])


func shut_in() -> void:
	(_level.part("Park") as ParkChase).finish()
	stage = Stage.SHUT_IN
	var door := _level.door("Church")
	door.holds_them = true
	door.opens_by_hand = false
	door.locked_message = "Not now. She is out there."
	_until_pull = 0.0
	await pause(2.2)
	if not _level.nicole.away:
		for i in 2:
			_bang(door)
			await pause(1.5)
	_level.nicole.go_away()
	_level.doorbell.is_silent = true
	_level.talk(["Harry: \"She stops. As if she had time.\""])
	if side_barred:
		_get_ready()
	_level.checkpoint("the church")


func _bang(door: DoubleDoor) -> void:
	Sounds.at(door, "door_bang", DoubleDoor.MIDDLE, 4.0, 50.0)
	if player.global_position.distance_to(door.global_position) < 12.0:
		player.jolt(Vector3(0.015, 0.01, 0.015))
	var shakes := create_tween()
	_shakes = shakes
	for leaf: String in ["LeafLeft", "LeafRight"]:
		var one: Node3D = door.get_node_or_null(leaf)
		if one:
			shakes.parallel().tween_property(one, "rotation:y", 0.05 * (1.0 if leaf == "LeafLeft" else -1.0), 0.06)
	shakes.chain()
	for leaf: String in ["LeafLeft", "LeafRight"]:
		var one: Node3D = door.get_node_or_null(leaf)
		if one:
			shakes.parallel().tween_property(one, "rotation:y", 0.0, 0.18)


func _ask_side() -> String:
	return "Bar the side door" if stage in [Stage.SHUT_IN, Stage.READY] and not side_barred else ""


func _bar_side() -> void:
	side_barred = true
	Sounds.at(self, "bolt", SIDE + Vector3.UP)
	_show_bars()
	if stage == Stage.SHUT_IN:
		_get_ready()


func _get_ready() -> void:
	stage = Stage.READY


func _show_bars() -> void:
	_side_beam.visible = side_barred
	if side_barred:
		var side := _level.door("ChurchSide")
		side.opens_by_hand = false
		side.locked_message = "You have barred it."


func _ask_front() -> String:
	if stage != Stage.SHUTS:
		return ""
	return "Bar the doors" if _level.door("Church").is_open or not _beam.visible else ""


func _bar_front() -> void:
	if not is_inside(whose().global_position):
		return
	if get_tree().get_nodes_in_group("threats").any(func(one: Node3D) -> bool: return one.global_position.distance_to(FRONT) < 1.9):
		say_to_him("One of them is in the doorway.")
		return
	if not _level.all_in(is_inside):
		say_to_him(NOT_ALL)
		return
	SharedWorld.agree(self, "bar_it")


func bar_it() -> void:
	var door := _level.door("Church")
	stage = Stage.BARRED
	_since = 0.0
	if door.is_open:
		await door.shut(0.5)
	door.holds_them = true
	_beam.visible = true
	Sounds.at(self, "bolt", FRONT + Vector3.UP, 2.0)
	player.hud.show_message("Barred.")
	# Whoever is still outside stays there.
	for one in alive():
		if not is_inside(one.global_position):
			one.go_away()


# ---------------------------------------------------------------- the bell

func _ask_rope() -> String:
	if _until_pull > 0.0:
		return ""
	match stage:
		Stage.READY:
			return "Ring the bell"
		Stage.SHUT_IN:
			return "Ring the bell"
		Stage.NICOLE:
			return "RING THE BELL"
	return ""


func _pull() -> void:
	if stage == Stage.SHUT_IN:
		say_to_him("First bar the side door. Not only the good ones hear this bell.")
		return
	_until_pull = BELL_RESTS if stage == Stage.NICOLE else PULL_EVERY
	_ring()
	pulls += 1
	if stage == Stage.READY:
		if pulls >= NEEDS:
			_begin()
	elif stage == Stage.NICOLE:
		_hurt_her()


func _ring() -> void:
	Sounds.at(self, "rope", ROPE + Vector3.UP * 2.0)
	_bell.play()
	var swing := create_tween().set_trans(Tween.TRANS_SINE)
	swing.tween_property(_rope, "position:y", -0.45, 0.45)
	swing.tween_property(_rope, "position:y", 0.12, 0.6)
	swing.tween_property(_rope, "position:y", 0.0, 0.4)
	Settings.buzz(60)


func _begin() -> void:
	stage = Stage.HOLD
	_since = 0.0
	_until_next = 9.0
	_sent = 0
	is_in.clear()
	var door := _level.door("Church")
	door.holds_them = false
	door.open()
	for one: Array in COMING:
		_level.someone(one[0]).be_gone()
	_level.talk(["Harry: \"The doors! They must be able to get in!\""])


# ---------------------------------------------------------------- they come

func _physics_process(delta: float) -> void:
	_until_pull = maxf(0.0, _until_pull - delta)
	if is_held_up() and stage != Stage.OVER and stage != Stage.QUIET:
		return
	_since += delta
	match stage:
		Stage.HOLD:
			_let_them_come(delta)
		Stage.SHUTS:
			_send_more(delta)
			call_all(delta)
		Stage.BARRED:
			call_all(delta)
			if _since > 5.0 and alive().is_empty():
				SharedWorld.agree(self, "begin_sick")
		Stage.NICOLE:
			_help()


func _let_them_come(delta: float) -> void:
	for one: Array in COMING:
		var who := _level.someone(one[0])
		if who.state == Survivor.State.GONE and _since > one[1]:
			_call_in(one, who)
	_send_more(delta)
	call_all(delta)
	if is_in.size() == COMING.size():
		SharedWorld.agree(self, "all_in_here")


func all_in_here() -> void:
	for one: Array in COMING:
		if one[0] not in is_in:
			is_in.append(one[0])
	stage = Stage.SHUTS
	_level.talk(["The teacher: \"That is all of us. Shut the doors! SHUT THEM!\""])


func _call_in(one: Array, who: Survivor) -> void:
	who.global_position = one[2]
	who.seat = Transform3D(Basis(Vector3.UP, PI / 2.0), one[3])
	var way := NavigationServer3D.map_get_path(get_world_3d().navigation_map, one[2], Vector3(-46.8, 0, -23), true)
	way.append(Vector3(one[3].x, 0.02, -23.0 + signf(one[3].z + 23.0) * 1.0))
	who.run_along(way)
	if not who.arrived.is_connected(_on_arrived.bind(one[0])):
		who.arrived.connect(_on_arrived.bind(one[0]), CONNECT_ONE_SHOT)


func _on_arrived(who: String) -> void:
	if who in is_in:
		return
	is_in.append(who)
	var says: String = {"Keeper": "The storekeeper: \"I heard it! I heard the bell!\"", "Teacher": "The teacher: \"They are right behind me!\"",
			"Cook": "The cook: \"We left the lights on!\"", "Driver": "The driver: \"Leave the doors open! There are more of us!\"",
			"Carpenter": "The carpenter: \"I ran. I have not run in thirty years.\"", "Friend": "Nicole's friend: \"I saw her. She only looked at me.\"",
			"Nurse": "The nurse: \"I brought my bag. Is anybody hurt?\""}[who]
	if stage == Stage.HOLD:
		_level.talk([says])


func _send_more(delta: float) -> void:
	_until_next -= delta
	if not SharedWorld.leads() or _until_next > 0.0 or _sent >= IN_ALL or alive().size() >= AT_ONCE:
		return
	_until_next = EVERY
	for one in guests:
		if one.away or one.dead and _level.how_near(one.global_position) > 3.0 and not _level.is_looked_at(one.global_position, 0.8):
			_sent += 1
			send(one, FROM)
			return


# ---------------------------------------------------------------- those who are sick

func begin_sick() -> void:
	stage = Stage.SICK
	player.wounds.count = 0
	_level.checkpoint("the church")
	await pause(1.2)
	if is_inside_tree() and stage == Stage.SICK:
		SharedWorld.agree(self, "start_sick")


func start_sick() -> void:
	(_level.part("Sick") as Sick).begin()


# ---------------------------------------------------------------- she comes

func break_in() -> void:
	stage = Stage.NICOLE
	pulls = 0
	cracks = 0
	_until_pull = 0.0
	var door := _level.door("Church")
	_level.talk(["Nicole's friend: \"Quiet. Something is on the steps.\""])
	await pause(3.0)
	for i in 3:
		if not is_inside_tree():
			return
		_bang(door)
		await pause([1.6, 1.1, 0.7][i])
		if door.is_open:
			# On the host's phone she is in already.
			return
	if is_inside_tree():
		SharedWorld.agree(self, "she_enters", [Bagakay.id_of(_level.nearest(FRONT))])


func she_enters(who: int) -> void:
	var door := _level.door("Church")
	Sounds.at(door, "door_burst", DoubleDoor.MIDDLE, 4.0, 60.0)
	_beam.visible = false
	if _shakes:
		_shakes.kill()
	door.holds_them = false
	door.open()
	var her := _level.nicole
	her.patrol = [Vector3(-34, 0, -23), Vector3(-46, 0, -23)]
	SharedHunters.hand(her, who)
	her.turn_up(Vector3(-27.6, 0, -23), PI / 2.0)
	her.scream()
	_level.tell_of(her, 200.0)
	_level.talk(["The storekeeper: \"The bell! She stopped before, when it rang! RING THE BELL!\""])


func _hurt_her() -> void:
	var her := _level.nicole
	if her.away or her.global_position.distance_to(ROPE) > BELL_REACHES or not is_inside(her.global_position):
		pulls -= 1
		say_to_him("She is too far away. Let her come closer.")
		return
	SharedWorld.agree(self, "shake_her")


func shake_her() -> void:
	var her := _level.nicole
	if her.puppet:
		her.scream()
	else:
		her.shake()
	if not _has_told_shot:
		_has_told_shot = true
		_level.talk(["It goes right through her. NOW, the big shot!"])


## While the bell shakes her the glass goes deep.
func _on_cracked() -> void:
	if stage == Stage.NICOLE:
		SharedWorld.order(self, "cracked_once", [cracks + 1])


func cracked_once(which: int) -> void:
	if stage != Stage.NICOLE or which != cracks + 1:
		return
	cracks += 1
	Settings.buzz(80)
	if cracks < NEEDS:
		_level.talk([["The black on her cracks. Again: the bell, and then the shot.", "Two of her limbs hang down. Once more!"][cracks - 1]])
		return
	stage = Stage.DOSE
	await pause(Nicole.GLASS_HOLDS + 0.1)
	if is_inside_tree():
		SharedWorld.agree(self, "she_kneels", [_level.nicole.global_position, _level.nicole.rotation.y])


func she_kneels(at: Vector3, facing: float) -> void:
	var her := _level.nicole
	her.global_position = at
	her.rotation.y = facing
	her.scream()
	her.kneel()
	_level.talk(["She falls to her knees. There is one dose left."])
	_dose = spot(her.global_position + Vector3.UP * 0.9, Vector3(1.8, 1.8, 1.8), "LastDose",
			func() -> String: return "Give her the dose" if stage == Stage.DOSE else "", _end)


func _help() -> void:
	if _level.gun and _level.gun.loaded + _level.gun.spare < _level.gun.big_takes():
		_level.gun.add(HELPS)
		_level.talk(["The storekeeper: \"Catch! That was the last one I had!\""])


# ---------------------------------------------------------------- the end

## Whoever gives it to her: all of them see it.
func _end() -> void:
	_level.all_get_up()
	stage = Stage.QUIET
	player.wounds.deadly = false
	player.items.erase(Cure.DOSES)
	Sounds.on(player, "blade_clink", -8.0)
	var her := _level.nicole
	Music.hush()
	player.frozen = true
	player.hud.show_working(true)
	var friend := _level.someone("Friend")
	friend.stand_up(her)
	_look_at(her)
	await _level.talk(["Nicole's friend: \"Nicole. It is me.\"", "Nicole's friend: \"We were on your sofa. You told me about the sea. Do you remember?\"", "She hears it."])
	var at := her.global_position
	var to := whose().global_position - at
	var facing := atan2(-to.x, -to.z)
	await her.break_open(StormEffects.it)
	_make_her(at, facing)
	_look_at(_level.someone(HER))
	await pause(1.6)
	await _level.talk(["Nicole: \"It rang. I only wanted to see who it was.\"", "Nicole's friend: \"I know. Come. I have got you.\""])
	if is_inside_tree():
		SharedWorld.agree(self, "it_is_over")


func it_is_over() -> void:
	_look_at(null)
	player.hud.show_working(false)
	player.frozen = false
	stage = Stage.OVER
	(_level.part("Ride") as Ride).begin()


## As she was before: only a woman, on the floor of a church.
func _make_her(at: Vector3, facing: float) -> void:
	_level.person("nicole_before", HER, at, facing)


var _watches: Node3D


## His head goes along with her.
func _look_at(what: Node3D) -> void:
	_watches = what


func _process(delta: float) -> void:
	if _watches == null or not is_instance_valid(_watches):
		return
	var to := _watches.global_position + Vector3.UP * 1.5 - player.head.global_position
	player.rotation.y = lerp_angle(player.rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-2.5 * delta))
	player.head.rotation.x = lerp_angle(player.head.rotation.x, atan2(to.y, Vector2(to.x, to.z).length()), 1.0 - exp(-2.5 * delta))


# ---------------------------------------------------------------- what comes next

func next_step() -> GoalKeeper.Step:
	match stage:
		Stage.SHUT_IN:
			return GoalKeeper.Step.new("side", 25, "Bar the side door", "In the long wall on the left of the altar, at its end.", "Go to the candles at the altar. The small door is in the wall on the left side.")
		Stage.READY:
			return GoalKeeper.Step.new("bell", 26, "Ring the church bell (%d of %d)" % [pulls, NEEDS], "The rope hangs in the small room of the tower, beside the front doors.",
					"Whoever still lives comes when it rings. The others come too: be ready.")
		Stage.HOLD:
			return GoalKeeper.Step.new("hold", 27, "Hold out until all have come (%d of %d)" % [is_in.size(), COMING.size()], "Fight in the middle, between the pews. They come through the front doors.").at_once()
		Stage.SHUTS:
			return GoalKeeper.Step.new("shut", 27, "Bar the front doors", "From inside. Nobody may stand in the doorway.").at_once()
		Stage.BARRED:
			return GoalKeeper.Step.new("barred", 27, "Finish those that are inside", "Two more hits, and it is quiet.").at_once()
		Stage.DOSE:
			return GoalKeeper.Step.new("last_dose", 29, "Give Nicole the last dose", "She kneels, and does not get up. Go close to her.").at_once()
		Stage.NICOLE:
			return GoalKeeper.Step.new("her", 29, "Ring the bell, then hit her with the big shot (%d of %d)" % [cracks, NEEDS], "The rope is in the tower room. Pull it when she is near: she stands still for six seconds. Then SCOPE, and hold FIRE. Run round the pews until you can pull again.").at_once()
	return null


## The fight itself is not saved: he starts at the rope again.
func save_state() -> Dictionary:
	return {"stage": stage if stage <= Stage.READY or stage == Stage.OVER else Stage.READY if stage < Stage.SICK else Stage.SICK, "side": side_barred}


func load_state(state: Dictionary) -> void:
	stage = int(state.stage) as Stage
	side_barred = state.side


func after_resume() -> void:
	_show_bars()
	if stage >= Stage.SICK:
		for one: Array in COMING:
			var who := _level.someone(one[0])
			who.seat = Transform3D(Basis(Vector3.UP, PI / 2.0), one[3])
			who.sit_down(true)
	if stage == Stage.OVER:
		_make_her(Vector3(-38.0, 0.02, -23.0), -PI / 2.0)
		return
	if stage == Stage.SICK:
		_beam.visible = true
		_wait_and_begin()
	if stage != Stage.BEFORE:
		var door := _level.door("Church")
		if door.is_open:
			door.shut(0.0)
		door.holds_them = true
		door.opens_by_hand = false
		door.locked_message = "Not now. She is out there."
		_level.doorbell.is_silent = true


func _wait_and_begin() -> void:
	await pause(3.0)
	if is_inside_tree() and stage == Stage.SICK:
		SharedWorld.agree(self, "start_sick")
