class_name Dragger
extends Hunter
## A patient of Craben without legs, sheet 08_fighting: 0.7 m high and 2 m long. His eyes are stitched shut. He feels steps
## through the floor, and crawls under shelves where nobody else gets through. He takes Harry by the leg and pulls: then
## Harry can hardly move, until he hits him, or until it has cost him a wound. Who jumps in time is not caught.

signal died

const WALK := 0.8
const HUNT := 2.4
const FEELS := 9.0
## Somebody who stands still, or goes on tiptoe, he feels only this near, in m.
const FEELS_STILL := 2.6

## His hand closes between these, in s of the animation, and only this near, in m, and this far to the side.
const GRAB_START := 0.42
const GRAB_END := 0.60
const GRAB_REACH := 1.25
const GRAB_WIDE := 0.7
## Holding, this far from the leg, in m. Farther than TEARS he has lost it.
const ARM := 0.95
const TEARS := 1.7
## So long he pulls until it costs a wound, in s. After that he crawls back for so long, and none of them grabs again so soon.
const PULLS := 2.2
const DRAWS_BACK := 1.8
const GRACE := 3.0
const TUGS_EVERY := 0.45
const HOW := "It has your leg! Hit it. Or jump before the next one takes hold."

## His head is where it hurts him, and how near to it he has to look, in m.
const HEAD_WIDE := 0.22

## Under a shelf and out on the other side, in s, and so far from its middle he is out, in m.
const SLIPS := 0.75
const OUT := 0.86
## He goes under so near to the shelf, and stays so far from its ends, in m.
const AT_SHELF := 0.35
const OFF_ENDS := 0.35
const TURNS := 0.35

const RUNS_OUT := 4.0
const LIES := 1.1

static var _grabbed_at := -INF
static var _told := false

var dead := false
## Shelves that he crawls under, X and Z in m. The rooms with them have no walls between.
var shelves: Array[Rect2] = []

var _caught := false
var _has_him := false
var _pulls := 0.0
var _tug := 0.0
var _lurks := false
var _slides := false
var _draws_back := 0.0
var _glow: ShaderMaterial

@onready var _grab: AudioStreamPlayer3D = $Grab
@onready var _rasp: AudioStreamPlayer3D = $Rasp
@onready var _die_sound: AudioStreamPlayer3D = $Die
@onready var _puddle: MeshInstance3D = $Puddle


func _init() -> void:
	walk_speed = WALK
	search_speed = WALK * 1.4
	hunt_speed = HUNT
	walk_pace = WALK
	hunt_pace = HUNT
	hunts_above = 1.5
	grip = 8.0
	reach = 1.05
	comes_close = 0.85
	strike = "Grab"
	enough = 4.0
	heals = 0.0
	cry = preload("res://assets/characters/dragger/sounds/cry.wav")


func _ready() -> void:
	_glow = surface_materials[1].duplicate()
	surface_materials = [surface_materials[0], _glow]
	super()
	_animations.get_animation("Fall").loop_mode = Animation.LOOP_NONE


## He lies there along a shelf, and one hand looks out.
func lurk(at: Vector3, facing: float) -> void:
	turn_up(at, facing)
	_start = global_transform
	_lurks = true
	_set_solid()
	_animations.play("Lurk")
	_animations.seek(randf(), true)
	_rasp.play()


func is_lurking() -> bool:
	return _lurks


## Out from under it, on the side where Harry is.
func come_out() -> void:
	if not _lurks:
		return
	_lurks = false
	if puppet:
		# The phone that has him says where he crawls.
		goes_flat()
		return
	var side := 1.0 if player.global_position.z > global_position.z else -1.0
	_slip(global_position + Vector3(0, 0, side * OUT))


func is_resting() -> bool:
	return _lurks


func shows() -> Array[String]:
	return ["goes_flat"]


func goes_flat() -> void:
	_set_solid()
	var flat := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	flat.tween_property(_model(), "scale:y", 0.72, TURNS)
	flat.tween_interval(SLIPS - TURNS)
	flat.tween_property(_model(), "scale:y", 1.0, 0.05)


## Through a door, wherever he comes from.
func come(at: Vector3, facing: float) -> void:
	turn_up(at, facing)
	_start = global_transform


## Under something, to this place on the floor.
func _slip(to: Vector3) -> void:
	_slides = true
	SharedHunters.act(self, "goes_flat")
	velocity = Vector3.ZERO
	_set_solid()
	_animations.play("Hunt", 0.1)
	_animations.speed_scale = 1.3
	_steps.play()
	var way := to - global_position
	var turn := rotation.y + angle_difference(rotation.y, atan2(-way.x, -way.z))
	var slip := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_parallel()
	slip.tween_property(self, "rotation:y", turn, TURNS)
	# Flat on his belly.
	slip.tween_property(_model(), "scale:y", 0.72, TURNS)
	slip.tween_property(self, "global_position", to, SLIPS).set_trans(Tween.TRANS_SINE)
	slip.chain().tween_callback(_on_out)


