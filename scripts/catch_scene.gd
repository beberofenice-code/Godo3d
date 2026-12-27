class_name CatchScene
extends CanvasLayer
## The second and a half between being caught and the black screen, sheets characters/01, 03 and 04:
##   LAMP: Dr. Jose lifts him up, and his head lamp shines in his face until there is only light.
##   HANDS: the nurse looks at him, and her hands close over his eyes.
##   HOLE: the stalker hangs before him with its head down, and takes him up through the ceiling.
##   COLD_HANDS and VEINS: whatever has no face to show, in the morgue and in the crawl gap.
## With a knife or a pipe on him he can tear himself loose from the first three, once until the next lantern: at the
## beginning of the scene everything stands still for a few seconds, and he has to tap fast enough, anywhere on the screen.
## In co-op he goes down instead, see scripts/net/rescue.gd.

enum Kind { LAMP, HANDS, HOLE, COLD_HANDS, VEINS }

const LASTS := {Kind.LAMP: 1.45, Kind.HANDS: 1.5, Kind.HOLE: 1.35, Kind.COLD_HANDS: 0.95, Kind.VEINS: 1.0}
## How near its face comes, in m along the floor. It turns up on a side where there is room for it.
const NEAR := {Kind.LAMP: 0.72, Kind.HANDS: 0.68, Kind.HOLE: 0.62}
const SIDES: Array[float] = [0.0, 0.6, -0.6, 1.2, -1.2, 1.9, -1.9, PI]
const SHOULDERS := 0.4
## His view whips round to it in about so many seconds.
const WHIPS := 0.07
## How high Dr. Jose lifts his eyes, and how far below the ceiling the way up ends.
const LIFTED := 1.8
const UNDER_CEILING := 0.28

const SKIN := Color("8b9a96")
const SKIN_EDGE := Color("1d2625")
const NAIL := Color("3a302c")
const COLD := Color("5d7079")
const VEIN := Color("220609")
const VEIN_WET := Color("6d1218")
const LAMP_LIGHT := Color("e4f1ff")

const STING := preload("res://assets/sounds/fright.wav")

## The struggle. It begins so far into the scene, and lasts so long, in s. Each tap fills the ring by so much, and it runs
## out by so much a second. Three taps a second are enough on NORMAL, two and a half on EASY, four on HARD.
const HOLDS_AT := 0.24
const STRUGGLE := 4.5
const STARTS_AT := 0.2
const TAP := 0.12
const RUNS_OUT := 0.17
const TURNS_BACK := 0.35
const RING := 74.0
const RED := Color("d93829")
const INK := Color("eef3f8")
const FONT := preload("res://assets/menu/fonts/barlow_condensed_600.woff2")

var kind := Kind.LAMP
## He got away.
var freed := false
## In the struggle: how full the ring is, and how long he still has.
var struggling := false
var force := 0.0
var time_left := 0.0
## 0 when it begins, 1 when it goes black.
var done := 0.0

var _player: Player
var _by: Hunter
var _since := 0.0
var _runs := false
var _lift_from := 0.0
var _climbs := 0.0
var _feet := Vector3.ZERO
var _calm := 0.0
var _glow: GradientTexture2D
var _weapon := {}
var _pace := 1.0
var _pushed := 0.0
## Where he was looking when it took him.
var _faced := 0.0

var _over := Control.new()
var _sting := AudioStreamPlayer.new()
## Of the same kind as his lamp, so that a phone has nothing new to prepare.
var _light := SpotLight3D.new()


## by: who has caught him, if it can show itself.
func play(what: Kind, player: Player, by: Hunter) -> void:
	kind = what
	_player = player
	_by = by
	_calm = Settings.value("less_bob")
	layer = player.hud.layer + 1
	_over.set_anchors_preset(Control.PRESET_FULL_RECT)
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.draw.connect(_draw_over)
	add_child(_over)
	_sting.stream = STING
	_sting.bus = &"SFX"
	add_child(_sting)
	player.frozen = true
	player.velocity = Vector3.ZERO
	player.hud.visible = false
	player.heart.fear = 1.0
	_feet = player.global_position
	_lift_from = player.head.position.y
	_faced = player.rotation.y
	if by:
		_put_before_him()
		# Whoever holds him, he sees it. Also with his lamp off.
		_light.light_color = Color("cfe0ea")
		_light.light_energy = 0.7
		_light.spot_range = 2.6
		_light.spot_angle = 55.0
		player.head.add_child(_light)
		_light.position = Vector3(0.25, 0.1, 0.0)
		if not Network.in_match() and by.can_lose_him():
			_weapon = player.fight.to_break_free()
	_sting.play()
	Settings.buzz(400)
	player.jolt(Vector3(0.09, 0.0, 0.1 if randf() < 0.5 else -0.1))
	_runs = true
	while _since < LASTS[kind] and not freed:
		await get_tree().physics_frame
	_runs = false
	_light.queue_free()
	player.hud.visible = true


