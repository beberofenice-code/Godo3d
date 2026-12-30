class_name Nest
extends TownPart
## Missions 14 and 15. A black trail leads from the window of the health center to the nest behind the pond. Three knots feed
## it: in the light of his lamp they shut, and as long as one is open more of them come. Then he frees the nurse. What holds
## her can only be cut while the light is on it. She walks back behind him, and sits down when one of them is near.

const ORDERS := ["begin_knots", "shut_one", "all_shut", "cut_one", "go_in"]
const AT := Vector3(0.0, 0.0, -39.5)
const SCISSORS := "scissors"
const TRAIL := preload("res://assets/bagakay/trail.gdshader")
const WAY: PackedVector3Array = [Vector3(28.3, 0, 23.4), Vector3(26.6, 0, 22.4), Vector3(25.6, 0, 17), Vector3(24.8, 0, 9), Vector3(25.2, 0, 1), Vector3(24.7, 0, -7), Vector3(22.4, 0, -14), Vector3(20.2, 0, -20.4), Vector3(17, 0, -21.6), Vector3(13.7, 0, -23.6),
	Vector3(13.3, 0, -29.2), Vector3(14.2, 0, -32), Vector3(14.1, 0, -36.6), Vector3(11, 0, -38.2), Vector3(5, 0, -38), Vector3(1.0, 0, -38.7)]
const HIGH := 0.034
const WIDE := 0.8
## The knots, seen from the nest.
const KNOTS: Array[Vector3] = [Vector3(-2.7, 1.35, -0.55), Vector3(2.7, 1.35, -0.55), Vector3(0.0, 3.15, -0.60)]
## The light has to stay on one of them so long, in s. Away from it, it opens again, slower.
const TAKES := 2.6
const OPENS := 0.35
const REACH := 8.5
const HITS := 0.15
## Here it begins.
const NEAR := 8.5
const IN_ALL := 7
const AT_ONCE := 3
const EVERY := 5.0
const FROM: Array[Vector3] = [Vector3(-14.6, 0, -38.3), Vector3(14.6, 0, -38.3), Vector3(-14.4, 0, -31), Vector3(14.4, 0, -30.4), Vector3(-9, 0, -30.2)]
## What holds her, from below: height, and how it is turned.
const STRANDS := [[0.62, 0.10], [0.92, -0.14], [1.16, 0.06], [1.40, -0.20], [1.62, 0.16]]
const SOFT_AFTER := 1.1
const HARD_AGAIN := 0.3
const CUT_FROM := 2.8
const CUT_HITS := 0.10
const SHE_HANGS := 0.30
const FREE_AT := Vector3(0.0, 0.02, -37.9)
## On the way back: how far she walks until they come, and how many each time.
const SURPRISES := [[20.0, 2], [48.0, 2]]
const AFRAID := 8.5
const CALLS_FROM := 15.0
const HOME := Vector3(31.95, 0, 29.2)
const HOME_NEAR := 7.0
const INTO: PackedVector3Array = [Vector3(31.95, 0.02, 29.2), Vector3(31.95, 0.02, 26.9), Vector3(33.3, 0.02, 25.83), Vector3(35.0, 0.02, 25.83), Vector3(36.0, 0.02, 24.6)]

enum Stage { BEFORE, TRAIL, KNOTS, HELD, BACK, HOME, DONE }

var stage := Stage.BEFORE
var nurse: Survivor
## 0: open, 1: shut for good.
var shut: Array[float] = [0.0, 0.0, 0.0]
## 0: hard, 1: gray, and to be cut. -1: gone.
var soft: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var has_told := false
var walked := 0.0

var _look := Node3D.new()
var _trail := MeshInstance3D.new()
var _knots: Array[MeshInstance3D] = []
var _knot_paint: Array[StandardMaterial3D] = []
var _strands: Array[MeshInstance3D] = []
var _strand_paint: Array[StandardMaterial3D] = []
var _dropped: Array[Node3D] = []
var _scissors: Pickup
var _solid := CollisionShape3D.new()
var _sent := 0
var _until_next := 0.0
var _until_hiss := 0.0
var _surprised := 0
var _until_she_calls := 0.0
var _was := Vector3.ZERO
var _time := 0.0
var _is_shown := false


