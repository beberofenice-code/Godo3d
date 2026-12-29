class_name BrianBoss
extends Brian
## Brian in the food stores, mission 9. He dodges what Harry does to him. What falls in the freezer he goes to look at: shut
## in there, he beats the door open again, but he comes out slow and stiff, and for a while everything hurts him twice. Each
## time costs him a third of his life at most, so it takes three.

signal died
signal got_cold

## In co-op the phone that has him says what becomes of him, and all of them do it.
const ORDERS := ["lock_in", "come_out", "warm_up", "go_down"]
const LIFE := 40.0
const TIMES := 3
const COLD_FOR := 12.0
const COLD_HURTS := 2.0
const COLD_SPEED := 0.42
## In the freezer he looks round for so long, in s, and shut in he needs so long to get out.
const SNIFFS := 5.5
const BREAKS_OUT := 4.5
const LURED := 9.0
const DODGES := 5.0

const DODGE_SAYS := "He is too quick. The cold would slow him down."
const FREEZING := "He is stiff with cold. Now!"
const WARM_AGAIN := "He shakes the ice off."

var dead := false
## He waits there until somebody comes.
var waits := true
var freezer: Freezer
var cold := 0.0
var times := 0
var lost := 0.0

var _lure := Vector3.ZERO
var _lured_for := 0.0
var _sniffs := 0.0
var _shut_in := 0.0
var _beat_in := 0.0
var _told := false
var _said_so := false


func _other_floor(at: Vector3) -> bool:
	return at.y > global_position.y + 1.5


func is_lured() -> bool:
	return _lure != Vector3.ZERO or _sniffs > 0.0


func is_shut_in() -> bool:
	return _shut_in > 0.0


func most() -> float:
	return LIFE * Difficulty.of("tough")


func hear(at: Vector3, carries: float) -> void:
	if dead or away or cold > 0.0 or is_shut_in():
		return
	if puppet:
		if global_position.distance_to(at) < carries:
			SharedHunters.it.pass_on(self, "hear", [at, carries])
		return
	if freezer and freezer.is_open and Freezer.INSIDE.grow(0.5).has_point(Vector2(at.x, at.z)) and carries > 7.0 and not Freezer.has_somebody(player):
		waits = false
		_lure = Vector3(clampf(at.x, -25.0, -21.8), global_position.y, -38.1)
		_lured_for = 0.0
		_sniffs = 0.0
		_storms = 0.0
		_enter(State.HUNT)
		return
	if is_lured():
		return
	if waits:
		if absf(at.y - global_position.y) > 2.6 or global_position.distance_to(at) > carries:
			return
		waits = false
	super(at, carries)


func can_see_player() -> bool:
	return not dead and not is_lured() and not is_shut_in() and super()


func _physics_process(delta: float) -> void:
	if dead:
		return
	if cold > 0.0:
		cold = maxf(cold - delta, 0.001)
		if cold <= 0.001:
			_say("warm_up")
	if is_shut_in():
		_beat_the_door(delta)
		return
	super(delta)


func _hunt(delta: float) -> Vector3:
	if _sniffs > 0.0:
		_sniffs -= delta
		_stuck = 0.0
		_unseen = 0.0
		rotation.y += sin(_sniffs * 2.6) * 1.6 * delta
		if _sniffs <= 0.0:
			chase()
		return Vector3.ZERO
	if _lure:
		_lured_for += delta
		_unseen = 0.0
		if _flat_distance(_lure) < 0.55 or Freezer.holds(global_position) and _stuck > 0.5:
			_lure = Vector3.ZERO
			_sniffs = SNIFFS
			_last_known = player.global_position
			return Vector3.ZERO
		if _lured_for > LURED:
			_lure = Vector3.ZERO
		return _toward(_lure, hunt_speed)
	return super(delta)


## Once.
func _say(what: String, args := []) -> void:
	if not puppet and not _said_so:
		_said_so = true
		SharedWorld.order(self, what, args)


func lets_go(far: float) -> bool:
	return not dead and not is_lured() and not is_shut_in() and super(far)


func hand_over() -> Dictionary:
	return super().merged({"lost": lost})


func take_over(from: Dictionary) -> void:
	super(from)
	waits = false
	lost = from.get("lost", lost)


## Freezer was shut. Is he in there?
func shut_in() -> void:
	if not (puppet or dead or away) and Freezer.holds(global_position):
		SharedWorld.order(self, "lock_in")


func lock_in() -> void:
	if dead or is_shut_in():
		return
	_said_so = false
	_lure = Vector3.ZERO
	_sniffs = 0.0
	_shut_in = BREAKS_OUT
	_beat_in = 0.6
	velocity = Vector3.ZERO
	state = State.PATROL
	roar()
	got_cold.emit()


func _beat_the_door(delta: float) -> void:
	_shut_in -= delta
	_beat_in -= delta
	velocity = Vector3.ZERO
	_animations.speed_scale = 1.0
	if _animations.current_animation != "Bang":
		_animations.play("Bang", BLEND)
	rotation.y = rotate_toward(rotation.y, PI, turns * delta)
	if _beat_in <= 0.0:
		_beat_in = BEATS
		Sounds.at(freezer, "door_bang", Vector3(0.9, 1.0, 0), 0.0, 45.0)
	if _shut_in <= 0.0:
		_shut_in = 0.001
		_say("come_out")