func _physics_process(delta: float) -> void:
	if not _runs:
		return
	if struggling:
		_struggle(delta)
	else:
		_since += delta
		if _weapon and _since >= HOLDS_AT * LASTS[kind]:
			_begin_struggle()
	if freed:
		return
	done = clampf(_since / LASTS[kind], 0.0, 1.0)
	match kind:
		Kind.LAMP:
			_player.head.position.y = lerpf(_lift_from, LIFTED, smoothstep(0.1, 0.55, done))
		Kind.HOLE:
			_player.global_position = _feet + Vector3.UP * _climbs * pow(smoothstep(0.3, 1.0, done), 1.4)
			(_by as Stalker).hang_before(_face_wanted(), _player.global_position)
		Kind.COLD_HANDS, Kind.VEINS:
			# Pulled backward.
			_player.head.rotation.x = lerp_angle(_player.head.rotation.x, 0.5 * (1.0 - _calm), 1.0 - exp(-3.0 * delta))
	if _by:
		_look_at_it(delta)
	if _by is Jose:
		_by.sway(sin(_since * 23.0) * 0.012 * (1.0 - _calm))
	_over.queue_redraw()


# ---------------------------------------------------------------- tearing himself loose

func _begin_struggle() -> void:
	struggling = true
	force = STARTS_AT
	time_left = STRUGGLE
	_pace = _by._animations.speed_scale
	_by._animations.speed_scale = 0.0


func _struggle(delta: float) -> void:
	time_left -= delta
	_pushed = maxf(0.0, _pushed - delta * 6.0)
	force = maxf(0.0, force - RUNS_OUT * Difficulty.of("tough") * delta)
	if time_left > 0.0:
		return
	# Too weak. The scene goes on.
	struggling = false
	_weapon = {}
	_by._animations.speed_scale = _pace


## One tap.
func push() -> void:
	if not struggling:
		return
	force += TAP
	_pushed = 1.0
	Settings.buzz(25)
	_player.jolt(Vector3(0.02, 0.0, 0.05 if randf() < 0.5 else -0.05) * (1.0 - _calm))
	if force >= 1.0:
		_tear_loose()


func _tear_loose() -> void:
	struggling = false
	freed = true
	var info: Dictionary = Arms.KINDS[_weapon.kind]
	var eye := _player.head.global_position
	var at := eye.lerp(_by.face(), 0.7)
	_player.fight.break_free(_weapon)
	_player.global_position = _feet
	_player.head.position.y = _lift_from
	_player.rest()
	_player.heart.fear = 1.0
	_by.lose_him()
	LooseThings.it.burst(at, false)
	LooseThings.it.sound("hit", at, 4.0)
	LooseThings.it.sound("clink", at)
	Settings.buzz(250)
	_player.hud.show_message("%s You are loose. RUN! It works only once until the next lantern." % info.breaks)
	_player.frozen = false
	# On the way he was going.
	var turn := _player.create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_SINE)
	turn.tween_property(_player, "rotation:y", _player.rotation.y + angle_difference(_player.rotation.y, _faced), TURNS_BACK)
	turn.tween_property(_player.head, "rotation:x", 0.0, TURNS_BACK)


func _input(event: InputEvent) -> void:
	if not struggling:
		return
	var is_tap: bool = event is InputEventScreenTouch and event.pressed
	if not is_tap and not DisplayServer.is_touchscreen_available():
		is_tap = event is InputEventMouseButton and event.pressed
	if not is_tap and event is InputEventKey:
		is_tap = event.pressed and not event.is_echo() and (event.is_action("interact") or event.is_action("jump") or event.is_action("attack"))
	if is_tap:
		get_viewport().set_input_as_handled()
		push()