func lay_out() -> void:
	for i in IN_ALL:
		guest("Nest%d" % (i + 1), Vector3(-34 + i, 0, 41), 0.0, [Vector3(8, 0, -38.2)], false)
	add_child(_look)
	_look.position = AT
	var body := _black("nest", Vector3.ZERO, 0.0)
	body.visibility_range_end = 60.0
	for i in KNOTS.size():
		var knot := _black("knot", KNOTS[i], 0.0)
		_knots.append(knot)
		_knot_paint.append(knot.material_override)
	for one: Array in STRANDS:
		var strand := _black("strand", Vector3(0, one[0], 0.12), one[1])
		_strands.append(strand)
		_strand_paint.append(strand.material_override)
	var block := StaticBody3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3.0, 2.4, 1.1)
	_solid.shape = box
	_solid.position = Vector3(0, 1.2, -0.45)
	_solid.disabled = true
	block.add_child(_solid)
	_look.add_child(block)
	_draw_trail()
	for i in 3:
		_dropped.append(_level.show_thing("bandage", [Vector3(25.1, 0.02, 12.4), Vector3(21.2, 0.02, -17.6), Vector3(13.8, 0.02, -30.6)][i], 70.0 * i))
	_scissors = _level.thing(Pickup.new(), "scissors", Vector3(1.7, 0.03, -37.5), 35.0, Vector3(0.6, 0.25, 0.6), "Scissors") as Pickup
	_scissors.item = SCISSORS
	_scissors.prompt = "Take the scissors"
	_scissors.taken_message = "The nurse's scissors. She had tried to cut herself free."
	nurse = _level.person("nurse", "Nurse", AT + Vector3(0, SHE_HANGS, 0.05), PI)
	nurse.ask = func() -> String: return "Talk to the nurse" if stage >= Stage.HOME and nurse.state == Survivor.State.STANDS else ""
	nurse.does = _tell
	nurse.be_gone()
	spot(AT + Vector3(0, 1.25, 0.25), Vector3(1.7, 2.1, 0.9), "Strands", _ask_strand, _cut).alone = true
	_show(false)


## Wet and black. The light of his lamp slides over it.
func _black(model: String, at: Vector3, turn: float) -> MeshInstance3D:
	var one := MeshInstance3D.new()
	one.mesh = load("res://assets/bagakay/%s.res" % model)
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.42
	paint.metallic_specular = 0.32
	paint.emission_enabled = true
	paint.emission = Color(0.10, 0.07, 0.16)
	paint.emission_energy_multiplier = 0.25
	one.material_override = paint
	one.layers = LooseThings.LAYER
	one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	one.visibility_range_end = 40.0
	one.position = at
	one.rotation.z = turn
	_look.add_child(one)
	return one


func _draw_trail() -> void:
	var curve := Curve3D.new()
	for i in WAY.size():
		var along := (WAY[mini(i + 1, WAY.size() - 1)] - WAY[maxi(i - 1, 0)]) / 6.0
		curve.add_point(WAY[i], -along, along)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var long := curve.get_baked_length()
	var many := int(long / 0.6)
	for i in many + 1:
		var at := long * i / many
		var here := curve.sample_baked(at)
		var ahead := curve.sample_baked(minf(at + 0.3, long)) - curve.sample_baked(maxf(at - 0.3, 0.0))
		var side := ahead.normalized().cross(Vector3.UP) * WIDE * (0.5 + 0.12 * sin(at * 1.9))
		for s: float in [-1.0, 1.0]:
			tool.set_normal(Vector3.UP)
			tool.set_uv(Vector2(at, 0.5 + 0.5 * s))
			tool.add_vertex(here + side * s + Vector3.UP * HIGH)
	_trail.mesh = tool.commit()
	var paint := ShaderMaterial.new()
	paint.shader = TRAIL
	paint.render_priority = 2
	_trail.material_override = paint
	_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_trail)


func _show(on: bool) -> void:
	_is_shown = on
	_look.visible = on
	_solid.disabled = not on
	_trail.visible = on
	for one in _dropped:
		one.visible = on
	if is_instance_valid(_scissors):
		_scissors.visible = on
		_scissors.collision_layer = LooseThings.REACH_LAYER if on else 0


func _health() -> HealthCenter:
	return _level.part("Health")


## Up there, and not to be spoken to.
func _hang() -> void:
	nurse.hang()
	nurse.global_position = AT + Vector3(0, SHE_HANGS, 0.05)
	nurse.rotation.y = PI


func is_fighting() -> bool:
	return stage == Stage.KNOTS or stage == Stage.BACK and not alive().is_empty()


