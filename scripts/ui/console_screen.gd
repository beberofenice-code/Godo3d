class_name ConsoleScreen
extends WorkScreen
## The camera and power console close up, sheet docs/sketches/ui/06_cctv_power_console.svg. It covers the whole screen, so
## meanwhile the phone draws nothing of the hospital but the small picture of one camera, ten times a second.
## Keys: A and D or the arrows change the camera, 1 to 4 are the switches, E rings the pager.

const LOOKS_EVERY := 0.1
## The picture comes out of the static in this time, in s.
const CLEARS_IN := 0.35
const SAYS_FOR := 6.0
## From this threat() on, the way out is red: 10 m off on his round, or anywhere when he looks for him.
const NEAR := 0.25
const RULE := "Tapping a 3rd circuit automatically trips the oldest one."
## The night of the hospital, at the start of the game.
const STARTS_AT := 2 * 3600 + 14 * 60 + 9
const BRIGHT: Array[float] = [0.55, 0.78, 1.0, 1.3, 1.7]
## Somebody stands at the sinks of the third floor, but not for long.
const FIGURE_AT := "3F"
const FIGURE_STAYS := 4.5
## In the order of the model's surfaces.
const FIGURE_SKIN: Array[Material] = [
	preload("res://assets/characters/stalker/body.tres"), preload("res://assets/characters/stalker/glow.tres"),
	preload("res://assets/characters/stalker/hard.tres"), preload("res://assets/characters/stalker/blade.tres"),
]

@export var rooms: RoomKeeper
@export var lamps: LampKeeper

## Is Dr. Jose, or whoever walks on this floor, near him?
var danger := false

var _desk: SecurityDesk
var _covers := false
var _next_look := 0.0
var _clear := 0.0
var _rolls := 0.0
var _rolled := 0.0
var _said_for := 0.0
var _night := float(STARTS_AT)
var _figure_left := FIGURE_STAYS

@onready var _view: SubViewport = $Camera
@onready var _camera: Camera3D = $Camera/Eye
@onready var _night_eye: OmniLight3D = $Camera/Eye/NightEye
@onready var _figure: Node3D = $Camera/Figure
@onready var _picture: TextureRect = %Picture
@onready var _tube: ShaderMaterial = _picture.material
@onready var _title: Label = %Title
@onready var _live: Label = %Live
@onready var _clock: Label = %Clock
@onready var _rows: Array[Node] = %Rows.get_children()
@onready var _cameras: Array[Node] = %Cameras.get_children()
@onready var _pager: PagerButton = %Pager
@onready var _meter: LoadMeter = %Meter
@onready var _bus: BusLine = %Bus
@onready var _note: Label = %Note
@onready var _warning: Label = %Warning
@onready var _hiss: AudioStreamPlayer = $Hiss


func _ready() -> void:
	super()
	add_to_group("console_screen")
	_picture.texture = _view.get_texture()
	var loop: AudioStreamWAV = _hiss.stream
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_end = int(loop.get_length() * loop.mix_rate)
	for row: BreakerRow in _rows:
		row.pressed.connect(func() -> void: _desk.flip(row.circuit))
	for i in _cameras.size():
		_cameras[i].title = SecurityDesk.CAMERAS[i].name
		_cameras[i].pressed.connect(_watch.bind(i))
	_pager.pressed.connect(func() -> void: _desk.ring())
	%Bright.turned.connect(func(_notch: int) -> void: _set_bright())
	%Hold.turned.connect(func(notch: int) -> void: _rolls = 0.35 * (notch - 2))
	_figure.hide()
	var body: AnimationPlayer = _figure.get_node("AnimationPlayer")
	body.get_animation("Idle").loop_mode = Animation.LOOP_LINEAR
	body.play("Idle")
	var skin: MeshInstance3D = _figure.find_children("*", "MeshInstance3D")[0]
	skin.layers = 4
	for i in FIGURE_SKIN.size():
		skin.set_surface_override_material(i, FIGURE_SKIN[i])


func _exit_tree() -> void:
	if _covers:
		get_tree().root.disable_3d = false
	super()


func open(desk: SecurityDesk, player: Player) -> void:
	if is_open() or player.frozen:
		return
	_desk = desk
	_desk.changed.connect(_show)
	_said_for = 0.0
	_clear = 0.0
	_show()
	_show_danger(false)
	_hiss.play()
	_begin(player, desk.place())


func step_back() -> void:
	if not is_open():
		return
	_desk.changed.disconnect(_show)
	_hiss.stop()
	_uncover()
	super()


## Which room the picture needs. INF when there is only static.
func watched_from() -> Vector3:
	return SecurityDesk.CAMERAS[_desk.channel].at if _covers and _desk.is_live(_desk.channel) else Vector3.INF


func clock_text() -> String:
	var seconds := int(_night)
	return "DEC 1988 · %02d:%02d:%02d" % [seconds / 3600 % 24, seconds / 60 % 60, seconds % 60]


