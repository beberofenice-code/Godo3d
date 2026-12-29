class_name Mother
extends Hunter
## Dr. Clara, as she is: Fiona, the last fight but one of Craben, sheet 06_dr_clara. Her hair carries her on four braids, with
## scissors in them. A braid that has struck sticks in the floor, and only then can he cut it: her hair closes round every
## other blow. Without braids she hangs under the ceiling in the dark. In the end she stands before him with the empty
## blanket. scripts/craben/sealed_room.gd says when.

## In co-op she goes for whoever is nearest, and is on that phone. It tells the others each thing that she begins to do, and
## every phone sees for itself whether that hits its own player.
const ORDERS := ["cut_off"]

signal braid_cut(left: int)
signal laughed

enum Part { WAITS, BRAIDS, CEILING, BLANKET, RESTS }

const NOT_THAT := "She screams. That is not what she wants."
const HAIR := Color("241c28")
const KNOTS := 17
const BRAID_LIFE := 12.0
## Where the tips stand round her, and where they leave her back.
const FEET: Array[Vector3] = [Vector3(1.35, 0, -1.0), Vector3(-1.35, 0, -1.0), Vector3(1.25, 0, 1.15), Vector3(-1.25, 0, 1.15)]
const ROOTS: Array[Vector3] = [Vector3(0.10, 1.42, 0.14), Vector3(-0.10, 1.42, 0.14), Vector3(0.10, 1.20, 0.15), Vector3(-0.10, 1.20, 0.15)]
## So high she is, by the braids that are left.
const HIGH: Array[float] = [0.02, 0.24, 0.44, 0.62, 0.78]

const WALKS := 1.9
const FROM_FAR := 2.9
const WIND_UP := 0.95
const REACH := 3.7
const WIDE := 1.25
const STICKS := 4.4
const STICKS_AFTER_HIT := 2.4
const RESTS_FOR := 0.7

const CEILING_SPEED := 4.2
const EVERY := 4.2
const TELLS := 0.95
const DROP_WIDE := 1.25
const LIES := 1.0

const RUSH := 4.3
const STOPS_AT := 1.55
const HOLDS_OUT := 5.5

## Where she may be, in the room under the lockers.
const ROOM := Rect2(-28.7, -8.9, 7.4, 6.6)

var part := Part.WAITS
var braids_left := 4
## She holds the blanket out to him.
var is_offering := false
## Where she will come down.
var target := Vector3.ZERO
var is_dropping := false

var _life: Array[float] = [BRAID_LIFE, BRAID_LIFE, BRAID_LIFE, BRAID_LIFE]
var _cut: Array[bool] = [false, false, false, false]
var _lies_since: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _tips: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _step_to: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _step_for: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _fallen: Array[PackedVector3Array] = [[], [], [], []]
var _at := 0.0
var _does := ""
var _high := 0.78
var _strikes := -1
var _sticks := -1
var _hit := false
var _told := 0.0
var _flinch := 0.0
var _hair := MultiMeshInstance3D.new()
var _blades := MultiMeshInstance3D.new()
var _light := OmniLight3D.new()
var _hums := AudioStreamPlayer3D.new()
var _shadow := MeshInstance3D.new()


func _init() -> void:
	name = "Mother"
	enough = 1000.0
	heals = 0.0
	cry = preload("res://assets/characters/mother/sounds/hurt.wav")


