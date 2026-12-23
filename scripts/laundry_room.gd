class_name LaundryRoom
extends Node3D
## The laundry room, sheet 15, and the chute that ends in it. The first fall, from the third floor, takes the sheets
## that jam the chute down with him. From then on the hatch in the first floor hallway is free as well.

enum Fall { NONE, CLIMBING, FALLING, DOWN }

const FLOOR := -4.0
## The middle of the chute, and how low his feet are when he lies in the sheets.
const CHUTE := Vector2(17.0, -6.5)
const LANDS_AT := -3.9
const PILE := Vector3(16.2, -3.9, -6.5)
const STANDS_UP := Vector3(14.3, -4.0, -6.4)
const GRAVITY := 9.8
const FASTEST := 8.0
## How slow the jammed sheets make him.
const JAM_SPEED := 0.8
## The steps in the hallway above, after the first fall.
const STEPS_FOR := 20.0
const STEP_EVERY := 0.72
const STEPS_FROM := 23.0
const STEPS_TO := 8.0
const PUDDLE_REACH := 0.6
const SPLASH_EVERY := 0.55

@export var player: Player
@export var suite: SurgerySuite

## The sheets are out of the chute.
var clear := false
var fall := Fall.NONE

var _speed := 0.0
var _carried := 0
var _steps_left := 0.0
var _next_step := 0.0
var _splash_wait := 0.0
var _time := 0.0

@onready var hatch: ChuteHatch = $HallwayHatch
@onready var cart: LaundryCart = $LooseCart
@onready var _bundles: Array[Node] = $Bundles.get_children()
@onready var _puddles: Array[Node] = $Puddles.get_children()
@onready var _bulb: Node3D = $Bulb
@onready var _rush: AudioStreamPlayer3D = $Rush
@onready var _thud: AudioStreamPlayer3D = $Thud
@onready var _shaft: AudioStreamPlayer3D = $Shaft
@onready var _splash: AudioStreamPlayer3D = $Splash


func _ready() -> void:
	hatch.entered.connect(_drop.bind(hatch))
	suite.hatch.entered.connect(_drop.bind(suite.hatch))


func _physics_process(delta: float) -> void:
	_time += delta
	_bulb.rotation = Vector3(sin(_time * 1.9) * 0.07, 0.0, sin(_time * 2.3 + 0.8) * 0.12)
	hatch.may_enter = clear
	suite.hatch.may_enter = clear or suite.holds
	if fall == Fall.FALLING:
		_fall(delta)
	if _steps_left > 0.0:
		_walk_above(delta)
	_splash_wait -= delta
	if is_inside() and _splash_wait <= 0.0:
		_step_in_puddles()


func is_inside() -> bool:
	var at := player.global_position
	return at.y < -2.0 and at.x > 8.0 and at.x < 18.0 and at.z > -10.0 and at.z < -2.0


func save_state() -> Dictionary:
	return {"clear": clear, "cart": cart.blocks}


func load_state(state: Dictionary) -> void:
	if state.get("clear") == true:
		_take_sheets_away()
	if state.get("cart") == true:
		cart.put_by_the_door()


## In at a hatch: he climbs in feet first, and falls.
func _drop(from: ChuteHatch) -> void:
	if fall != Fall.NONE:
		return
	fall = Fall.CLIMBING
	player.frozen = true
	player.velocity = Vector3.ZERO
	player.hud.show_prompt("")
	if not player.crouched:
		player._set_crouched(true, true)
	var at := from.global_position
	var yaw := player.rotation.y + angle_difference(player.rotation.y, PI)
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_SINE)
	tween.tween_property(player, "global_position", Vector3(CHUTE.x, player.global_position.y, at.z - 0.65), 0.5)
	tween.parallel().tween_property(player, "rotation:y", yaw, 0.5)
	tween.parallel().tween_property(player.head, "rotation:x", -0.25, 0.5)
	tween.tween_property(player, "global_position", Vector3(CHUTE.x, at.y - 1.4, CHUTE.y), 0.8)
	tween.parallel().tween_property(player.head, "rotation:x", -1.25, 0.8)
	await tween.finished
	_speed = 0.0
	_carried = _bundles.size() if clear else 0
	_rush.play()
	fall = Fall.FALLING


func _fall(delta: float) -> void:
	_speed = minf(_speed + GRAVITY * delta, FASTEST)
	var at := player.global_position
	at.y -= _speed * delta
	# The next bundle of sheets breaks loose under his feet.
	if _carried < _bundles.size() and at.y < _bundles[_carried].global_position.y + 0.35:
		_carried += 1
		_speed = JAM_SPEED
		_thud.play()
		Settings.buzz(60)
	if not clear:
		for i in _carried:
			_bundles[i].global_position.y = at.y - 0.35 - 0.45 * (_carried - 1 - i)
	player.head.rotation.z = sin(at.y * 1.7) * 0.12
	player.global_position = at
	_rush.global_position = at
	if at.y <= LANDS_AT:
		_land()


func _land() -> void:
	fall = Fall.DOWN
	var first := not clear
	_take_sheets_away()
	suite.release()
	_rush.stop()
	_thud.play()
	Settings.buzz(250)
	player.global_position = PILE
	player.rotation.y = PI / 2.0
	player.head.rotation = Vector3(0.35, 0.0, 0.5)
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_SINE)
	tween.tween_interval(1.1)
	tween.tween_property(player, "global_position", STANDS_UP, 1.5)
	tween.parallel().tween_property(player.head, "rotation", Vector3.ZERO, 1.5)
	await tween.finished
	player._set_crouched(false, true)
	player.frozen = false
	fall = Fall.NONE
	if first:
		player.hud.show_message("The sheets broke the fall. The chute is too smooth to climb.")
		_steps_left = STEPS_FOR
		_next_step = 1.5


func _take_sheets_away() -> void:
	clear = true
	for bundle: Node3D in _bundles:
		bundle.visible = false


## Somebody crosses the hallway above and goes west. The chute carries it down here.
func _walk_above(delta: float) -> void:
	_steps_left -= delta
	_next_step -= delta
	if _next_step > 0.0:
		return
	_next_step = STEP_EVERY
	var x := lerpf(STEPS_TO, STEPS_FROM, _steps_left / STEPS_FOR)
	_shaft.volume_db = -2.0 - 1.6 * absf(x - CHUTE.x)
	_shaft.pitch_scale = randf_range(0.82, 0.92)
	_shaft.play()


func _step_in_puddles() -> void:
	if player.crouched or player.get_real_velocity().length() < 0.5 or player.frozen:
		return
	for puddle: Node3D in _puddles:
		var to := puddle.global_position - player.global_position
		if Vector2(to.x, to.z).length() < PUDDLE_REACH:
			_splash_wait = SPLASH_EVERY
			_splash.global_position = puddle.global_position
			_splash.pitch_scale = randf_range(0.85, 1.15)
			_splash.play()
			return