## A ring that fills round his weapon, and what to do.
func _draw_struggle(size: Vector2) -> void:
	var at := Vector2(size.x / 2.0, size.y * 0.7)
	var big := RING * (1.0 + 0.1 * _pushed)
	_over.draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.0, 0.0, 0.25))
	_over.draw_circle(at, big + 12.0, Color(0.03, 0.04, 0.055, 0.82))
	_over.draw_arc(at, big, 0.0, TAU, 64, Color(INK, 0.18), 13.0, true)
	_over.draw_arc(at, big, -PI / 2.0, -PI / 2.0 + TAU * clampf(force, 0.0, 1.0), 64, RED, 13.0, true)
	var icon: Texture2D = Arms.KINDS[_weapon.kind].icon
	var fit := icon.get_size() * big * 1.05 / maxf(icon.get_width(), icon.get_height())
	_over.draw_texture_rect(icon, Rect2(at - fit / 2.0, fit), false)
	var says := "TAP FAST TO BREAK FREE" if DisplayServer.is_touchscreen_available() else "PRESS E FAST TO BREAK FREE"
	var beat := 0.72 + 0.28 * absf(sin(time_left * 9.0))
	_write(says, at + Vector2(0, big + 58.0), 40, Color(INK, beat))
	var wide := 300.0
	_over.draw_rect(Rect2(at + Vector2(-wide / 2.0, big + 74.0), Vector2(wide, 6.0)), Color(INK, 0.2))
	_over.draw_rect(Rect2(at + Vector2(-wide / 2.0, big + 74.0), Vector2(wide * clampf(time_left / STRUGGLE, 0.0, 1.0), 6.0)), INK)


func _write(text: String, at: Vector2, big: int, color: Color) -> void:
	var from := at - Vector2(FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x / 2.0, 0.0)
	_over.draw_string_outline(FONT, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, 12, Color(0, 0, 0, 0.85))
	_over.draw_string(FONT, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, color)


## In front of his eyes, on the side it came from if there is room.
func _put_before_him() -> void:
	var to := _by.global_position - _player.global_position
	to.y = 0.0
	if to.length() < 0.2 or to.length() > 3.0:
		to = -_player.global_basis.z
	to = to.normalized()
	var eye := _player.head.global_position
	for side in SIDES:
		var way := to.rotated(Vector3.UP, side)
		if _by._clear(eye, eye + way * (NEAR[kind] + SHOULDERS)):
			to = way
			break
	_by.hold(_player.global_position + to * NEAR[kind], atan2(to.x, to.z))
	if kind == Kind.HOLE:
		var over: float = (_by as Stalker).ceiling_over(_feet)
		_climbs = maxf(0.3, over - UNDER_CEILING - _lift_from)
		(_by as Stalker).hang_before(_face_wanted(), _player.global_position)


## Where the face of the stalker is to be: before his eyes, a little above them.
func _face_wanted() -> Vector3:
	var at := _by.global_position
	return Vector3(at.x, _player.head.global_position.y + 0.06, at.z)


func _look_at_it(delta: float) -> void:
	var to := _by.face() - _player.head.global_position
	var quick := 1.0 - exp(-delta / WHIPS)
	_player.rotation.y = lerp_angle(_player.rotation.y, atan2(-to.x, -to.z), quick)
	_player.head.rotation.x = lerp_angle(_player.head.rotation.x, atan2(to.y, Vector2(to.x, to.z).length()), quick)


# ---------------------------------------------------------------- over the picture

func _draw_over() -> void:
	var size := _over.size
	match kind:
		Kind.LAMP:
			_draw_glare(size)
		Kind.HANDS:
			_draw_hands(size, smoothstep(0.4, 0.95, done), SKIN)
		Kind.COLD_HANDS:
			_draw_hands(size, smoothstep(0.05, 0.92, done), COLD)
		Kind.VEINS:
			_draw_veins(size, smoothstep(0.0, 0.95, done))
		Kind.HOLE:
			_over.draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, smoothstep(0.72, 1.0, done)))
	if struggling:
		_draw_struggle(size)


func _draw_glare(size: Vector2) -> void:
	if _glow == null:
		_glow = GradientTexture2D.new()
		_glow.gradient = Gradient.new()
		_glow.gradient.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
		_glow.gradient.colors = PackedColorArray([LAMP_LIGHT, Color(LAMP_LIGHT, 0.75), Color(LAMP_LIGHT, 0.0)])
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1.0, 0.5)
		_glow.width = 128
		_glow.height = 128
	var eyes := _over.get_viewport().get_camera_3d()
	var at := size / 2.0
	var lamp := (_by as Jose).lamp_at()
	if not eyes.is_position_behind(lamp):
		at = eyes.unproject_position(lamp)
	var wide := size.x * lerpf(0.12, 2.6, pow(smoothstep(0.25, 0.92, done), 2.2))
	_over.draw_texture_rect(_glow, Rect2(at - Vector2.ONE * wide / 2.0, Vector2.ONE * wide), false, Color(1, 1, 1, smoothstep(0.1, 0.5, done)))
	_over.draw_rect(Rect2(Vector2.ZERO, size), Color(LAMP_LIGHT, smoothstep(0.72, 0.93, done)))
	if done > 0.94:
		_over.draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)


