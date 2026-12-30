class_name Spill
extends Hunter
## Coffee that stands up, sheet 08_fighting: as high as a knee, quick, and never alone. One hit and it is a puddle. It bites
## him in the leg, and draws back after that.

signal died

const WALK := 1.3
const HUNT := 2.7
const SEES := 14.0

## The bite lands between these, in s of the animation, and only this near, in m, and this far to the side.
const BITE_START := 0.34
const BITE_END := 0.52
const BITE_REACH := 1.0
const BITE_WIDE := 0.7
## After a bite it draws back for so long, in s, and none of them bites him again so soon.
const DRAWS_BACK := 1.5
const GRACE := 3.0

## Out of the sink: up over the brim, and down to the floor, in s.
const RISES := 0.9
const JUMPS_DOWN := 0.45
const FALLS_APART := 0.35

static var _bitten_at := -INF

var dead := false

var _bit := false
var _climbs := false
var _climb: Tween
var _draws_back := 0.0

@onready var _model: Node3D = $Model
@onready var _rise: AudioStreamPlayer3D = $Rise
@onready var _bite: AudioStreamPlayer3D = $Bite
@onready var _splash: AudioStreamPlayer3D = $Splash
@onready var _puddle: MeshInstance3D = $Puddle


func _init() -> void:
	walk_speed = WALK
	search_speed = WALK
	hunt_speed = HUNT
	walk_pace = WALK
	hunt_pace = HUNT
	hunts_above = 1.9
	grip = 9.0
	reach = 0.8
	comes_close = 0.5
	strike = "Leap"
	enough = 0.5
	heals = 0.0
	is_swept = true
	cry = preload("res://assets/characters/spill/sounds/cry.wav")


## Up over the brim, and down to the floor. Then it sees him.
func climb_out(brim: Vector3, floor_at: Vector3) -> void:
	turn_up(brim + Vector3.DOWN * 0.45, rotation.y)
	var way := floor_at - brim
	rotation.y = atan2(-way.x, -way.z)
	_climbs = true
	_set_solid()
	_rise.play()
	_model.scale = Vector3(0.6, 1.3, 0.6)
	_climb = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_climb.tween_property(self, "global_position", brim, RISES).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_climb.parallel().tween_property(_model, "scale", Vector3.ONE, RISES)
	_climb.tween_property(self, "global_position:x", floor_at.x, JUMPS_DOWN)
	_climb.parallel().tween_property(self, "global_position:z", floor_at.z, JUMPS_DOWN)
	_climb.parallel().tween_property(self, "global_position:y", floor_at.y, JUMPS_DOWN).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	_climb.tween_callback(_on_floor)


func _on_floor() -> void:
	_climbs = false
	if dead:
		return
	_start = global_transform
	_set_solid()
	_steps.play()
	_cry_player.play()
	_last_known = player.global_position
	_unseen = 0.0
	_enter(State.HUNT)


func _set_solid() -> void:
	super()
	if _climbs or dead:
		set_collision_layer_value(3, false)
		set_collision_mask_value(2, false)


func _physics_process(delta: float) -> void:
	if dead:
		return
	if _climbs:
		_animations.play("Idle")
		return
	_draws_back = maxf(0.0, _draws_back - delta)
	super(delta)


func can_see_player() -> bool:
	if dead or _climbs or player == null or player.is_away() or _other_floor(player.global_position):
		return false
	var to := player.global_position - global_position
	return to.length() < SEES and _clear(global_position + Vector3.UP * 0.35, player.global_position + Vector3.UP * 0.7)


func can_be_hurt() -> bool:
	return not dead and not _climbs and super()


func middle() -> Vector3:
	return global_position + Vector3.UP * 0.22


func passes_by(from: Vector3, to: Vector3) -> float:
	var ends := Geometry3D.get_closest_points_between_segments(from, to, global_position, global_position + Vector3.UP * 0.4)
	return ends[0].distance_to(ends[1])


func face() -> Vector3:
	return middle()


# ---------------------------------------------------------------- what it does to him

func _hunt(delta: float) -> Vector3:
	if player.is_floored() or _draws_back > 0.0:
		_stuck = 0.0
		_turn_to(player.global_position, delta)
		var off := (global_position - player.global_position) * Vector3(1, 0, 1)
		return off.normalized() * WALK * 0.8 if off.length() < 1.6 and _draws_back > 0.0 else Vector3.ZERO
	if _bitten_recently() and global_position.distance_to(player.global_position) < reach + 0.4:
		_stuck = 0.0
		_turn_to(player.global_position, delta)
		return Vector3.ZERO
	return super(delta)


func _enter(next: State) -> void:
	super(next)
	if next == State.SWING:
		_bit = false
		_bite.pitch_scale = randf_range(0.92, 1.1)
		_bite.play()


func _strike(delta: float) -> Vector3:
	var at := _animations.current_animation_position if _animations.current_animation == strike else INF
	if at < BITE_START:
		_turn_to(player.global_position, delta)
	elif at <= BITE_END:
		if not _bit and _reaches():
			_bit = true
			_bitten_at = Engine.get_physics_frames()
			player.bite(global_position)
			_draws_back = DRAWS_BACK
	elif at == INF:
		_draws_back = maxf(_draws_back, 0.4)
		_enter(State.HUNT)
	return Vector3.ZERO


func _bitten_recently() -> bool:
	return Engine.get_physics_frames() - _bitten_at < GRACE * Engine.physics_ticks_per_second


func _reaches() -> bool:
	return not _bitten_recently() and not player.is_away() and _flat_distance(player.global_position) < BITE_REACH and _angle_to(player.global_position) < BITE_WIDE \
			and absf(player.global_position.y - global_position.y) < 0.45


# ---------------------------------------------------------------- what he does to it

func first_hit() -> String:
	return "One hit is enough for these."


## Only a puddle is left.
func _run_off() -> void:
	dead = true
	_climbs = false
	if _climb and _climb.is_valid():
		_climb.kill()
	state = State.HURT
	remove_from_group("threats")
	remove_from_group("hunters")
	_set_solid()
	_steps.stop()
	_splash.play()
	velocity = Vector3.ZERO
	lie_there(false)
	died.emit()


func lie_there(at_once: bool) -> void:
	dead = true
	var coffee: ShaderMaterial = _puddle.material_override.duplicate()
	_puddle.material_override = coffee
	_puddle.position.y = 0.012 + randf() * 0.006
	_puddle.rotation.y = randf() * TAU
	_puddle.visible = true
	coffee.set_shader_parameter("grown", 1.0 if at_once else 0.0)
	if at_once:
		_model.visible = false
		return
	var fall := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_parallel()
	fall.tween_property(_model, "scale", Vector3(1.9, 0.06, 1.9), FALLS_APART).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(coffee, "shader_parameter/grown", 1.0, FALLS_APART * 3.0).from(0.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	fall.chain().tween_property(_model, "visible", false, 0.0)