func _physics_process(delta: float) -> void:
	_time += delta
	if stage == Stage.BEFORE and _health().has_left:
		stage = Stage.TRAIL
		_show(true)
		_hang()
	if stage in [Stage.TRAIL, Stage.KNOTS, Stage.HELD]:
		_breathe()
	if is_held_up():
		return
	even_out(delta)
	match stage:
		Stage.TRAIL:
			if _level.any_in(func(at: Vector3) -> bool: return at.z < -30.5 and at.distance_to(AT) < NEAR):
				SharedWorld.agree(self, "begin_knots")
		Stage.KNOTS:
			_shut_them(delta)
		Stage.HELD:
			_soften(delta)
		Stage.BACK:
			_lead(delta)


## Only while he may be near.
func _breathe() -> void:
	if player.global_position.distance_to(AT) > 45.0:
		return
	for i in _knots.size():
		var open := 1.0 - shut[i]
		_knots[i].scale = Vector3.ONE * (0.30 + open * (0.70 + 0.09 * sin(_time * 3.1 + i * 2.0)))
		_knot_paint[i].emission = Color(0.42, 0.26, 0.85).lerp(Color(1.0, 0.55, 0.25), shut[i]) if shut[i] < 1.0 else Color(0.06, 0.05, 0.07)
		_knot_paint[i].emission_energy_multiplier = 0.20 + 0.14 * sin(_time * 3.1 + i * 2.0) + 0.9 * shut[i] * open


# ---------------------------------------------------------------- 14, the knots
func even() -> Array:
	return [shut, soft, nurse.global_position, Bagakay.id_of(_goes_with) if _goes_with else 0]


func be_even(how: Array) -> void:
	for i in shut.size():
		if shut[i] < 1.0:
			shut[i] = minf(0.99, how[0][i])
	for i in soft.size():
		if soft[i] >= 0.0 and how[1][i] >= 0.0:
			soft[i] = how[1][i]
	if stage != Stage.BACK or nurse.state != Survivor.State.FOLLOWS:
		return
	if _goes_with == null or Bagakay.id_of(_goes_with) != how[3]:
		_walk_behind(_level.whom(how[3]))
	if nurse.global_position.distance_to(how[2]) > 1.2:
		nurse.global_position = how[2]


func begin_knots() -> void:
	stage = Stage.KNOTS
	_sent = 0
	_until_next = 1.2
	Sounds.at(self, "growth", AT + Vector3.UP * 2.0, 3.0, 50.0)
	_level.talk(["The nurse: \"The knots! They feed it! Hold your light on them!\""])


func open_knots() -> int:
	return shut.filter(func(how: float) -> bool: return how < 1.0).size()


func _hiss(at: Vector3, delta: float) -> void:
	_until_hiss -= delta
	if _until_hiss <= 0.0:
		_until_hiss = 1.3
		Sounds.at(self, "hair_burns", at, -4.0, 22.0)


func _shut_them(delta: float) -> void:
	for i in KNOTS.size():
		if shut[i] >= 1.0:
			continue
		var at := AT + KNOTS[i]
		var on_it := _level.is_lit(at, REACH, HITS)
		shut[i] = clampf(shut[i] + (delta / TAKES if on_it else -delta / TAKES * OPENS), 0.0, 1.0 if SharedWorld.leads() else 0.99)
		if on_it:
			_hiss(at, delta)
		if shut[i] >= 1.0:
			SharedWorld.order(self, "shut_one", [i])
	call_all(delta)
	if not SharedWorld.leads():
		return
	_until_next -= delta
	if open_knots() > 0 and _until_next <= 0.0 and _sent < IN_ALL and alive().size() < AT_ONCE:
		_until_next = EVERY
		send(guests[_sent], FROM)
		_sent += 1
	if open_knots() == 0 and alive().is_empty():
		SharedWorld.order(self, "all_shut")


func shut_one(i: int) -> void:
	shut[i] = 1.0
	var at := AT + KNOTS[i]
	Sounds.at(self, "veins_slither", at, 3.0, 40.0)
	LooseThings.it.burst(at, false)
	Settings.buzz(60)
	_level.talk(["That knot is shut. %s" % ("Two are left." if open_knots() == 2 else "One is left." if open_knots() == 1 else "It was the last one.")])


func all_shut() -> void:
	stage = Stage.HELD
	_level.talk(["The nurse: \"Get me out of this. Please. My scissors, they fell down there.\""])
	_level.checkpoint("the nest")


# ---------------------------------------------------------------- 15, what holds her
func left() -> int:
	return soft.filter(func(how: float) -> bool: return how >= 0.0).size()


## Which strand he looks at, or -1.
func _looked_at(who: Node3D = player) -> int:
	var best := -1
	var least := CUT_HITS
	var eye := Bagakay.eye_of(who)
	for i in soft.size():
		if soft[i] < 0.0:
			continue
		var to := AT + _strands[i].position + Vector3(0, -0.04, 0.2) - eye
		var off := _level.looks_from(who).angle_to(to)
		if to.length() < CUT_FROM and off < least:
			least = off
			best = i
	return best