## Two hands from both sides. close: 0 out of the picture, 1 shut.
func _draw_hands(size: Vector2, close: float, skin: Color) -> void:
	if close <= 0.0:
		return
	var high := size.y
	for side: float in [-1.0, 1.0]:
		var edge := size.x / 2.0 + side * size.x / 2.0
		# From the wrist, far outside, to past the middle.
		var reach := lerpf(-0.15, 0.62, close) * size.x
		var palm := Vector2(edge - side * (reach - 0.44 * high), high * (0.55 + 0.04 * side))
		_over.draw_circle(palm + Vector2(side * high * 0.36, high * 0.02), high * 0.6, SKIN_EDGE)
		_over.draw_circle(palm + Vector2(side * high * 0.385, high * 0.02), high * 0.59, skin.darkened(0.86))
		for finger in 4:
			var spread := (finger - 1.5) * high * 0.235
			var long := high * ([0.52, 0.63, 0.6, 0.45][finger] as float)
			var root := palm + Vector2(-side * high * 0.05, spread * 0.85)
			var knuckle := root + Vector2(-side * long * 0.5, spread * 0.22 - high * 0.035)
			var tip := knuckle + Vector2(-side * long * 0.5, spread * 0.06 + high * 0.03)
			_draw_finger(root, knuckle, tip, high * [0.165, 0.18, 0.175, 0.15][finger], skin.darkened(0.7 + 0.03 * finger), side)
		var thumb := palm + Vector2(side * high * 0.02, high * 0.42)
		_draw_finger(thumb, thumb + Vector2(-side * high * 0.2, high * 0.05), thumb + Vector2(-side * high * 0.38, high * 0.0), high * 0.19, skin.darkened(0.76), side)
	_over.draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, smoothstep(0.55, 1.0, close)))


func _draw_finger(root: Vector2, knuckle: Vector2, tip: Vector2, wide: float, skin: Color, side: float) -> void:
	for pass_nr in 2:
		var color := SKIN_EDGE if pass_nr == 0 else skin
		var thick := wide * (1.16 if pass_nr == 0 else 1.0)
		_over.draw_line(root, knuckle, color, thick)
		_over.draw_circle(knuckle, thick * 0.53, color)
		_over.draw_line(knuckle, tip, color, thick * 0.9)
		_over.draw_circle(tip, thick * 0.45, color)
	# The light falls on the upper edge, the joints are dark.
	_over.draw_line(root + Vector2(0, -wide * 0.24), knuckle + Vector2(0, -wide * 0.24), Color(skin.lightened(0.16), 0.5), wide * 0.1)
	_over.draw_line(knuckle + Vector2(0, -wide * 0.22), tip + Vector2(0, -wide * 0.2), Color(skin.lightened(0.2), 0.5), wide * 0.09)
	for fold: float in [-0.12, 0.0, 0.12]:
		_over.draw_line(knuckle + Vector2(fold * wide * 1.6, -wide * 0.34), knuckle + Vector2(fold * wide * 1.2, wide * 0.26), Color(SKIN_EDGE, 0.55), 2.0)
	_over.draw_circle(tip + Vector2(-side * wide * 0.17, -wide * 0.05), wide * 0.23, NAIL.darkened(0.3))


## Dark strings from all edges into the middle.
func _draw_veins(size: Vector2, close: float) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 88
	var middle := size / 2.0
	for i in 26:
		var angle := TAU * i / 26.0 + dice.randf_range(-0.1, 0.1)
		var from := middle + Vector2.from_angle(angle) * size.x * 0.62
		var to := middle + Vector2.from_angle(angle + dice.randf_range(-0.5, 0.5)) * size.y * dice.randf_range(0.0, 0.22)
		var bend := Vector2.from_angle(angle + PI / 2.0) * size.y * dice.randf_range(-0.16, 0.16)
		var thick := size.y * dice.randf_range(0.05, 0.13)
		var before := from
		for step in range(1, 11):
			var along := step / 10.0 * close
			var at := from.lerp(to, along) + bend * sin(along * PI)
			var wide := thick * lerpf(1.0, 0.25, along) * (0.5 + close)
			_over.draw_line(before, at, VEIN, wide)
			_over.draw_circle(at, wide / 2.0, VEIN)
			_over.draw_line(before - Vector2(0, wide * 0.2), at - Vector2(0, wide * 0.2), VEIN_WET, wide * 0.16)
			before = at
	_over.draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, smoothstep(0.6, 1.0, close)))
