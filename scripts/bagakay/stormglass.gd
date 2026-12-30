class_name Stormglass
extends Revolver
## The Stormglass SG-07, the lightning carbine of the user's video. It waits in a case in the park. A tap is one bolt, and
## whoever keeps his finger on the button gets a stream of them. Through the scope a held button is the big shot, which leaps
## from one of them to the next. Whoever dies of it turns to glass, see scripts/bagakay/infected.gd. It has the button of the revolver.

const STORM := "stormglass"
const CELL := 30
const BOLT := 1.4
const BOLT_REST := 0.13
## And while he holds the button.
const STREAM := 0.17
const BOLT_LOUD := 34.0
const BIG := 8.0
const BIG_TAKES := 5
const BIG_REST := 0.75
const BIG_LOUD := 60.0
## He holds the button so long before it begins, and then so long until it goes off, in s.
const HOLD_FROM := 0.28
const CHARGES := 0.85
## From the one it hits to those who stand near, in m, and what it does to them.
const LEAPS := 3.8
const LEAP := 3.2
const CELL_LOADS := 1.75
## Of those: the old cell is out, the new one is in, and it wakes.
const CELL_OUT := 0.35
const CELL_IN := 0.85
const CELL_HOME := 1.32
const CELL_AT := Vector3(0, 0.0, -0.145)
const TIP := Vector3(0, 0.137, -0.52)
const LOOK := preload("res://assets/bagakay/stormglass.gdshader")
const BODY := preload("res://assets/bagakay/stormglass.res")
const CELL_MESH := preload("res://assets/bagakay/stormglass_cell.res")
const ARC := preload("res://assets/bagakay/lightning.gdshader")

## With the core from the giant at the tower, scripts/bagakay/tower.gd.
const CORE_TAKES := 3
const CORE_CHARGES := 0.55

const NO_CELLS := "You have no more cells."

## The big shot costs less, and comes sooner.
var has_core := false

var _held := false
var _since := 0.0
var _charge := 0.0
var _hot := 0.0
var _power := 1.0
var _look := ShaderMaterial.new()
var _cell := MeshInstance3D.new()
var _model := Node3D.new()
var _arcs := MeshInstance3D.new()
var _steam: CPUParticles3D
var _storm: StormEffects


## How it looks, in his hands or in its case.
static func paint(clip := 1.0) -> ShaderMaterial:
	var look := ShaderMaterial.new()
	look.shader = LOOK
	look.set_shader_parameter("clip_scale", clip)
	return look


func _init() -> void:
	loaded = CELL


func _ready() -> void:
	_look = paint(0.35)
	var body := MeshInstance3D.new()
	body.mesh = BODY
	_cell.mesh = CELL_MESH
	_cell.position = CELL_AT
	var quad := QuadMesh.new()
	quad.size = Vector2(0.30, 0.055)
	quad.orientation = PlaneMesh.FACE_X
	_arcs.mesh = quad
	_arcs.position = Vector3(0, 0.137, -0.36)
	var arc := ShaderMaterial.new()
	arc.shader = ARC
	arc.set_shader_parameter("clip_scale", 0.35)
	arc.set_shader_parameter("core", 0.06)
	for one: MeshInstance3D in [body, _cell, _arcs]:
		one.material_override = arc if one == _arcs else _look
		one.layers = SurvivorBody.OWN_LAYER
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_model.add_child(one)
	_player.hands.bring(STORM, _model)
	super()
	name = "Stormglass"
	_light.light_color = Color(0.45, 0.85, 1.0)
	_shine.material_override.set_shader_parameter("bright", 0.0)
	_storm = StormEffects.it
	if _storm == null:
		_storm = StormEffects.new()
		add_child(_storm)
	_steam = _make_steam()


func rounds() -> int:
	return CELL


func charged_part() -> float:
	return _charge


func big_takes() -> int:
	return CORE_TAKES if has_core else BIG_TAKES


func kind() -> String:
	return STORM


func loaded_part() -> float:
	return 1.0 - clampf(_loads / CELL_LOADS, 0.0, 1.0)