func _soften(delta: float) -> void:
	var held: Array[int] = []
	for who in _level.standing():
		if _level.has_lamp_on(who):
			held.append(_looked_at(who))
	for i in soft.size():
		if soft[i] < 0.0:
			continue
		var on_it := i in held
		soft[i] = clampf(soft[i] + (delta / SOFT_AFTER if on_it else -delta * HARD_AGAIN), 0.0, 1.0)
		if on_it and soft[i] < 1.0:
			_hiss(AT + _strands[i].position, delta)
		_strand_paint[i].emission = Color(0.10, 0.07, 0.16).lerp(Color(0.62, 0.58, 0.56), soft[i])
		_strand_paint[i].emission_energy_multiplier = 0.25 + 0.55 * soft[i]


func _ask_strand() -> String:
	if stage != Stage.HELD:
		return ""
	if not player.items.has(SCISSORS):
		return "It is too tough for bare hands"
	var here := _looked_at()
	if here < 0:
		return "Look at one strand"
	return "Cut the strand" if soft[here] >= 0.95 else "Hold the light on it"


func _cut() -> void:
	var here := _looked_at()
	if stage != Stage.HELD or here < 0 or not player.items.has(SCISSORS):
		return
	if soft[here] < 0.95:
		player.hud.show_message("In the dark it is as hard as wire." if not player.flashlight.visible else "Not yet. It must turn gray first.")
		return
	SharedWorld.order(self, "cut_one", [here, Bagakay.id_of(player)])


func cut_one(here: int, who: int) -> void:
	if stage != Stage.HELD or soft[here] < 0.0:
		return
	soft[here] = -1.0
	_strands[here].visible = false
	Sounds.at(self, "chain_cut", AT + Vector3.UP * 1.3, -4.0, 20.0)
	LooseThings.it.burst(AT + _strands[here].position + Vector3(0, 0, 0.2), false)
	Settings.buzz(35)
	if left() == 0:
		_free(_level.whom(who))


func _free(who: Node3D) -> void:
	stage = Stage.BACK
	walked = 0.0
	_surprised = 0
	Sounds.at(self, "cloth", FREE_AT, 0.0)
	_set_free(who)
	_level.talk(["The nurse: \"I counted the drops, to stay awake. Nobody comes out of there. And you came.\"",
		"The nurse: \"Take me back to my health center. I walk behind you. If they come, I sit down, and you shoot.\""])
	_level.checkpoint("the nest")


## Whom she walks behind.
var _goes_with: Node3D


func _walk_behind(who: Node3D) -> void:
	_goes_with = who
	nurse.follow(who)


func _set_free(who: Node3D) -> void:
	for one in _strands:
		one.visible = false
	nurse.global_position = FREE_AT
	_walk_behind(who)
	_was = FREE_AT


# ---------------------------------------------------------------- the way back
func _lead(delta: float) -> void:
	call_all(delta)
	var is_afraid := alive().any(func(one: Infected) -> bool: return not one.drinks and one.global_position.distance_to(nurse.global_position) < AFRAID)
	nurse.is_afraid = is_afraid
	walked += _was.distance_to(nurse.global_position)
	_was = nurse.global_position
	if SharedWorld.leads() and (not is_instance_valid(_goes_with) or _goes_with not in _level.standing()):
		_walk_behind(_level.nearest(nurse.global_position))
	if not is_instance_valid(_goes_with):
		return
	if _surprised < SURPRISES.size() and walked > SURPRISES[_surprised][0]:
		_surprise(SURPRISES[_surprised][1])
		_surprised += 1
	_until_she_calls -= delta
	if _until_she_calls <= 0.0 and player.hud.is_silent():
		if is_afraid:
			_until_she_calls = 12.0
			_level.talk(["The nurse: \"There! They are coming!\""])
		elif nurse.global_position.distance_to(_goes_with.global_position) > CALLS_FROM:
			_until_she_calls = 9.0
			_level.talk(["The nurse: \"Wait for me!\""])
	if alive().is_empty() and nurse.global_position.distance_to(HOME) < HOME_NEAR and _goes_with.global_position.distance_to(HOME) < HOME_NEAR + 3.0:
		SharedWorld.agree(self, "go_in")


func _surprise(many: int) -> void:
	if not SharedWorld.leads():
		return
	var from := _level.corners(Bagakay.CORNERS, 11.0)
	for one in guests:
		if many == 0:
			return
		if one.dead and one.is_physics_processing():
			continue
		if one.dead or one.away:
			send(one, from)
			many -= 1


