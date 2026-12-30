class_name Nicole
extends Sleepless
## Nicole, an hour after she went into the bathroom: her eyes all black, far too tall, scratched all over, and four dark limbs
## with hands on them out of her back. Nothing in Bagakay kills her. A blow makes her stagger, and only the bell of the church
## makes her stop, see scripts/bagakay/church.gd. She is too tall for the doors of houses.

signal went
## The big shot, while the bell shook her.
signal cracked

## She walks on a map of her own, tools/bagakay/bake_navigation.gd.
const WAYS := preload("res://scenes/bagakay/navigation_tall.res")
## Her limbs meet him from so far, in m.
const LIMBS := 2.5
## So much lower she is on her knees, in m.
const KNEELS := 0.66
const BELL_HURTS := 6.0
## In a corner she would never come out of, in s.
const GONE_AFTER := 20.0
const SCREAMS_EVERY := 9.0
## The big shot of the Stormglass holds her for so long, and the next one only so much later, in s.
const GLASS_HOLDS := 1.8
const GLASS_AGAIN := 8.0
const GLASS := preload("res://assets/bagakay/glass.gdshader")

## She goes there and cares for nobody.
var leaves_to := Vector3.INF
## Bent down to the ground, and nothing makes her rise.
var kneels := false

var _then: Array[Vector3] = []
var _leaves_for := 0.0
var _until_scream := 0.0
var _until_glass := 0.0
var _glass_for := 0.0
var _bell_for := 0.0
var _glass: ShaderMaterial
var _storm: StormEffects

@onready var _scream: AudioStreamPlayer3D = $Scream


func _init() -> void:
	super()
	walk_speed = 1.05
	search_speed = 1.7
	hunt_speed = 2.85
	walk_pace = 1.47
	hunt_pace = 4.2
	hunts_above = 1.9
	turns = 3.4
	broad = true
	reach = 2.2
	comes_close = 1.35
	life = 9.0
	blow_start = 0.58
	blow_end = 0.96
	blow_reach = LIMBS
	blow_wide = 0.75
	light_at = Vector3(0, -0.154, 0.196)
	light_wide = 0.36
	light_energy = 0.16
	reels = 0.6
	shrugs = 1.6
	eyes = 2.3
	length = 2.5
	cry = load("res://assets/characters/bagakay/sounds/nicole_hurt.wav")


func _ready() -> void:
	super()
	drinks = false


## The level gives her the ways on which there is room for her.
func walk_on(map: RID) -> void:
	_agent.set_navigation_map(map)


func may_go() -> bool:
	return false


func first_hit() -> String:
	return "She hardly feels it. Run."


func scream() -> void:
	_scream.pitch_scale = randf_range(0.95, 1.05)
	_scream.play()
	if player.global_position.distance_to(global_position) < 14.0:
		player.jolt(Vector3(0.025, 0.015, 0.03))


func _enter(next: State) -> void:
	super(next)
	if next == State.HUNT and _until_scream <= 0.0:
		_until_scream = SCREAMS_EVERY
		scream()


func _physics_process(delta: float) -> void:
	_until_scream -= delta
	_until_glass -= delta
	_bell_for -= delta
	if _glass_for > 0.0:
		_wear_glass(delta)
	if kneels and not away:
		_animations.speed_scale = 0.0
		_flare = 0.35 + 0.2 * sin(Time.get_ticks_msec() * 0.004)
		_place_parts(delta)
		return
	if leaves_to != Vector3.INF and not away and not puppet and shocked <= 0.0:
		_leave(delta)
		return
	super(delta)


## The bell goes through her.
func shake(seconds := BELL_HURTS) -> void:
	shock(seconds)
	_bell_for = seconds
	scream()


## Glass runs over her too, but she breaks out of it.
func struck(storm: StormEffects, big: bool) -> void:
	var by_bell := _bell_for > 0.0
	if not big or _until_glass > 0.0 and not by_bell or not can_be_hurt() or leaves_to != Vector3.INF:
		return
	_until_glass = GLASS_AGAIN
	_bell_for = 0.0
	SharedHunters.act(self, "show_glass")
	_put_glass_on(storm)
	shock(GLASS_HOLDS)
	if by_bell:
		cracked.emit()