func _ready() -> void:
	super()
	_animations.get_animation("Sit").loop_mode = Animation.LOOP_LINEAR
	var knot := SphereMesh.new()
	knot.radius = 0.5
	knot.height = 1.0
	knot.radial_segments = 7
	knot.rings = 4
	var dark := StandardMaterial3D.new()
	dark.albedo_color = HAIR
	dark.roughness = 0.62
	dark.metallic_specular = 0.35
	dark.emission_enabled = true
	dark.emission = HAIR * 0.10
	knot.material = dark
	_hair.multimesh = _many(knot, FEET.size() * KNOTS)
	var blade := PrismMesh.new()
	blade.size = Vector3(0.075, 0.44, 0.018)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("aab4ba")
	steel.metallic = 0.7
	steel.roughness = 0.25
	steel.emission_enabled = true
	steel.emission = Color("2a3034")
	blade.material = steel
	_blades.multimesh = _many(blade, FEET.size() * 2)
	for one: MultiMeshInstance3D in [_hair, _blades]:
		one.top_level = true
		one.layers = 4
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		one.custom_aabb = AABB(Vector3(-40, -6, -20), Vector3(40, 6, 30))
		add_child(one)
		one.global_transform = Transform3D.IDENTITY
	_light.light_color = Color(0.72, 0.84, 1.0)
	_light.light_energy = 0.7
	_light.omni_range = 4.2
	_light.position = Vector3(0, 2.3, -1.1)
	_light.shadow_enabled = false
	add_child(_light)
	_hums.stream = preload("res://assets/characters/mother/sounds/hums.wav")
	_hums.bus = &"SFX"
	_hums.unit_size = 5.0
	_hums.max_distance = 26.0
	_hums.position.y = 1.7
	add_child(_hums)
	# Where she comes down, before she does.
	var disc := QuadMesh.new()
	disc.size = Vector2.ONE * DROP_WIDE * 2.6
	disc.orientation = PlaneMesh.FACE_Y
	_shadow.mesh = disc
	var shade := ShaderMaterial.new()
	shade.shader = Shader.new()
	shade.shader.code = """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
uniform float near = 0.0;
void fragment() {
	float far = length(UV - 0.5) * 2.0;
	float ring = smoothstep(0.10, 0.0, abs(far - mix(1.0, 0.55, near)));
	ALBEDO = mix(vec3(0.02, 0.01, 0.03), vec3(0.76, 0.13, 0.17), ring);
	ALPHA = max(smoothstep(1.0, 0.2, far) * 0.75, ring * 0.7) * near * step(far, 1.0);
}
"""
	_shadow.material_override = shade
	_shadow.top_level = true
	_shadow.visible = false
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shadow)
	_show_away(true)


func _many(mesh: Mesh, count: int) -> MultiMesh:
	var all := MultiMesh.new()
	all.transform_format = MultiMesh.TRANSFORM_3D
	all.mesh = mesh
	all.instance_count = count
	return all


func show_body(on: bool) -> void:
	super(on)
	if is_node_ready() or _hair.is_inside_tree():
		_hair.visible = on
		_blades.visible = on
		_light.visible = on


func may_go() -> bool:
	return false


# ---------------------------------------------------------------- what the room tells her to do

func appear(at: Vector3, facing: float, what: Part) -> void:
	turn_up(at, facing)
	_start = global_transform
	for i in FEET.size():
		_tips[i] = global_transform * FEET[i]
	set_part(what)


func set_part(what: Part) -> void:
	part = what
	_at = 0.0
	_does = ""
	_strikes = -1
	_sticks = -1
	is_offering = false
	is_dropping = false
	_shadow.visible = false
	_animations.speed_scale = 1.0
	# From the ceiling she is in nobody's way, or he is caught between her and the wall.
	var solid := what in [Part.BRAIDS, Part.BLANKET]
	set_collision_layer_value(3, solid)
	set_collision_mask_value(2, solid)
	match what:
		Part.BRAIDS:
			_high = HIGH[braids_left]
			_play("Idle")
			_hums.play()
		Part.CEILING:
			braids_left = 0
			_play("Idle")
			_does = "climbs"
			_hums.stop()
		Part.BLANKET:
			braids_left = 0
			_high = HIGH[0]
			_hums.stop()
			_does = "waits"
		Part.RESTS:
			_high = 0.0
			_play("Sit")
			remove_from_group("threats")
			remove_from_group("hunters")
	if what in [Part.CEILING, Part.BLANKET, Part.RESTS]:
		for i in FEET.size():
			if not _cut[i]:
				_cut[i] = true
				_lies_since[i] = 9.0
				_fallen[i] = []


# ---------------------------------------------------------------- co-op

func shows() -> Array[String]:
	return ["does_now"]


## She begins something, here and on the other phones.
func _do(what: String, which := -1, there := Vector3.ZERO) -> void:
	does_now(what, which, there)
	SharedHunters.act(self, "does_now", [what, which, there])


