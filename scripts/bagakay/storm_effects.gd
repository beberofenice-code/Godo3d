class_name StormEffects
extends Node3D
## What the Stormglass leaves in the air: bolts, sparks, rings, and the splinters of whoever turned to glass. All of it is
## made once and used again, so that nothing is built in the middle of a fight.

const ARC := preload("res://assets/bagakay/lightning.gdshader")
const RING := preload("res://assets/bagakay/ring.gdshader")
const SHARDS := preload("res://assets/bagakay/shards.gdshader")
const BREAKS := preload("res://assets/bagakay/sounds/storm_shatter.wav")
const BOLTS := 5
const AT_ONCE := 4
const SPLINTERS := 170
const BOLT_LASTS := 0.16
const RING_LASTS := 0.75
const SPLINTERS_LAST := 1.5
const BANNER_LASTS := 1.1
const FONT := preload("res://assets/menu/fonts/barlow_condensed_600.woff2")

## Of the level: there is one for all guns, and a friend's shots are seen in it too.
static var it: StormEffects

var broken := 0

var _bolts: Array[MeshInstance3D] = []
var _rings: Array[MeshInstance3D] = []
var _heaps: Array[MultiMeshInstance3D] = []
var _voices: Array[AudioStreamPlayer3D] = []
## Node -> [age in s, how long it lasts].
var _runs := {}
var _next := {"bolt": 0, "ring": 0, "heap": 0}
var _sparks := CPUParticles3D.new()
var _light := OmniLight3D.new()
var _banner := PanelContainer.new()
var _shown := 0.0


func _enter_tree() -> void:
	it = self


func _exit_tree() -> void:
	if it == self:
		it = null


func _ready() -> void:
	name = "StormEffects"
	var strip := QuadMesh.new()
	strip.size = Vector2.ONE
	for i in BOLTS:
		_bolts.append(_part(strip, ARC))
	for i in AT_ONCE * 2:
		var flat := PlaneMesh.new()
		flat.size = Vector2(2, 2)
		var facing := QuadMesh.new()
		facing.size = Vector2(2, 2)
		var one := _part(flat if i % 2 else facing, RING)
		(one.material_override as ShaderMaterial).set_shader_parameter("faces", 0.0 if i % 2 else 1.0)
		_rings.append(one)
	var many := _splinters()
	for i in AT_ONCE:
		var one := MultiMeshInstance3D.new()
		one.multimesh = many
		one.custom_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 5, 6))
		var look := ShaderMaterial.new()
		look.shader = SHARDS
		look.set_shader_parameter("lasts", SPLINTERS_LAST)
		one.material_override = look
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		one.visible = false
		add_child(one)
		_heaps.append(one)
		var voice := AudioStreamPlayer3D.new()
		voice.stream = BREAKS
		voice.bus = &"SFX"
		voice.unit_size = 9.0
		voice.max_distance = 60.0
		add_child(voice)
		_voices.append(voice)
	_light.light_color = Color(0.45, 0.88, 1.0)
	_light.omni_range = 7.0
	_light.shadow_enabled = false
	_light.visible = false
	add_child(_light)
	_make_sparks()
	_make_banner()


func _part(mesh: Mesh, shader: Shader) -> MeshInstance3D:
	var one := MeshInstance3D.new()
	one.mesh = mesh
	var look := ShaderMaterial.new()
	look.shader = shader
	one.material_override = look
	one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	one.visible = false
	add_child(one)
	return one


## Splinters in the shape of somebody who stands there.
func _splinters() -> MultiMesh:
	var chip := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.022, -0.016, 0), Vector3(0.026, -0.008, 0), Vector3(-0.004, 0.034, 0)])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK])
	chip.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = chip
	many.instance_count = SPLINTERS
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	for i in SPLINTERS:
		var high := dice.randf_range(0.05, 1.78)
		var wide := 0.10 if high > 1.5 else 0.24 if high > 0.85 else 0.16
		var way := Vector2.from_angle(dice.randf() * TAU) * sqrt(dice.randf())
		var turn := Basis.from_euler(Vector3(dice.randf(), dice.randf(), dice.randf()) * TAU).scaled(Vector3.ONE * dice.randf_range(0.5, 1.7))
		many.set_instance_transform(i, Transform3D(turn, Vector3(way.x * wide, high, way.y * wide)))
		many.set_instance_custom_data(i, Color(0.5 + way.x * 0.45, dice.randf_range(0.25, 1.0), 0.5 + way.y * 0.45, dice.randf()))
	return many


func _make_sparks() -> void:
	_sparks.emitting = false
	_sparks.one_shot = true
	_sparks.explosiveness = 1.0
	_sparks.amount = 14
	_sparks.lifetime = 0.4
	_sparks.direction = Vector3.UP
	_sparks.spread = 180.0
	_sparks.initial_velocity_min = 1.5
	_sparks.initial_velocity_max = 4.0
	_sparks.scale_amount_min = 0.5
	var dot := BoxMesh.new()
	dot.size = Vector3(0.012, 0.012, 0.05)
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.albedo_color = Color(0.75, 0.97, 1.0)
	dot.material = look
	_sparks.mesh = dot
	add_child(_sparks)


