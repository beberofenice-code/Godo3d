class_name HotCoffee
extends MeshInstance3D
## What a kettle spits. It flies slowly enough to step aside.

const SPEED := 8.5
const FALLS := 5.0
const HITS := 0.48
const LASTS := 2.5
const SPLASH := preload("res://assets/characters/kettle/sounds/splash.wav")

var player: Player

var _speed := Vector3.ZERO
var _since := 0.0


static func spit(to: Node, player: Player, from: Vector3, at: Vector3) -> void:
	var one := HotCoffee.new()
	one.player = player
	var time := from.distance_to(at) / SPEED
	one._speed = (at - from) / time + Vector3.UP * FALLS * time / 2.0
	to.add_child(one)
	one.global_position = from


func _ready() -> void:
	var ball := SphereMesh.new()
	ball.radius = 0.10
	ball.height = 0.22
	ball.radial_segments = 8
	ball.rings = 5
	mesh = ball
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("5a2c10")
	paint.emission_enabled = true
	paint.emission = Color("7a3a0c")
	paint.roughness = 0.2
	material_override = paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var smoke := Puffs.make(Color(0.9, 0.86, 0.8, 0.4), 10, 0.28, 0.45)
	add_child(smoke)
	smoke.emitting = true


func _physics_process(delta: float) -> void:
	_since += delta
	_speed.y -= FALLS * delta
	var from := global_position
	var to := from + _speed * delta
	var low := player.global_position + Vector3.UP * 0.2
	var ends := Geometry3D.get_closest_points_between_segments(from, to, low, player.head.global_position)
	if ends[0].distance_to(ends[1]) < HITS and not player.is_away():
		player.bite(from - _speed)
		_splash(from)
		return
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
	if hit or _since > LASTS:
		_splash(hit.position + hit.normal * 0.05 if hit else to)
		return
	global_position = to


func _splash(at: Vector3) -> void:
	var sound := AudioStreamPlayer3D.new()
	sound.stream = SPLASH
	sound.bus = &"SFX"
	sound.unit_size = 6.0
	get_parent().add_child(sound)
	sound.global_position = at
	sound.finished.connect(sound.queue_free)
	sound.play()
	LooseThings.it.burst(at, false)
	Puffs.burst(get_parent(), at, Color(0.9, 0.86, 0.8, 0.5), 8, 0.5, 0.7, 1.0)
	queue_free()