func does_now(what: String, which: int, there: Vector3) -> void:
	_does = what
	_at = 0.0
	var him := player.global_position
	match what:
		"":
			_sticks = -1
		"winds":
			_hit = false
			_strikes = which
			_play("Laugh")
			Sounds.at(self, "mother_scissors", Vector3.UP * 1.6, 2.0, 40.0)
		"sticks":
			_sticks = which
			_strikes = -1
			_tips[which] = there
			_hit = _flat_distance(him) < REACH and _angle_to(him) < WIDE and not player.is_away() and not player.crouched
			if _hit:
				player.throw_down(global_position)
			Sounds.at(self, "blade_clink", to_local(there), 4.0, 40.0)
			Puffs.burst(get_parent(), there + Vector3.UP * 0.1, Bricks.DUST, 8, 0.5, 0.8, 1.4)
			player.jolt(Vector3(0.03, 0.0, 0.02))
			_play("Idle")
		"tells":
			is_dropping = true
			target = there
			Sounds.at(self, "mother_laugh", Vector3.UP * 2.4, 0.0, 40.0)
			_shadow.global_position = target + Vector3.UP * 0.03
			_shadow.visible = true
		"lies":
			is_dropping = false
			_high = 0.02
			($Model as Node3D).position.y = 0.1
			Sounds.at(self, "mother_drops", Vector3.UP * 0.3, 4.0, 45.0)
			Puffs.burst(get_parent(), target + Vector3.UP * 0.1, Bricks.DUST, 16, 0.9, 1.1, 2.0)
			player.jolt(Vector3(0.05, 0.0, 0.03))
			if Vector2(him.x - target.x, him.z - target.z).length() < DROP_WIDE and not player.is_away():
				player.throw_down(global_position)
		"runs":
			_play("Laugh")
			Sounds.at(self, "mother_laugh", Vector3.UP * 1.6, 3.0, 45.0)
			laughed.emit()
		"offers":
			_play("Show")
			Sounds.at(self, "mother_cries", Vector3.UP * 1.6, 0.0, 30.0)
		"back":
			_play("Idle")
	is_offering = what == "offers"


func lets_go(_far: float) -> bool:
	return false


func hand_over() -> Dictionary:
	return super().merged({"life": _life})


func take_over(from: Dictionary) -> void:
	puppet = false
	if from.has("life"):
		_life.assign(from.life)


## A friend is nearer to her: then she is on his phone from now on.
func _goes_over() -> bool:
	if not Network.in_match():
		return false
	var least := INF if player.is_down() else _flat_distance(player.global_position) - 0.5
	var to: Teammate = null
	for mate in Team.others():
		var far := _flat_distance(mate.global_position)
		if not mate.is_down() and not mate.is_out() and far < least:
			least = far
			to = mate
	if to:
		SharedHunters.it.pass_to(self, to.peer)
	return to != null


func _play(title: String) -> void:
	_animations.play(title, 0.3)


## The floor under her.
func _ground() -> float:
	return DOWN_THERE


const DOWN_THERE := -4.0


# ---------------------------------------------------------------- each frame

func _physics_process(delta: float) -> void:
	if away:
		return
	_told = maxf(0.0, _told - delta)
	_flinch = maxf(0.0, _flinch - delta)
	_at += delta
	state = State.HUNT if part != Part.RESTS else State.PATROL
	match part:
		Part.BRAIDS:
			_on_braids(delta)
		Part.CEILING:
			_on_ceiling(delta)
		Part.BLANKET:
			_with_blanket(delta)
		Part.RESTS:
			global_position.y = move_toward(global_position.y, DOWN_THERE, delta * 1.5)
	var model: Node3D = $Model
	model.position.y = lerpf(model.position.y, _high, 1.0 - exp(-4.0 * delta))
	model.basis = Basis(Vector3.RIGHT, 0.35 * _flinch) * _stands
	if part == Part.CEILING and _does != "lies":
		model.basis = Basis(Vector3.RIGHT, 0.6) * model.basis
	_place_hair(delta)


func _go(to: Vector3, speed: float, delta: float) -> void:
	var way := (to - global_position) * Vector3(1, 0, 1)
	if way.length() > 0.02:
		global_position += way.limit_length(speed * delta)
	global_position.x = clampf(global_position.x, ROOM.position.x, ROOM.end.x)
	global_position.z = clampf(global_position.z, ROOM.position.y, ROOM.end.y)


func _on_braids(delta: float) -> void:
	var him := player.global_position
	var far := _flat_distance(him)
	global_position.y = DOWN_THERE
	match _does:
		"":
			if puppet or _at > 0.4 and _goes_over():
				return
			_turn_to(him, delta)
			if player.is_away():
				return
			if far > 1.9:
				_go(him, WALKS * (1.0 + 0.12 * (4 - braids_left)), delta)
			if far < FROM_FAR and _at > RESTS_FOR and not player.is_floored():
				_do("winds", _next_braid())
		"winds":
			if puppet:
				return
			_turn_to(him, delta)
			if _at >= WIND_UP:
				var way := (him - global_position) * Vector3(1, 0, 1)
				way = way.normalized() * clampf(way.length(), 1.4, REACH - 0.4)
				_do("sticks", _strikes, Vector3(global_position.x + way.x, DOWN_THERE, global_position.z + way.z))
		"sticks":
			if not puppet and _at > (STICKS_AFTER_HIT if _hit else STICKS):
				_do("")