## SHATTERED, for a moment, as in the video.
func _make_banner() -> void:
	var screen := CanvasLayer.new()
	screen.layer = 1
	add_child(screen)
	var box := StyleBoxFlat.new()
	box.bg_color = Color("090c10e0")
	box.border_color = Color("f08a3c")
	box.border_width_bottom = 2
	box.skew = Vector2(-0.35, 0)
	box.set_content_margin_all(4)
	box.content_margin_left = 34
	box.content_margin_right = 34
	_banner.add_theme_stylebox_override("panel", box)
	var text := Label.new()
	text.text = "SHATTERED"
	text.add_theme_font_override("font", FONT)
	text.add_theme_font_size_override("font_size", 28)
	text.add_theme_color_override("font_color", Color("eef9ff"))
	_banner.add_child(text)
	_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_banner.offset_top = 132
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.visible = false
	screen.add_child(_banner)


func _take(from: Array, kind: String, lasts: float) -> GeometryInstance3D:
	var one: GeometryInstance3D = from[_next[kind]]
	_next[kind] = (_next[kind] + 1) % from.size()
	one.visible = true
	_runs[one] = [0.0, lasts]
	(one.material_override as ShaderMaterial).set_shader_parameter("age", 0.0)
	return one


## From here to there, so wide, in m.
func bolt(from: Vector3, to: Vector3, wide: float, lasts := BOLT_LASTS) -> void:
	var one := _take(_bolts, "bolt", lasts)
	var along := to - from
	if along.length() < 0.05:
		one.visible = false
		return
	var eye := get_viewport().get_camera_3d().global_position
	var up := along.cross((from + to) / 2.0 - eye)
	up = up.normalized() if up.length() > 0.001 else along.cross(Vector3.RIGHT).normalized()
	one.global_transform = Transform3D(Basis(along, up * wide * 2.0, along.normalized().cross(up)), (from + to) / 2.0)
	var look: ShaderMaterial = one.material_override
	look.set_shader_parameter("seed", randf() * 90.0)
	look.set_shader_parameter("bends", clampf(along.length() * 1.4, 3.0, 22.0))


func spark(at: Vector3) -> void:
	_sparks.global_position = at
	_sparks.restart()


## One that looks at him.
func ring(at: Vector3, size: float) -> void:
	_run_ring(0, at, size, 0.6)


func _run_ring(flat: int, at: Vector3, size: float, glow: float) -> void:
	if _next.ring % 2 != flat:
		_next.ring = (_next.ring + 1) % _rings.size()
	var one := _take(_rings, "ring", RING_LASTS)
	one.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * size), at)
	(one.material_override as ShaderMaterial).set_shader_parameter("glow", glow)


## Somebody of glass breaks, here on the ground: splinters, a bolt out of the sky, and two rings.
func shatter(at: Vector3, facing: float) -> void:
	broken += 1
	var voice := _voices[_next.heap]
	var heap := _take(_heaps, "heap", SPLINTERS_LAST)
	heap.global_transform = Transform3D(Basis(Vector3.UP, facing), at)
	voice.global_position = at + Vector3.UP
	voice.pitch_scale = randf_range(0.93, 1.07)
	voice.play()
	bolt(at + Vector3.UP * 11.0, at, 0.9, 0.30)
	_run_ring(0, at + Vector3.UP, 1.5, 1.0)
	_run_ring(1, at + Vector3.UP * 0.04, 2.4, 0.0)
	_light.global_position = at + Vector3.UP * 1.2
	_light.light_energy = 5.0
	_light.visible = true
	_shown = BANNER_LASTS
	_banner.visible = true


## Only the glass comes off, and she is still there.
func crack(at: Vector3, facing: float) -> void:
	var heap := _take(_heaps, "heap", SPLINTERS_LAST)
	heap.global_transform = Transform3D(Basis(Vector3.UP, facing).scaled(Vector3(1.3, 1.35, 1.3)), at)
	_voices[0].global_position = at + Vector3.UP
	_voices[0].pitch_scale = 0.75
	_voices[0].play()


func _process(delta: float) -> void:
	for one: GeometryInstance3D in _runs.keys():
		var run: Array = _runs[one]
		run[0] += delta
		if run[0] >= run[1]:
			one.visible = false
			_runs.erase(one)
		else:
			(one.material_override as ShaderMaterial).set_shader_parameter("age", run[0] / run[1])
	if _light.visible:
		_light.light_energy -= delta * 12.0
		_light.visible = _light.light_energy > 0.0
	if _shown > 0.0:
		_shown -= delta
		_banner.modulate.a = clampf(_shown / 0.35, 0.0, 1.0)
		_banner.visible = _shown > 0.0