func _process(delta: float) -> void:
	_night += delta
	if not is_open():
		return
	_clock.text = clock_text()
	_pager.charge = 1.0 - _desk.recharging / SecurityDesk.COOLDOWN
	if _said_for > 0.0:
		_said_for -= delta
		if _said_for <= 0.0:
			_show_note()
	_show_danger(get_tree().get_nodes_in_group("threats").any(func(one: Node) -> bool: return one.threat() >= NEAR))
	var live := watched_from().is_finite()
	_clear = move_toward(_clear, 1.0 if live else 0.0, delta / CLEARS_IN)
	_rolled = fposmod(_rolled + _rolls * delta, 1.0) if _rolls else 0.0
	_tube.set_shader_parameter("live", _clear * _clear)
	_tube.set_shader_parameter("rolled", _rolled)
	_hiss.volume_db = lerpf(-17.0, -34.0, _clear)
	if not live:
		return
	if _figure.visible:
		_figure_left -= delta
		if _figure_left <= 0.0:
			_figure.hide()
			_clear = 0.0
	_next_look -= delta
	if _next_look <= 0.0:
		_next_look = LOOKS_EVERY
		_view.render_target_update_mode = SubViewport.UPDATE_ONCE


func _unhandled_key_input(event: InputEvent) -> void:
	if not is_open() or not event.is_pressed() or event.is_echo():
		return
	var number := (event as InputEventKey).physical_keycode - KEY_1
	if event.is_action_pressed("move_left"):
		_watch(posmod(_desk.channel - 1, _cameras.size()))
	elif event.is_action_pressed("move_right"):
		_watch(posmod(_desk.channel + 1, _cameras.size()))
	elif event.is_action_pressed("interact"):
		_desk.ring()
	elif number >= 0 and number < _rows.size():
		_desk.flip((_rows[number] as BreakerRow).circuit)
	else:
		return
	get_viewport().set_input_as_handled()


## Nothing of the hospital can be seen behind it now.
func _shown() -> void:
	_covers = true
	get_tree().root.disable_3d = true
	_aim()


func _uncover() -> void:
	if not _covers:
		return
	_covers = false
	_aim()
	rooms.apply(_player.global_position)
	lamps.apply(_player.global_position)
	get_tree().root.disable_3d = false


func _watch(camera: int) -> void:
	_clear = 0.0
	_desk.watch(camera)


## Lights the room of the camera, and only that one.
func _aim() -> void:
	var from := watched_from()
	var live := from.is_finite()
	rooms.watched = from
	lamps.watched = from
	_night_eye.visible = live
	var camera := SecurityDesk.CAMERAS[_desk.channel]
	_figure.visible = live and camera.circuit == FIGURE_AT and _figure_left > 0.0
	if live:
		_camera.look_at_from_position(from, camera.to)
		_camera.fov = camera.fov
		_camera.cull_mask = camera.layers
		_set_bright()
		# The room is there from the next frame on.
		_next_look = 0.05


func _set_bright() -> void:
	_tube.set_shader_parameter("bright", BRIGHT[(%Bright as ConsoleKnob).notch] * SecurityDesk.CAMERAS[_desk.channel].gain)


func _show() -> void:
	var grid := _desk.boilers.grid
	var fed := _desk.has_feed()
	for row: BreakerRow in _rows:
		row.show_state(fed, grid.is_on(row.circuit), grid.trips_next() == row.circuit)
	for i in _cameras.size():
		(_cameras[i] as CameraButton).show_state(i == _desk.channel, _desk.is_live(i))
	_meter.show_state(fed, grid.active.size())
	_bus.show_state(fed, grid.active)
	var live := _desk.is_live(_desk.channel)
	_title.text = SecurityDesk.CAMERAS[_desk.channel].title
	_live.text = "● LIVE" if live else "● NO SIGNAL"
	_live.add_theme_color_override("font_color", ConsoleInk.LIT if live else ConsoleInk.ALARM)
	if _desk.said:
		_said_for = SAYS_FOR
	_show_note()
	_aim()


func _show_note() -> void:
	var says := _said_for > 0.0
	_note.text = _desk.said if says else RULE if _desk.has_feed() else "The desk runs on its own battery. The switches need the generator in the boiler room."
	_note.add_theme_color_override("font_color", Color("ffe0a8") if says else ConsoleInk.WARNING)
	if not says:
		_desk.said = ""


func _show_danger(near: bool) -> void:
	danger = near
	_warning.text = "SOMEBODY IS NEAR THE DESK" if near else "NOT PAUSED · LISTEN FOR THE CHAIN"
	_warning.add_theme_color_override("font_color", ConsoleInk.OVERLOAD if near else ConsoleInk.QUIET)
	var edge: StyleBoxFlat = %StepBack.get_theme_stylebox("normal")
	edge.border_color = ConsoleInk.OVERLOAD if near else Color("5b6a78")
	edge.set_border_width_all(3 if near else 1)
	edge.bg_color = Color("2a1210") if near else ConsoleInk.HOUSING