## The braid on his side, so that he sees it come.
func _next_braid() -> int:
	var best := -1
	var least := INF
	for i in FEET.size():
		if not _cut[i]:
			var far := (global_transform * FEET[i]).distance_to(player.global_position)
			if far < least:
				least = far
				best = i
	return best


func _on_ceiling(delta: float) -> void:
	var him := player.global_position
	match _does:
		"climbs":
			_shadow.visible = false
			_high = 0.95
			if puppet or _at < 0.5 and _goes_over():
				return
			global_position.y = DOWN_THERE
			_go(him, CEILING_SPEED, delta)
			_turn_to(him, delta)
			if _at > EVERY - TELLS:
				_do("tells", -1, Vector3(clampf(him.x, ROOM.position.x, ROOM.end.x), DOWN_THERE, clampf(him.z, ROOM.position.y, ROOM.end.y)))
		"tells":
			if not puppet:
				_go(target, 6.0, delta)
			(_shadow.material_override as ShaderMaterial).set_shader_parameter("near", clampf(_at / TELLS, 0.0, 1.0))
			if _at > TELLS and not puppet:
				_do("lies")
		"lies":
			_shadow.visible = false
			if _at > LIES and not puppet:
				_do("climbs")


func _with_blanket(delta: float) -> void:
	var him := player.global_position
	var far := _flat_distance(him)
	if puppet:
		return
	global_position.y = DOWN_THERE
	_turn_to(him, delta)
	match _does:
		"waits":
			if _at < 2.0 and _goes_over():
				return
			if _at > 2.2 and not player.is_floored():
				_do("runs")
		"runs":
			_go(him, RUSH if far > STOPS_AT + 0.05 else 0.0, delta)
			if far <= STOPS_AT + 0.1:
				_do("offers")
		"offers":
			if far > 3.0:
				# He ran from her.
				_do("waits")
				_at = 1.0
			elif _at > HOLDS_OUT:
				_do("back")
		"back":
			var corner := Vector3(-25.0, DOWN_THERE, -2.6)
			_go(corner, 3.0, delta)
			if _flat_distance(corner) < 0.4 or _at > 3.0:
				_do("waits")


# ---------------------------------------------------------------- hurt

func can_be_hurt() -> bool:
	return not away and part in [Part.BRAIDS, Part.CEILING, Part.BLANKET]


## The braid that sticks in the floor, if one does: there he aims.
func middle() -> Vector3:
	if _sticks >= 0:
		return _along(_sticks, 0.84)
	return global_position + Vector3.UP * (1.35 + ($Model as Node3D).position.y)


func passes_by(from: Vector3, to: Vector3) -> float:
	if _sticks >= 0:
		var ends := Geometry3D.get_closest_points_between_segments(from, to, _along(_sticks, 0.35), _tips[_sticks])
		return ends[0].distance_to(ends[1])
	return super(from, to)


func hurt(much: float, from: Vector3) -> bool:
	if not can_be_hurt():
		return false
	if puppet and (part == Part.BLANKET or part == Part.BRAIDS and _sticks >= 0):
		if part == Part.BLANKET and _does in ["offers", "runs"]:
			if _flat_distance(player.global_position) < 3.4:
				player.throw_down(global_position)
			player.hud.show_message(NOT_THAT)
		SharedHunters.it.pass_on(self, "hurt", [much, from])
		_flinch = 0.5
		return true
	if part == Part.BLANKET:
		# She did not want that. She knocks him down and draws back.
		if _does in ["offers", "runs"]:
			_cry_player.play()
			if from.distance_to(player.global_position) < 0.6:
				if _flat_distance(player.global_position) < 3.4:
					player.throw_down(global_position)
				player.hud.show_message(NOT_THAT)
			_do("back")
		return true
	if part == Part.CEILING or _sticks < 0:
		if _told <= 0.0:
			_told = 6.0
			player.hud.show_message("In the dark nothing reaches her. Light the candles." if part == Part.CEILING else "Her hair closes round it. Wait until a braid sticks in the floor.")
		return false
	_life[_sticks] -= much / Difficulty.of("tough")
	_flinch = 0.5
	if _life[_sticks] > 0.0:
		return true
	_life[_sticks] = 0.1
	SharedWorld.order(self, "cut_off", [_sticks])
	return true


func cut_off(which: int) -> void:
	if _cut[which]:
		return
	_cry_player.play()
	var lies := PackedVector3Array()
	for k in KNOTS:
		var at := _along(which, 0.12 + 0.88 * k / (KNOTS - 1.0))
		lies.append(at)
	_fallen[which] = lies
	_cut[which] = true
	_lies_since[which] = 0.0
	braids_left -= 1
	_high = HIGH[braids_left]
	_does = ""
	_sticks = -1
	_strikes = -1
	_at = -0.8
	braid_cut.emit(braids_left)


