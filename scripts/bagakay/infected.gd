class_name Infected
extends Sleepless
## One of the people of Bagakay, after the virus had come back with Nicole. The eyes are black, and so is the wet mass on
## the stomach, where it begins: that is where a blow counts twice. The town is large: far off it is not even drawn.

const SOUNDS := "res://assets/characters/bagakay/sounds/%s.wav"
## Farther off than this, in m, one that is up to nothing neither moves nor is drawn. The fog hides it.
const FAR := 46.0
const LOOK_EVERY := 10

@export var black_at := Vector3(0.0, -0.11, 0.15)
var _is_far := false


func _init() -> void:
	super()
	walk_speed = 1.0
	search_speed = 1.35
	hunt_speed = 2.35
	walk_pace = 1.0
	hunt_pace = 2.4
	hunts_above = 1.7
	life = 4.0
	blow_start = 0.62
	blow_end = 0.98
	light_wide = 0.3
	light_energy = 0.12
	cry = load(SOUNDS % "hurt")


func _ready() -> void:
	light_at = black_at
	super()


func _physics_process(delta: float) -> void:
	if not away and not dead and player and (Engine.get_physics_frames() + get_index()) % LOOK_EVERY == 0:
		var far := state == State.PATROL and global_position.distance_to(player.global_position) > FAR
		if far != _is_far:
			_is_far = far
			show_body(not far)
			_animations.active = not far
	if not _is_far:
		super(delta)


func hear(at: Vector3, carries: float) -> void:
	if not _is_far:
		super(at, carries)


func first_hit() -> String:
	return "The black on its stomach is where it hurts. Step back when it lifts an arm, then hit again."


## Another one of the town, in the same body: only while nobody looks, see scripts/bagakay/church.gd.
func stand_again() -> void:
	dead = false
	drinks = false
	wounds = 0.0
	_dead_for = 0.0
	_puddle.visible = false
	_glow.set_shader_parameter("bright", 1.0)
	add_to_group("hunters")
	set_collision_layer_value(3, true)
	set_collision_mask_value(2, true)
	set_physics_process(true)
	go_away()