func zapped(much: float, from: Vector3, big: bool) -> bool:
	if puppet:
		SharedHunters.it.pass_on(self, "zapped", [much, from, big])
		return can_be_hurt()
	if not hurt(much, from):
		return false
	struck(StormEffects.it, big)
	return true


func shows() -> Array[String]:
	return ["show_glass", "go_away"]


func show_glass() -> void:
	_put_glass_on(StormEffects.it)
	shocked = GLASS_HOLDS


func go_away() -> void:
	leaves_to = Vector3.INF
	super()


func lets_go(far: float) -> bool:
	return leaves_to == Vector3.INF and shocked <= 0.0 and not kneels and super(far)


func _put_glass_on(storm: StormEffects) -> void:
	_glass_for = GLASS_HOLDS
	_storm = storm
	_glass = ShaderMaterial.new()
	_glass.shader = GLASS
	_glass.set_shader_parameter("from_y", 1.3)
	for i in surface_materials.size():
		_body_mesh().set_surface_override_material(i, _glass)


func _body_mesh() -> MeshInstance3D:
	return $Model.find_children("*", "MeshInstance3D", true, false)[0]


func _wear_glass(delta: float) -> void:
	_glass_for -= delta
	_glass.set_shader_parameter("spread", clampf((GLASS_HOLDS - _glass_for) / 0.35, 0.0, 1.0))
	if _glass_for > 0.0:
		return
	for i in surface_materials.size():
		_body_mesh().set_surface_override_material(i, surface_materials[i])
	if not away:
		_storm.crack(global_position, rotation.y)
		scream()


## She falls to her knees, and stays there.
func kneel() -> void:
	shocked = 0.0
	still = true
	kneels = true
	velocity = Vector3.ZERO
	_enter(State.PATROL)
	_set_solid()
	_animations.play("Rise")
	_animations.seek(0.3, true)
	# Her long legs are under her: nobody sees that they go into the floor.
	create_tween().tween_property($Model, "position:y", -KNEELS, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


## All of the black on her turns to glass, and breaks. Who she was is told by scripts/bagakay/church.gd.
func break_open(storm: StormEffects) -> void:
	_put_glass_on(storm)
	await get_tree().create_timer(GLASS_HOLDS - 0.15, false).timeout
	if storm:
		storm.shatter(global_position, rotation.y)
	_glass_for = 0.0
	for i in surface_materials.size():
		_body_mesh().set_surface_override_material(i, surface_materials[i])
	kneels = false
	($Model as Node3D).position.y = 0.0
	go_away()


## Along these places, and gone at the last one.
func leave(along: Array[Vector3]) -> void:
	still = false
	shocked = 0.0
	_then = along.duplicate()
	leaves_to = _then.pop_front()
	_leaves_for = 0.0
	_enter(State.PATROL)
	_set_solid()


func _leave(delta: float) -> void:
	_move(_toward(leaves_to, 1.3), delta)
	_animate()
	_place_parts(delta)
	_leaves_for += delta
	if _flat_distance(leaves_to) < 1.2 and _then:
		leaves_to = _then.pop_front()
	elif _flat_distance(leaves_to) < 1.2 or _stuck > 5.0 or _leaves_for > GONE_AFTER:
		SharedHunters.act(self, "go_away")
		go_away()
		went.emit()


## Only seen, far off, and gone when he looks again.
func stand_there(at: Vector3, facing: float) -> void:
	turn_up(at, facing)
	still = true
	_set_solid()
	_animations.play("Idle")


## Bent over, and then all of it unfolds.
func rise() -> void:
	still = true
	_set_solid()
	_animations.speed_scale = 1.0
	_animations.play("Rise")
	_wake.play()


func _still() -> String:
	return "Rise" if _animations.current_animation == "Rise" and _animations.current_animation_position < 3.7 else "Idle"


func save_state() -> Dictionary:
	return {"dead": false}


func load_state(_state: Dictionary) -> void:
	pass
