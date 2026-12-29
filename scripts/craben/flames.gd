class_name Flames
extends Node3D
## Where a burning bottle breaks, everything within two meters burns for a while, Harry too. A kettle bursts of it.

const WIDE := 2.0
const HURTS_AT_ONCE := 5.0
const HURTS := 1.5
const EVERY := 1.0
const BURNS := 3.4
## Tongues of fire: how far from the middle and how high, in m.
const TONGUES: Array[Vector2] = [Vector2(0.0, 1.25), Vector2(0.38, 0.95), Vector2(0.45, 1.05), Vector2(0.55, 0.75), Vector2(0.85, 0.62), Vector2(0.95, 0.7), Vector2(1.05, 0.5), Vector2(1.2, 0.42), Vector2(1.3, 0.5)]
const COLORS: Array[Color] = [Color(1.0, 0.42, 0.08), Color(1.0, 0.62, 0.14), Color(1.0, 0.84, 0.34)]

static var _paints: Array[StandardMaterial3D] = []

var player: Player

var _since := 0.0
var _next := 0.0
var _light := OmniLight3D.new()
var _tongues: Array[Node3D] = []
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
	for i in TONGUES.size():
		_tongues.append(_tongue(i))
	_light.light_color = Color(1.0, 0.6, 0.22)
	_light.omni_range = 7.0
	_light.position.y = 0.8
	add_child(_light)


func _physics_process(delta: float) -> void:
	_since += delta
	_light.light_energy = 2.4 * clampf((BURNS - _since) * 1.5, 0.0, 1.0) * (0.8 + 0.2 * sin(_since * 31.0))
	var high := smoothstep(0.0, 0.15, _since) * smoothstep(BURNS, BURNS - 0.8, _since)
	for i in _tongues.size():
		var licks := sin(_since * (13.0 + i * 1.7) + i * 2.1)
		_tongues[i].scale = Vector3(1.0 - 0.12 * licks, 0.8 + 0.28 * licks, 1.0 - 0.12 * licks) * maxf(high, 0.01)
		_tongues[i].rotation = Vector3(0.16 * sin(_since * 9.0 + i), i * 1.3, 0.16 * cos(_since * 7.0 + i * 2.0))
	if _since >= _next and _since < BURNS - 0.4:
		_burn(HURTS_AT_ONCE if _next == 0.0 else HURTS)
		_next += EVERY
	if _since > BURNS - 0.6:
		_fire.emitting = false
	if _since > BURNS + 0.6:
		queue_free()


## Red at the tip, light at the foot.
func _tongue(which: int) -> Node3D:
	if _paints.is_empty():
		for color in COLORS:
			var paint := StandardMaterial3D.new()
			paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			paint.albedo_color = color
			_paints.append(paint)
	var all := Node3D.new()
	var from := TONGUES[which]
	all.position = Vector3(from.x, 0.0, 0.0).rotated(Vector3.UP, which * 2.4)
	for k in COLORS.size():
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = from.y * (0.17 + 0.035 * k)
		cone.height = from.y * (1.0 - 0.30 * k)
		cone.radial_segments = 6
		cone.rings = 0
		cone.material = _paints[k]
		var one := MeshInstance3D.new()
		one.mesh = cone
		one.position = Vector3(0, cone.height / 2.0, 0)
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		all.add_child(one)
	add_child(all)
	return all


func _burn(much: float) -> void:
	for one: Hunter in get_tree().get_nodes_in_group("hunters"):
		if not one.puppet and one.can_be_hurt() and _near(one.global_position):
			one.hurt(much, global_position + Vector3(0, 0, 0.01))
	if _near(player.global_position) and (_next == 0.0 or fmod(_next, 2.0) == 0.0):
		player.bite(global_position)


func _near(at: Vector3) -> bool:
	return Vector2(at.x - global_position.x, at.z - global_position.z).length() < WIDE and absf(at.y - global_position.y) < 2.2