func act(delta: float) -> void:
	_rest = maxf(0.0, _rest - delta)
	_asked -= delta
	if is_loading():
		_loads -= delta
		if _loads <= 0.0:
			var more := mini(CELL - loaded, spare)
			loaded += more
			spare -= more
	_aim(delta)
	if not can_act():
		_asked = 0.0
		_let_go()
		return
	if Input.is_action_just_pressed("shoot"):
		take_out()
		_asked = REMEMBERS
		_held = true
		_since = 0.0
	if not Input.is_action_pressed("shoot"):
		_let_go()
	if is_loading() or _rest > 0.0:
		return
	if _asked > 0.0:
		_asked = 0.0
		if loaded == 0:
			_player.hud.show_message("The cell is empty." if spare == 0 else "Loading.")
			Sounds.on(_player, "gun_click")
			_rest = REST
		else:
			_fire()
		return
	if not _held or loaded == 0:
		return
	_since += delta
	if not is_scoped() or loaded < big_takes():
		if _charge > 0.0:
			_let_go()
		# Small ones, as long as he holds it.
		if _since > HOLD_FROM:
			_fire()
			_rest = STREAM
	elif _since > HOLD_FROM:
		if _charge == 0.0:
			Sounds.on(_player, "storm_charge", -3.0)
		_charge = minf(1.0, _charge + delta / (CORE_CHARGES if has_core else CHARGES))
		if _charge >= 1.0:
			_fire_big()


func _let_go() -> void:
	_held = false
	if _charge > 0.0:
		_charge = 0.0
		Sounds.off(_player, "storm_charge")


## New ones from a cell he has found.
func add(count: int) -> void:
	spare += count
	if loaded == 0:
		_load()


func reload() -> void:
	if not can_reload() and not is_loading() and loaded < CELL:
		_player.hud.show_message(NO_CELLS)
	else:
		super()


func _load() -> void:
	_loads = CELL_LOADS
	_let_go()
	Sounds.on(_player, "storm_cell")
	_player.hands.play("cell")


## Where the bolts begin: the gun may be anywhere in his swing.
func _muzzle() -> Vector3:
	if _model.is_visible_in_tree():
		_light.global_position = _model.to_global(TIP)
	return _light.global_position


func _fire() -> void:
	loaded -= 1
	_rest = BOLT_REST
	_flashes = FLASH
	_light.light_energy = 2.2
	_light.visible = true
	Sounds.on(_player, "storm_bolt", -4.0)
	Settings.buzz(35)
	_player.hands.play("buzz")
	_player.jolt(Vector3(0.008, 0.004, 0.0))
	var eye := _player.head.global_position
	var ahead := -_player.head.global_basis.z
	var one := _aimed_at(eye, ahead, _helps())
	if one:
		_hit(one, BOLT * (Fight.HOME if one.hits_home(eye, ahead) else 1.0), false)
		_player.fight.has_hit(one)
	else:
		var wall := _ray(eye, eye + ahead * FAR)
		var end: Vector3 = wall.position if wall else eye + ahead * FAR
		_storm.bolt(_muzzle(), end, 0.30)
		if wall:
			_storm.spark(end)
		_tell_friends(end, false)
	LooseThings.it.heard(_player.global_position, BOLT_LOUD, one)
	_after_shot()


func _fire_big() -> void:
	loaded -= big_takes()
	_rest = BIG_REST
	_charge = 0.0
	_since = 0.0
	_flashes = FLASH * 2.5
	_light.light_energy = 6.0
	_light.visible = true
	_hot = 1.0
	Sounds.off(_player, "storm_charge")
	Sounds.on(_player, "storm_big")
	Settings.buzz(220)
	_player.hands.play("boom")
	_player.jolt(Vector3(0.07, 0.02, 0.0))
	var eye := _player.head.global_position
	var ahead := -_player.head.global_basis.z
	var one := _aimed_at(eye, ahead, _helps())
	if one:
		var from := one.middle()
		var near: Array[Hunter] = []
		for other: Hunter in _player.get_tree().get_nodes_in_group("hunters"):
			if other != one and other.can_be_hurt() and other.middle().distance_to(from) < LEAPS and _ray(from, other.middle()).is_empty():
				near.append(other)
		_hit(one, BIG, true)
		_player.fight.has_hit(one)
		for other in near:
			_storm.bolt(from, other.middle(), 0.35)
			_strike(other, LEAP, from, false)
	else:
		var wall := _ray(eye, eye + ahead * FAR)
		var end: Vector3 = wall.position if wall else eye + ahead * FAR
		_storm.bolt(_muzzle(), end, 0.7)
		_storm.ring(end, 0.8)
		_tell_friends(end, true)
	LooseThings.it.heard(_player.global_position, BIG_LOUD, one)
	_steam.restart()
	_after_shot()


