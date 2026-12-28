class_name Puffs
extends CPUParticles3D
## Soft clouds that face the camera: steam, dust, frost and flames. They stop and go by themselves.

static var _round: GradientTexture2D

## The first pictures of it would be a black disc: nothing of it has come yet. It shows itself after these.
var _hides := 0


static func make(color: Color, count: int, size: float, lives: float) -> Puffs:
	if _round == null:
		_round = GradientTexture2D.new()
		_round.width = 64
		_round.height = 64
		_round.fill = GradientTexture2D.FILL_RADIAL
		_round.fill_from = Vector2(0.5, 0.5)
		_round.fill_to = Vector2(1.0, 0.5)
		var soft := Gradient.new()
		soft.set_color(0, Color(1, 1, 1, 1))
		soft.set_color(1, Color(1, 1, 1, 0))
		_round.gradient = soft
	var one := Puffs.new()
	one.emitting = false
	one.amount = count
	one.lifetime = lives
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	# Without this the ones that have not come yet are not nothing, but a black disc in the middle.
	paint.billboard_keep_scale = true
	paint.vertex_color_use_as_albedo = true
	paint.albedo_texture = _round
	paint.disable_receive_shadows = true
	quad.material = paint
	one.mesh = quad
	one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	one.gravity = Vector3.ZERO
	one.scale_amount_min = 0.8
	one.scale_amount_max = 1.6
	var grows := Curve.new()
	grows.add_point(Vector2(0, 0.35))
	grows.add_point(Vector2(1, 1))
	one.scale_amount_curve = grows
	var fades := Gradient.new()
	fades.set_color(0, color)
	fades.set_color(1, Color(color, 0.0))
	one.color_ramp = fades
	return one


func _ready() -> void:
	visibility_changed.connect(_hide_first)
	_hide_first()


## Also whenever its floor has been out of sight.
func _hide_first() -> void:
	_hides = 2
	layers = 0
	set_process(true)


func _process(_delta: float) -> void:
	if not emitting or not is_visible_in_tree():
		return
	_hides -= 1
	if _hides <= 0:
		layers = 1
		set_process(false)


## Out along this way, so fast.
func blow(way: Vector3, spread_deg: float, speed: float) -> Puffs:
	direction = way
	spread = spread_deg
	initial_velocity_min = speed * 0.6
	initial_velocity_max = speed
	return self


## All of it at once, there, and then it is gone.
static func burst(to: Node, at: Vector3, color: Color, count: int, size: float, lives: float, speed: float) -> void:
	var one := make(color, count, size, lives).blow(Vector3.UP, 90.0, speed)
	one.one_shot = true
	one.explosiveness = 0.95
	to.add_child(one)
	one.global_position = at
	one.emitting = true
	one.get_tree().create_timer(lives + 0.3, false).timeout.connect(one.queue_free)