func first_hit() -> String:
	return "The braid tears! Again, before she pulls it out."


# ---------------------------------------------------------------- her hair

func _root(which: int) -> Vector3:
	return $Model.global_transform * (ROOTS[which] * Vector3(-1, 1, -1))


## From her back up over an elbow and down to the floor: 0 to 1.
func _along(which: int, t: float) -> Vector3:
	var from := _root(which)
	var to := _tips[which]
	if which == _strikes:
		# Drawn back over her head.
		var lift := smoothstep(0.0, WIND_UP * 0.8, _at)
		to = to.lerp(global_position + Vector3.UP * 2.5 + global_basis * Vector3(0.7 if FEET[which].x > 0 else -0.7, 0, 0.5), lift)
	# Back and to the side first, so that they never hang before her.
	var side := global_basis.x * (0.75 if FEET[which].x > 0.0 else -0.75)
	var a := from + global_basis.z * 0.55 + side + Vector3.UP * 0.85
	var b := Vector3(to.x, from.y + 0.75, to.z) + side * 0.4
	var sway := 0.05 * sin(Time.get_ticks_msec() / 260.0 + which * 1.7 + t * 5.0) * sin(t * PI)
	return from.bezier_interpolate(a, b, to, t) + Vector3(sway, sway * 0.5, -sway)


func _place_hair(delta: float) -> void:
	for i in FEET.size():
		if not _cut[i]:
			_walk_tip(i, delta)
		_lies_since[i] += delta
		var before := Vector3.ZERO
		for k in KNOTS:
			var t := k / (KNOTS - 1.0)
			var at: Vector3
			var thick := lerpf(0.13, 0.075, t)
			if _cut[i]:
				if _fallen[i].is_empty():
					_hair.multimesh.set_instance_transform(i * KNOTS + k, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), global_position))
					continue
				# It falls and stays on the floor.
				at = _fallen[i][k]
				at.y = maxf(DOWN_THERE + 0.05, at.y - 4.5 * _lies_since[i] * _lies_since[i])
			else:
				at = _along(i, t)
			var way := at - before if k else at - _along(i, 0.05) if not _cut[i] else Vector3.UP
			if way.length() < 0.001:
				way = Vector3.UP
			var side := way.cross(Vector3(0.31, 0.22, 0.92)).normalized()
			var turned := Basis(side, way.normalized(), side.cross(way.normalized()))
			var twist := 1.0 + 0.16 * (k % 2)
			_hair.multimesh.set_instance_transform(i * KNOTS + k, Transform3D(turned * Basis.from_scale(Vector3(thick * twist, maxf(way.length() * 1.5, thick), thick * twist)), at - (way * 0.5 if k else Vector3.ZERO)))
			before = at
		var tip := before
		var points := Vector3.DOWN
		if i == _strikes:
			points = (player.global_position + Vector3.UP - tip).normalized()
		for s in 2:
			var spread := (0.30 if i == _strikes else 0.08) * (1 if s else -1)
			var turn := Basis(Quaternion(Vector3.UP, points)) if points != Vector3.DOWN else Basis(Vector3.RIGHT, PI)
			turn = turn * Basis(Vector3.BACK, spread)
			var gone: bool = _cut[i] and _fallen[i].is_empty()
			_blades.multimesh.set_instance_transform(i * 2 + s, Transform3D(turn * Basis.from_scale(Vector3.ONE * (0.0001 if gone else 1.0)), tip + turn * Vector3(0, 0.12, 0)))


## The feet that she has: each stays where it is until she is too far from it.
func _walk_tip(which: int, delta: float) -> void:
	if which == _sticks or which == _strikes:
		return
	var home := global_transform * FEET[which]
	home.y = DOWN_THERE
	if _step_for[which] > 0.0:
		_step_for[which] = maxf(0.0, _step_for[which] - delta)
		var t := 1.0 - _step_for[which] / 0.28
		_tips[which] = _tips[which].lerp(_step_to[which], t)
		_tips[which].y = DOWN_THERE + 0.35 * sin(t * PI)
		if _step_for[which] == 0.0:
			_tips[which].y = DOWN_THERE
			_steps.play()
	elif _tips[which].distance_to(home) > 0.75 and _step_for.count(0.0) >= 3:
		_step_to[which] = home + (home - _tips[which]).limit_length(0.35)
		_step_to[which].y = DOWN_THERE
		_step_for[which] = 0.28


func threat() -> float:
	return 0.0 if away or part == Part.RESTS else 1.0


func hear(_at_place: Vector3, _carries: float) -> void:
	pass