func _hit(one: Hunter, much: float, big: bool) -> void:
	var at := one.met_at(_player.head.global_position, -_player.head.global_basis.z)
	_storm.bolt(_muzzle(), at, 0.7 if big else 0.30)
	_storm.spark(at)
	if big:
		_storm.ring(at, 0.8)
	_strike(one, much, _player.global_position, big)
	_tell_friends(at, big)


## Whoever knows what the storm does to him. In co-op the phone that has him does it.
func _strike(one: Hunter, much: float, from: Vector3, big: bool) -> void:
	if one.has_method("zapped"):
		one.call("zapped", much, from, big)
	else:
		one.hurt(much, from)


## They see where it went.
func _tell_friends(end: Vector3, big: bool) -> void:
	SharedWorld.tell(LooseThings.it, "storm_there", [_muzzle(), end, big])


func _after_shot() -> void:
	if loaded == 0 and spare > 0:
		_load()


func _process(delta: float) -> void:
	super(delta)
	if _player.frozen:
		_let_go()
	_hot = move_toward(_hot, 0.0, delta / 1.6)
	# The cell falls out, a new one comes up from below, and the light runs through all of it.
	var at := CELL_LOADS - _loads
	var wakes := 1.0
	if _loads > 0.0:
		var out := smoothstep(0.12, CELL_OUT, at)
		var back := smoothstep(CELL_IN, CELL_HOME, at)
		_cell.position = CELL_AT + Vector3(0.0, -0.45, 0.06) * (out if at < CELL_IN else 1.0 - back)
		_cell.visible = at < CELL_OUT or at > CELL_IN
		wakes = smoothstep(CELL_HOME, CELL_HOME + 0.25, at)
	else:
		_cell.position = CELL_AT
		_cell.visible = true
	_power = move_toward(_power, wakes if loaded > 0 or _loads > 0.0 else 0.0, delta * 8.0)
	if not _model.is_visible_in_tree():
		return
	var flash := clampf(_flashes / FLASH, 0.0, 1.0)
	_look.set_shader_parameter("power", _power)
	_look.set_shader_parameter("charge", maxf(_charge, _hot * 0.5))
	_look.set_shader_parameter("flash", flash)
	_look.set_shader_parameter("lit", clampf(_player.flashlight.light_energy / Hands.BRIGHT, 0.0, 1.2) if _player.flashlight.visible else 0.35)
	var arc: ShaderMaterial = _arcs.material_override
	_arcs.visible = _charge > 0.0 or _hot > 0.0 or flash > 0.0
	arc.set_shader_parameter("seed", floorf(Time.get_ticks_msec() / 45.0))
	arc.set_shader_parameter("strength", maxf(0.6 * flash, maxf(_charge * 1.4, _hot * 0.7)))


## It lets off steam after the big shot.
func _make_steam() -> CPUParticles3D:
	var some := CPUParticles3D.new()
	some.emitting = false
	some.one_shot = true
	some.amount = 14
	some.lifetime = 1.3
	some.explosiveness = 0.35
	some.direction = Vector3.UP
	some.spread = 14.0
	some.gravity = Vector3(0, 0.25, 0)
	some.initial_velocity_min = 0.16
	some.initial_velocity_max = 0.34
	some.scale_amount_min = 0.5
	some.scale_amount_max = 1.2
	var grows := Curve.new()
	grows.add_point(Vector2(0, 0.25))
	grows.add_point(Vector2(1, 1))
	some.scale_amount_curve = grows
	var fades := Gradient.new()
	fades.set_color(0, Color(0.75, 0.90, 0.95, 0.20))
	fades.set_color(1, Color(0.75, 0.90, 0.95, 0.0))
	some.color_ramp = fades
	var puff := QuadMesh.new()
	puff.size = Vector2(0.10, 0.10)
	var soft := StandardMaterial3D.new()
	soft.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	soft.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	soft.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	soft.vertex_color_use_as_albedo = true
	soft.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	soft.disable_fog = true
	var round_one := GradientTexture2D.new()
	round_one.fill = GradientTexture2D.FILL_RADIAL
	round_one.fill_from = Vector2(0.5, 0.5)
	round_one.fill_to = Vector2(0.5, 0.0)
	round_one.width = 32
	round_one.height = 32
	round_one.gradient = Gradient.new()
	round_one.gradient.set_color(0, Color.WHITE)
	round_one.gradient.set_color(1, Color(1, 1, 1, 0))
	soft.albedo_texture = round_one
	puff.material = soft
	some.mesh = puff
	some.layers = SurvivorBody.OWN_LAYER
	some.position = Vector3(0, 0.17, -0.44)
	_model.add_child(some)
	return some
