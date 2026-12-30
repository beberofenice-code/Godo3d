class_name Infected
extends Sleepless
## One of the people of Bagakay, after the virus had come back with Nicole. The eyes are black, and so is the wet mass on
## the stomach, where it begins: that is where a blow counts twice. The town is large: far off it is not even drawn.

const SOUNDS := "res://assets/characters/bagakay/sounds/%s.wav"
## Farther off than this, in m, one that is up to nothing neither moves nor is drawn. The fog hides it.
const FAR := 46.0
const LOOK_EVERY := 10

## Struck by the Stormglass: the glass runs over the body, and then it breaks, in s.
const GLASS := preload("res://assets/bagakay/glass.gdshader")
const RUNS := 0.30
const BREAKS_AT := 0.55

@export var black_at := Vector3(0.0, -0.11, 0.15)
## Broken: nothing of it lies there.
var is_glass := false
## At the tower: stairs do not stop it, and it always knows where he is, see scripts/bagakay/tower.gd.
var climbs := false
var _is_far := false
var _glass: ShaderMaterial
var _storm: StormEffects
## What hits it now is the storm, see zapped().
var _by_storm := false
var _since_struck := 0.0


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
		var far := state == State.PATROL and _nearest_far() > FAR
		if far != _is_far:
			_is_far = far
			show_body(not far)
			_animations.active = not far
	if _is_far:
		return
	if climbs and not dead and not away and not puppet:
		_unseen = minf(_unseen, 0.5)
		_stuck = minf(_stuck, 5.0)
		if state in [State.PATROL, State.LISTEN, State.SEARCH] and not drinks:
			_enter(State.HUNT)
	super(delta)


## To him, and on the phone that has it to his friends too: it goes on for them.
func _nearest_far() -> float:
	var far := global_position.distance_to(player.global_position)
	if not puppet:
		for mate in Team.others():
			far = minf(far, global_position.distance_to(mate.global_position))
	return far


func _other_floor(at: Vector3) -> bool:
	return not climbs and super(at)


func hear(at: Vector3, carries: float) -> void:
	if not _is_far:
		super(at, carries)


func first_hit() -> String:
	return "The black on its stomach is where it hurts. Step back when it lifts an arm, then hit again."


## Another one of the town, in the same body: only while nobody looks, see scripts/bagakay/church.gd.
func stand_again() -> void:
	if is_glass:
		is_glass = false
		_wear(surface_materials)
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


func _wear(looks: Array[Material]) -> void:
	var body: MeshInstance3D = $Model.find_children("*", "MeshInstance3D", true, false)[0]
	for i in surface_materials.size():
		body.set_surface_override_material(i, looks[i % looks.size()])


## The Stormglass has hit it. True: it has felt that.
func zapped(much: float, from: Vector3, big: bool) -> bool:
	if puppet:
		if can_be_hurt():
			_flare = 1.0
			SharedHunters.it.pass_on(self, "zapped", [much, from, big])
			return true
		return false
	_by_storm = true
	var did := hurt(much, from)
	_by_storm = false
	if did:
		struck(StormEffects.it, big)
	return did


## Told to all when it has had enough: 1 is glass.
func how_it_falls() -> int:
	return 1 if _by_storm else 0


func fall_at(at: Vector3, facing: float, how := 0) -> void:
	if dead:
		return
	super(at, facing, how)
	if how == 1:
		struck(StormEffects.it, true)


## A bolt of the Stormglass has met it. If that was the last one, it turns to glass where it stands.
func struck(storm: StormEffects, _big: bool) -> void:
	if not dead or is_glass:
		return
	is_glass = true
	_storm = storm
	_since_struck = 0.0
	_glass = ShaderMaterial.new()
	_glass.shader = GLASS
	_wear([_glass])
	velocity = Vector3.ZERO
	_animations.speed_scale = 0.0
	_die_sound.stop()
	_light.visible = false
	_halo.visible = false


func _lie(delta: float) -> void:
	if not is_glass:
		super(delta)
		return
	var before := _since_struck
	_since_struck += delta
	_dead_for += delta
	_glass.set_shader_parameter("spread", clampf(_since_struck / RUNS, 0.0, 1.0))
	_glass.set_shader_parameter("bright", 1.0 + 1.5 * smoothstep(RUNS, BREAKS_AT, _since_struck))
	if before < BREAKS_AT and _since_struck >= BREAKS_AT:
		show_body(false)
		_storm.shatter(global_position, rotation.y)
	if before < lies and _since_struck >= lies:
		died.emit()
		set_physics_process(false)


func save_state() -> Dictionary:
	var state := super()
	state.glass = is_glass
	return state


func load_state(state: Dictionary) -> void:
	super(state)
	if dead and state.get("glass", false):
		is_glass = true
		_wear([ShaderMaterial.new()])
		show_body(false)
		_puddle.visible = false