func _on_out() -> void:
	_slides = false
	_model().scale.y = 1.0
	_start = global_transform
	_last_known = player.global_position
	_unseen = 0.0
	if not dead:
		_set_solid()
		_enter(State.HUNT)


func _model() -> Node3D:
	return $Model


func _set_solid() -> void:
	super()
	if _slides or _lurks or dead:
		set_collision_layer_value(3, false)
		set_collision_mask_value(2, false)


func _physics_process(delta: float) -> void:
	if dead or away:
		return
	if _lurks:
		_animations.speed_scale = 1.0
		return
	if _slides:
		return
	_draws_back = maxf(0.0, _draws_back - delta)
	super(delta)


## Hunter sets its lean here. It keeps how flat he is.
func _bend_back() -> void:
	var flat := _model().scale.y
	super()
	_model().scale.y = flat


func hear(at: Vector3, carries: float) -> void:
	if not dead and not _lurks and not _slides:
		super(at, carries)


func can_see_player() -> bool:
	if dead or _lurks or _slides or player == null or player.is_away() or _other_floor(player.global_position):
		return false
	var far := global_position.distance_to(player.global_position)
	var steps := Vector2(player.velocity.x, player.velocity.z).length() > 0.4 and not player.crouched and not player.is_in_air()
	if far > (FEELS if steps else FEELS_STILL):
		return false
	return not shelves.is_empty() and _is_among(player.global_position) or _clear(global_position + Vector3.UP * 0.3, player.global_position + Vector3.UP * 0.4)


## In the same room as the shelves.
func _is_among(at: Vector3) -> bool:
	var room := shelves[0]
	for one in shelves:
		room = room.merge(one)
	return room.grow(2.0).has_point(Vector2(at.x, at.z))


func can_be_hurt() -> bool:
	return not dead and not _lurks and not _slides and super()


func middle() -> Vector3:
	return _head_place()


func passes_by(from: Vector3, to: Vector3) -> float:
	var ends := Geometry3D.get_closest_points_between_segments(from, to, _head_place(), global_position + Vector3.UP * 0.2)
	return ends[0].distance_to(ends[1])


func hits_home(from: Vector3, ahead: Vector3) -> bool:
	var to := _head_place() - from
	return (to - ahead * maxf(to.dot(ahead), 0.0)).length() < HEAD_WIDE


func _head_place() -> Vector3:
	return _bone(_skeleton.find_bone("Head")).origin + Vector3.UP * 0.05


## Backward, with his face to Harry.
func _move(wanted: Vector3, delta: float) -> void:
	if state != State.HUNT or _draws_back <= 0.0:
		super(wanted, delta)
		return
	velocity.x = move_toward(velocity.x, wanted.x, grip * delta)
	velocity.z = move_toward(velocity.z, wanted.z, grip * delta)
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()


# ---------------------------------------------------------------- what he does to him

func _hunt(delta: float) -> Vector3:
	if player.is_floored() or _draws_back > 0.0:
		_stuck = 0.0
		_unseen = 0.0
		_turn_to(player.global_position, delta)
		var off := (global_position - player.global_position) * Vector3(1, 0, 1)
		return off.normalized() * WALK if off.length() < 2.0 and _draws_back > 0.0 else Vector3.ZERO
	var near := _flat_distance(player.global_position)
	if near < reach + 0.4 and (_grabbed_lately() or player.clutched > 0.0):
		_stuck = 0.0
		_turn_to(player.global_position, delta)
		return Vector3.ZERO
	var shelf := _shelf_between()
	if shelf.has_area():
		_unseen = 0.0
		return _toward_shelf(shelf)
	return super(delta)


## The next shelf on the way to him that he can crawl under. No area: none.
func _shelf_between() -> Rect2:
	var him := player.global_position
	var next := Rect2()
	var least := INF
	for one in shelves:
		var middle_z := one.get_center().y
		var beside := him.x > one.position.x - 0.3 and him.x < one.end.x + 0.3
		var far := absf(global_position.z - middle_z)
		if beside and (global_position.z - middle_z) * (him.z - middle_z) < 0.0 and far < least:
			least = far
			next = one
	return next


func _toward_shelf(shelf: Rect2) -> Vector3:
	var line := shelf.get_center().y
	var side := signf(global_position.z - line)
	var x := clampf(global_position.x, shelf.position.x + OFF_ENDS, shelf.end.x - OFF_ENDS)
	var before := Vector3(x, global_position.y, line + side * OUT)
	if absf(global_position.x - x) < 0.1 and absf(global_position.z - line) < OUT + AT_SHELF:
		_slip(Vector3(x, global_position.y, line - side * OUT))
		return Vector3.ZERO
	return _toward(before, hunt_speed * Difficulty.of("speed"))