func come_out() -> void:
	if not is_shut_in():
		return
	_said_so = false
	_shut_in = 0.0
	freezer.open()
	Sounds.at(freezer, "door_burst", Vector3(0.9, 1.0, 0), 0.0, 50.0)
	times += 1
	cold = COLD_FOR
	hunt_speed = HUNT * COLD_SPEED
	search_speed = hunt_speed
	hunts_above = 1.6
	hunt_pace = HUNT * 0.55
	_show_cold(true)
	player.hud.show_message(FREEZING)
	_last_known = player.global_position
	_unseen = 0.0
	_enter(State.HUNT)


func warm_up() -> void:
	if cold == 0.0:
		return
	_said_so = false
	cold = 0.0
	hunt_speed = HUNT
	search_speed = SEARCHES
	hunts_above = 2.4
	hunt_pace = HUNT
	_show_cold(false)
	if not dead:
		roar()
		player.hud.show_message(WARM_AGAIN)


func _show_cold(on: bool) -> void:
	_light.light_color = Color(0.55, 0.8, 1.0) if on else Color(1, 0.62, 0.24)


## The most that he may have lost after so many times in the cold.
func _bottom() -> float:
	return most() * minf(1.0, float(times) / TIMES)


func hurt(much: float, from: Vector3) -> bool:
	if dead or not can_be_hurt() or is_shut_in():
		return false
	if puppet:
		SharedHunters.it.pass_on(self, "hurt", [much, from])
		if cold <= 0.0 and not _told:
			_told = true
			player.hud.show_message(DODGE_SAYS)
		return cold > 0.0
	waits = false
	if cold <= 0.0:
		_dodge(from)
		return false
	lost = minf(lost + much * COLD_HURTS, _bottom())
	if lost >= most() - 0.01:
		_said_so = false
		_say("go_down", [global_position, rotation.y])
		return true
	super(0.01, from)
	wounds = 0.0
	if lost >= _bottom() - 0.01:
		_say("warm_up")
	return true


## To the side of it, and then at him.
func _dodge(from: Vector3) -> void:
	var way := (global_position - from) * Vector3(1, 0, 1)
	var side := way.normalized().cross(Vector3.UP) * (1.0 if randf() < 0.5 else -1.0)
	if test_move(global_transform.translated(Vector3.UP * 0.1), side * 0.9):
		side = -side
	velocity = side * DODGES
	if not is_lured():
		chase()
	if not _told:
		_told = true
		player.hud.show_message(DODGE_SAYS)


func first_hit() -> String:
	return "It hurts him! Go on, as long as he is stiff."


func go_down(at: Vector3, facing: float) -> void:
	if dead:
		return
	global_position = at
	rotation.y = facing
	dead = true
	state = State.PATROL
	cold = 0.0
	remove_from_group("threats")
	remove_from_group("hunters")
	set_collision_layer_value(3, false)
	set_collision_mask_value(2, false)
	_steps.stop()
	_cry_player.play()
	roar()
	_animations.speed_scale = 1.0
	_animations.play("Fall", 0.12)
	create_tween().tween_property(_light, "light_energy", 0.0, 2.4)
	await get_tree().create_timer(2.3, false).timeout
	died.emit()


func _place_parts(delta: float) -> void:
	if not dead:
		super(delta)


## For a loaded save.
func lie_there(at: Vector3, facing: float) -> void:
	if away:
		_show_away(false)
	global_position = at
	rotation.y = facing
	dead = true
	remove_from_group("threats")
	remove_from_group("hunters")
	set_collision_layer_value(3, false)
	set_collision_mask_value(2, false)
	_light.visible = false
	_animations.speed_scale = 1.0
	_animations.play("Fall")
	_animations.seek(_animations.current_animation_length, true)
	_animations.pause()
	set_physics_process(false)


func _ready() -> void:
	super()
	_animations.get_animation("Fall").loop_mode = Animation.LOOP_NONE


## Here, and he has not noticed anybody.
func settle(at: Vector3, facing: float) -> void:
	turn_up(at, facing)
	waits = true
	_lure = Vector3.ZERO
	_sniffs = 0.0
	_ignoring = 0.0
	_enter(State.PATROL)


## Beside him on the floor, where nothing stands: for his name tag.
func beside() -> Vector3:
	var best := global_position + global_basis.x * 0.7
	var most := 0.0
	for turn in 8:
		var way := Vector3.RIGHT.rotated(Vector3.UP, turn * PI / 4.0)
		var from := global_position + Vector3.UP * 0.35
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + way * 1.6, 1))
		var room := 1.6 if hit.is_empty() else from.distance_to(hit.position)
		if room > most + 0.1:
			most = room
			best = global_position + way * minf(0.85, room - 0.2)
	return best + Vector3.UP * 0.02
