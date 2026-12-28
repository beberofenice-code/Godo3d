class_name Flames
extends Node3D
## Where a burning bottle breaks, everything within two meters burns for a while, Harry too. A kettle bursts of it.

const WIDE := 2.0
const HURTS_AT_ONCE := 5.0
const HURTS := 1.5
const EVERY := 1.0
const BURNS := 3.4

var player: Player

var _since := 0.0
var _next := 0.0
var _light := OmniLight3D.new()
var _fire := Puffs.make(Color(1.0, 0.55, 0.14, 0.85), 26, 0.75, 0.7)


static func light(to: Node, player: Player, at: Vector3) -> void:
	var one := Flames.new()
	one.player = player
	to.add_child(one)
	one.global_position = at


func _ready() -> void:
	add_to_group("flames")
	Sounds.at(self, "fire_burst", Vector3.ZERO, 2.0, 45.0)
	_fire.blow(Vector3.UP, 20.0, 1.9)
	_fire.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_fire.emission_sphere_radius = 0.8
	add_child(_fire)
	_fire.emitting = true
	_light.light_color = Color(1.0, 0.6, 0.22)
	_light.omni_range = 7.0
	_light.position.y = 0.8
	add_child(_light)


func _physics_process(delta: float) -> void:
	_since += delta
	_light.light_energy = 2.4 * clampf((BURNS - _since) * 1.5, 0.0, 1.0) * (0.8 + 0.2 * sin(_since * 31.0))
	if _since >= _next and _since < BURNS - 0.4:
		_burn(HURTS_AT_ONCE if _next == 0.0 else HURTS)
		_next += EVERY
	if _since > BURNS - 0.6:
		_fire.emitting = false
	if _since > BURNS + 0.6:
		queue_free()


func _burn(much: float) -> void:
	for one: Hunter in get_tree().get_nodes_in_group("hunters"):
		if one.can_be_hurt() and _near(one.global_position):
			one.hurt(much, global_position + Vector3(0, 0, 0.01))
	if _near(player.global_position) and (_next == 0.0 or fmod(_next, 2.0) == 0.0):
		player.bite(global_position)


func _near(at: Vector3) -> bool:
	return Vector2(at.x - global_position.x, at.z - global_position.z).length() < WIDE and absf(at.y - global_position.y) < 2.2