func _enter(next: State) -> void:
	if next != State.SWING:
		_let_go()
	super(next)
	if next == State.SWING:
		_caught = false
		_grab.pitch_scale = randf_range(0.93, 1.07)
		_grab.play()


func _strike(delta: float) -> Vector3:
	if _has_him:
		return _pull(delta)
	var at := _animations.current_animation_position if _animations.current_animation == strike else INF
	if at < GRAB_START:
		_turn_to(player.global_position, delta)
	elif at <= GRAB_END:
		if not _caught and _reaches():
			_take_hold()
	elif at == INF:
		_draws_back = 0.5
		_enter(State.HUNT)
	return Vector3.ZERO


func _reaches() -> bool:
	return not _grabbed_lately() and player.clutched <= 0.0 and not player.is_away() and not player.is_in_air() and _flat_distance(player.global_position) < GRAB_REACH \
			and _angle_to(player.global_position) < GRAB_WIDE and absf(player.global_position.y - global_position.y) < 0.45


func _take_hold() -> void:
	_caught = true
	_has_him = true
	player.clutched = 0.15
	_pulls = 0.0
	_tug = 0.0
	_animations.play("Hold", 0.1)
	Settings.buzz(200)
	if not _told:
		_told = true
		player.hud.show_message(HOW)


## He has the leg. It ends with a blow, with a wound, or when Harry is somewhere else.
func _pull(delta: float) -> Vector3:
	var off := _flat_distance(player.global_position)
	if player.is_away() or player.is_floored() or off > TEARS:
		_enter(State.HUNT)
		return Vector3.ZERO
	_unseen = 0.0
	_pulls += delta
	player.clutched = 0.15
	_turn_to(player.global_position, delta)
	_tug -= delta
	if _tug <= 0.0:
		_tug = TUGS_EVERY
		player.jolt(Vector3(-0.035, randf_range(-0.03, 0.03), randf_range(-0.05, 0.05)))
		Settings.buzz(40)
	if _pulls > PULLS:
		_grabbed_at = Engine.get_physics_frames()
		player.bite(global_position)
		_draws_back = DRAWS_BACK
		_enter(State.HUNT)
		return Vector3.ZERO
	return (player.global_position - global_position).normalized() * Vector3(1, 0, 1) * WALK if off > ARM + 0.1 else Vector3.ZERO


func _let_go() -> void:
	if _has_him:
		_has_him = false
		player.clutched = 0.0


func has_him() -> bool:
	return _has_him


func _grabbed_lately() -> bool:
	return Engine.get_physics_frames() - _grabbed_at < GRACE * Engine.physics_ticks_per_second


# ---------------------------------------------------------------- what he does to it

func hurt(much: float, from: Vector3) -> bool:
	var held := _has_him
	if not super(much, from):
		return false
	if held:
		_grabbed_at = Engine.get_physics_frames() - 0.5 * GRACE * Engine.physics_ticks_per_second
	return true


func first_hit() -> String:
	return "He feels it! His head is where it hurts him most."


## Killed is killed.
func _run_off() -> void:
	_let_go()
	dead = true
	state = State.PATROL
	remove_from_group("threats")
	remove_from_group("hunters")
	_set_solid()
	for sound: AudioStreamPlayer3D in [_steps, _grab, _rasp]:
		sound.stop()
	_die_sound.play()
	velocity = Vector3.ZERO
	_straighten()
	_animations.speed_scale = 1.0
	_animations.play("Fall", 0.1)
	_spill(false)
	var out := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	out.tween_method(_shine, 1.0, 0.0, LIES)
	out.tween_callback(died.emit)


func _shine(bright: float) -> void:
	_glow.set_shader_parameter("bright", bright)


func _spill(at_once: bool) -> void:
	var coffee: ShaderMaterial = _puddle.material_override.duplicate()
	_puddle.material_override = coffee
	_puddle.position.y = 0.012 + randf() * 0.006
	_puddle.rotation.y = randf() * TAU
	_puddle.visible = true
	coffee.set_shader_parameter("grown", 1.0 if at_once else 0.0)
	if not at_once:
		create_tween().tween_property(coffee, "shader_parameter/grown", 1.0, RUNS_OUT).from(0.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------- kept with the level

func save_state() -> Dictionary:
	return {"dead": dead, "at": [global_position.x, global_position.y, global_position.z], "facing": rotation.y}


func load_state(from: Dictionary) -> void:
	if not from.dead:
		return
	if away:
		_show_away(false)
	_lurks = false
	_rasp.stop()
	global_position = Vector3(from.at[0], from.at[1], from.at[2])
	rotation.y = from.facing
	dead = true
	remove_from_group("threats")
	remove_from_group("hunters")
	_set_solid()
	_animations.speed_scale = 1.0
	_animations.play("Fall")
	_animations.seek(_animations.current_animation_length, true)
	_animations.pause()
	_shine(0.0)
	_spill(true)
