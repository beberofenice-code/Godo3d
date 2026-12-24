class_name SurgerySuite
extends Node3D
## The operating theatre, sheet 12. The growth sleeps round the table. Somebody at the table wakes it, or instruments
## that are kicked over the floor. Then it grows to the door of the alcove and holds that shut.
## The laundry chute is the way out: LaundryRoom calls release() when he is down.

const TABLE := Vector3(22, 8, -8.2)
## How near the table he wakes it, in m.
const WAKES_AT := 1.9
const ASLEEP := 0.3
const LET_GO := 0.8
const GROWS_IN := 6.0
const SLAMS_AFTER := 0.6
## Instruments: how near counts as stepping on them, and how long until they can clatter again.
const TOOLS_REACH := 0.55
const CLATTER_AGAIN := 1.5
const FLOOR := 8.0
const BEAM := 7.0

@export var player: Player
@export var growth: ShaderMaterial
@export var beam: ShaderMaterial

var awake := false
## Does it hold the door?
var holds := false
var grown := ASLEEP

var _aim := ASLEEP
var _beat := 0.0
var _clatter_wait := 0.0
var _flicker := 0.0

@onready var door: GrowthDoor = $AlcoveDoor
@onready var hatch: ChuteHatch = $Hatch
@onready var recorder: ReelRecorder = $Recorder
@onready var _tools: Array[Node] = $Tools.get_children()
@onready var _clatter: AudioStreamPlayer3D = $Clatter
@onready var _wakes: AudioStreamPlayer3D = $Growth/Wakes
@onready var _lamp: SpotLight3D = $Rig/Beam


func _ready() -> void:
	($SterileDoors as SterileDoors).player = player
	add_to_group("threats")
	_show_growth()


func _physics_process(delta: float) -> void:
	_clatter_wait -= delta
	if in_theatre():
		_step_on_tools()
		if not awake and _from_table() < WAKES_AT:
			wake()
	var beat := 1.0 if holds else 0.35 if awake else 0.0
	if grown != _aim or _beat != beat:
		grown = move_toward(grown, _aim, (1.0 - ASLEEP) / GROWS_IN * delta)
		_beat = move_toward(_beat, beat, delta / 1.5)
		_show_growth()
	if _flicker > 0.0:
		_flicker -= delta
		_show_beam(1.0 if _flicker <= 0.0 else randf_range(0.15, 1.0))


func wake() -> void:
	awake = true
	holds = true
	_aim = 1.0
	_flicker = 1.4
	_wakes.play()
	Settings.buzz(80)
	await get_tree().create_timer(SLAMS_AFTER, false, true).timeout
	door.slam()


## He is on the floor of the theatre, not up in the gallery.
func shared_state() -> Dictionary:
	return {"awake": awake, "holds": holds, "tape": recorder.played}


## In co-op somebody else has woken it, or got away from it down the chute.
func take_state(state: Dictionary) -> void:
	if state.tape:
		recorder.set_played()
	if state.awake and not awake:
		wake()
	elif not state.holds:
		release()


func in_theatre() -> bool:
	var at := player.global_position
	return at.x > 18.0 and at.x < 26.0 and at.z > -14.0 and at.z < -4.0 and absf(at.y - FLOOR) < 1.0


## For the heart line.
func threat() -> float:
	var at := player.global_position
	if at.y < FLOOR - 1.0 or at.x < 14.0 or at.z < -14.0 or at.z > -4.0:
		return 0.0
	if holds:
		return 0.8 if in_theatre() else 0.55
	return 0.35 * clampf(inverse_lerp(6.0, 2.0, _from_table()), 0.0, 1.0)


func save_state() -> Dictionary:
	return {"awake": awake, "tape": recorder.played}


## Nothing is saved while it holds the door.
func load_state(state: Dictionary) -> void:
	if state.get("tape") == true:
		recorder.set_played()
	if state.get("awake") == true:
		awake = true
		grown = LET_GO
		_aim = LET_GO
		_beat = 0.35
		_show_growth()


## He has got away. It draws back, and the door stands open for when he returns.
func release() -> void:
	if not holds:
		return
	holds = false
	_aim = LET_GO
	grown = LET_GO
	_show_growth()
	door.let_go()


func _step_on_tools() -> void:
	if _clatter_wait > 0.0 or player.crouched or player.get_real_velocity().length() < 0.5:
		return
	for patch: Node3D in _tools:
		var to := patch.global_position - player.global_position
		if Vector2(to.x, to.z).length() < TOOLS_REACH:
			_clatter_wait = CLATTER_AGAIN
			_clatter.global_position = patch.global_position
			_clatter.play()
			if not awake:
				wake()
			return


func _from_table() -> float:
	var to := player.global_position - TABLE
	return Vector2(to.x, to.z).length()


func _show_growth() -> void:
	growth.set_shader_parameter("grown", grown)
	growth.set_shader_parameter("awake", _beat)


func _show_beam(share: float) -> void:
	_lamp.light_energy = BEAM * share
	beam.set_shader_parameter("glow", share)