func go_in() -> void:
	if stage != Stage.BACK:
		return
	stage = Stage.HOME
	var door := _level.door("Health")
	if not door.is_open:
		door.open()
	_level.door("Lab").open()
	var way := NavigationServer3D.map_get_path(get_world_3d().navigation_map, nurse.global_position, INTO[0], true)
	way.append_array(INTO)
	nurse.go_along(way, player)
	_level.talk(["The nurse: \"My door. My lamp. Come in, and shut it behind you.\""])
	_level.checkpoint("the health center")


func _tell() -> void:
	if has_told:
		(_level.part("Vaccine") as Vaccine).at_the_table()
		return
	has_told = true
	stage = Stage.DONE
	_level.talk(["The nurse: \"You have read my page? Then you know. The light drives it down, but it always climbs again.\"",
		"The nurse: \"A vaccine teaches the blood to do it alone. I have made one, for a dog. It lived.\"",
		"The nurse: \"I need something cold, a splinter of the black, and blood of somebody who sat beside her and stayed well.\"",
		"Harry: \"Nicole's friend. They sat on one sofa that night.\"",
		"The nurse: \"Something cold first. Two bottles in the ice box before the store, frozen, in my tin. They must not thaw.\""])
	(_level.part("Vaccine") as Vaccine).begin()


## For the last time: scripts/bagakay/cure.gd rings, and scripts/bagakay/park.gd goes on.
var has_rung := false


func next_step() -> GoalKeeper.Step:
	match stage:
		Stage.TRAIL:
			return GoalKeeper.Step.new("trail", 14, "Follow the black trail", "It begins under the broken window of the health center, on the East Street, and goes north.",
					"It leads into the park, round the pond, to the wall behind it.")
		Stage.KNOTS:
			if open_knots() == 0:
				return GoalKeeper.Step.new("knots", 14, "Break those who are left", "Nobody follows them now.").at_once()
			return GoalKeeper.Step.new("knots", 14, "Shut the knots with your light (%d of %d)" % [KNOTS.size() - open_knots(), KNOTS.size()], "Turn on the flashlight and look at one of the three that glow, until it shuts. More will come as long as one is open.").at_once()
		Stage.HELD:
			if not player.items.has(SCISSORS):
				return GoalKeeper.Step.new("scissors", 15, "Pick up the nurse's scissors", "They lie on the ground before the nest.")
			return GoalKeeper.Step.new("strands", 15, "Cut the nurse free (%d of %d)" % [STRANDS.size() - left(), STRANDS.size()], "Stand close. Hold the light on a strand until it turns gray, then cut it.")
		Stage.BACK:
			return GoalKeeper.Step.new("lead", 15, "Bring the nurse back", "To the health center on the south street. She follows you, and waits when they are near.")
		Stage.HOME:
			return GoalKeeper.Step.new("nurse", 15, "Talk to the nurse", "In the room behind the front one.")
	return null


func save_state() -> Dictionary:
	var its := stage
	if its == Stage.KNOTS:
		its = Stage.TRAIL
	return {"stage": its, "soft": soft if its >= Stage.HELD else [0.0, 0.0, 0.0, 0.0, 0.0], "told": has_told, "rung": has_rung, "walked": walked, "surprised": _surprised}


func load_state(state: Dictionary) -> void:
	stage = int(state.stage) as Stage
	soft.assign(state.soft)
	has_told = state.told
	has_rung = state.rung
	walked = state.walked
	_surprised = int(state.surprised)


func after_resume() -> void:
	# A save from before there was a nest.
	if (_level.part("Park") as ParkChase).stage == ParkChase.Stage.DONE:
		stage = Stage.DONE
		has_told = true
		has_rung = true
	if stage == Stage.BEFORE:
		return
	_show(true)
	if stage >= Stage.HELD:
		shut.fill(1.0)
		_breathe_once()
	if stage <= Stage.HELD:
		_hang()
		for i in soft.size():
			_strands[i].visible = soft[i] >= 0.0
		return
	if stage == Stage.BACK:
		_set_free(player)
		if player.global_position.distance_to(FREE_AT) > 6.0:
			nurse.global_position = player.global_position
			_was = nurse.global_position
		return
	for one in _strands:
		one.visible = false
	if nurse.state != Survivor.State.SAFE:
		nurse.stay_at(INTO[-1], player)


func _breathe_once() -> void:
	for i in _knots.size():
		_knots[i].scale = Vector3.ONE * 0.30
		_knot_paint[i].emission = Color(0.06, 0.05, 0.07)
