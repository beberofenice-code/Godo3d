class_name Yard
extends Node3D
## The yard, sheet 00, once he has pushed the ambulance doors open: along the whole front to the generator at the west end.
## The front of the building is the one of the ending, scripts/exterior.gd. Nobody hunts out here, but the engine
## of the generator brings Dr. Jose to the doors. The south gate is chained until the ending, and behind the fallen fence the hill drops.

## The light of room 204 on its windows, once the ward has power.
const MONITOR_GLOW := Color(0.1, 0.3, 0.2)
## In the ambulance doors, and where the night has him.
const DOORWAY := -6.2
const IN_THE_OPEN := -3.4
const FRONT := -2.0
const EAST_END := 32.0
const EMERGENCY := AABB(Vector3(24, -1, -22), Vector3(22, 4, 16.2))
## Further from the ambulance doors than this, in m, he sees a picture of what is behind them, and Emergency is not drawn.
const LOOK_IN := 16.0
## Dr. Jose with their lamp this near the doors is seen from everywhere.
const JOSE_COMES := 9.0
const AMBULANCE_DOORS := Vector2(39.0, -5.8)
const WIND := Vector2(-30.0, -10.0)

signal came_in

@export var player: Player
@export var exterior: Exterior
@export var doors: AmbulanceDoors
## Behind the boarded front doors.
@export var lobby: Node3D
@export var emergency: Node3D
@export var jose: Jose

var outside := false

var _time := 0.0
var _fog_before := 0.0
var _fog_color_before := Color()
var _ambient_before := 0.0
var _sky_before := Color()
var _hidden: Array[Node3D] = []

@onready var generator: YardGenerator = $Generator
@onready var _sky: Environment = exterior.environment.environment
@onready var _wind: AudioStreamPlayer = exterior.get_node("Wind")
@onready var _moonlight: DirectionalLight3D = exterior.get_node("Moonlight")
@onready var _neon: SpotLight3D = $Sign/Glow
@onready var _neon_full := _neon.light_energy
@onready var _letters: Label3D = $Sign/Text
@onready var _letters_full := _letters.modulate


func _process(delta: float) -> void:
	if exterior.walking or exterior.visible and not visible:
		_unlock()
		return
	var at := player.global_position
	var out := how_far_out(at)
	if (out > 0.0) != outside:
		_step(out > 0.0)
	_show(outside or doors.was_opened and EMERGENCY.has_point(at))
	if not visible:
		return
	_flicker(delta)
	if outside:
		_sky.fog_density = lerpf(_fog_before, Exterior.FOG, sqrt(out))
		_sky.fog_light_color = _fog_color_before.lerp(Exterior.FOG_COLOR, out)
		_sky.ambient_light_energy = lerpf(_ambient_before, Exterior.AMBIENT, out)
		_wind.volume_db = lerpf(WIND.x, WIND.y, out)
		_hide_rooms(out == 1.0)
		if out == 1.0:
			var from := Vector2(at.x, at.z).distance_to(AMBULANCE_DOORS)
			var comes := not jose.away and Vector2(jose.global_position.x, jose.global_position.z).distance_to(AMBULANCE_DOORS) < JOSE_COMES
			_look_in(comes or from < LOOK_IN + (1.0 if emergency.visible else 0.0))
			jose.visible = emergency.visible


## 0 indoors, and 1 in the open. In between he stands in the ambulance bay.
static func how_far_out(at: Vector3) -> float:
	if at.y < -1.0 or at.y > 3.0 or absf(at.x) > 60.0:
		return 0.0
	if at.x > EAST_END and at.z < 0.0:
		return smoothstep(DOORWAY, IN_THE_OPEN, at.z)
	if at.x < -EAST_END:
		return 1.0
	return 1.0 if at.z > (0.3 if absf(at.x) < 10.0 else FRONT) else 0.0


## The lantern beside the generator burns from now on, and saves.
func power() -> void:
	($Lantern as Lantern).lit = true
	exterior.tint_windows(26.0, 32.0, 5.9, MONITOR_GLOW)


func _show(on: bool) -> void:
	if on == visible:
		return
	visible = on
	exterior.visible = on
	if on:
		_sky_before = _sky.background_color
		_sky.background_color = Exterior.SKY
	else:
		_sky.background_color = _sky_before
	# Indoors the moon shines on nobody.
	_moonlight.light_cull_mask = 2052 if outside else 2048


func _step(to_outside: bool) -> void:
	outside = to_outside
	_moonlight.light_cull_mask = 2052 if outside else 2048
	if outside:
		_fog_before = _sky.fog_density
		_fog_color_before = _sky.fog_light_color
		_ambient_before = _sky.ambient_light_energy
		var loop: AudioStreamWAV = _wind.stream
		loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
		loop.loop_end = int(loop.get_length() * loop.mix_rate)
		_wind.volume_db = WIND.x
		_wind.play()
	else:
		_sky.fog_density = _fog_before
		_sky.fog_light_color = _fog_color_before
		_sky.ambient_light_energy = _ambient_before
		_wind.stop()
		_hide_rooms(false)
		came_in.emit()


func rooms_hidden() -> bool:
	return not _hidden.is_empty()


## Behind the walls, nobody sees them from out here.
func _hide_rooms(on: bool) -> void:
	if on == not _hidden.is_empty():
		return
	if on:
		for room: Node3D in exterior.rooms + [lobby]:
			if room.visible:
				room.visible = false
				_hidden.append(room)
	else:
		for room in _hidden:
			room.visible = true
		_hidden.clear()
		_look_in(true)
		jose.visible = true


func _look_in(on: bool) -> void:
	emergency.visible = on
	$DoorwayFar.visible = not on


func _flicker(delta: float) -> void:
	_time += delta
	var burns := sin(_time * 23.0) + sin(_time * 7.1) + sin(_time * 1.3) > -1.4
	_neon.light_energy = _neon_full if burns else _neon_full * 0.25
	_letters.modulate = _letters_full if burns else _letters_full.darkened(0.6)


## The ending: the gate stands open, and the front doors are no longer boarded.
func _unlock() -> void:
	visible = true
	_moonlight.light_cull_mask = 2052
	$Shut.queue_free()
	if doors.was_opened:
		_look_in(false)
	set_process(false)
