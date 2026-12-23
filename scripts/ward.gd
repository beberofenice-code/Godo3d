class_name Ward
extends Node3D
## The patient ward on the second floor, sheet 08b. The key of the third floor hangs in the nurses' station, in a case
## that mission 06 opens. Whoever takes it finds the landing dark. Bed 7 calls, and the lamp on the panel in the station blinks with it.
## All that, and the tubes in the corridor, only once the generator in the yard runs, see yard_generator.gd.
## The night nurse walks here, see scripts/night_nurse.gd.

## Two blinks, then a rest, in s.
const BEAT := 3.2
const LIT_FOR := 0.35
const SECOND_AT := 0.75
const FLOOR := 4.0

## The moonlight on the floor: from each window it falls this far into the ward, and this far east for each m.
const WINDOWS_X: Array[float] = [15.0, 17.0, 19.0, 21.0, 23.0, 25.0, 27.0]
const WINDOW_HALF := 0.6
const WINDOW_Z := -15.85
const MOON_REACH := 2.6
const MOON_EAST := 0.85 / 0.72

@export var landing: Landing
@export var lit_tube: Material
@export var dead_tube: Material

var powered := false

var _time := 0.0
var _was_lit := false

@onready var hatch: ChuteHatch = $Hatch
@onready var doors: DoubleDoor = $Doors
@onready var iv_chart: CaseNote = $IvChart
@onready var key_case: KeyCase = $KeyCase
@onready var _key: Pickup = $ThirdFloorKey
@onready var _lamps: Array[Node] = [$CallLamp, $CallPanel/Bed7Lamp]
@onready var _tubes: Array[Node] = [$Corridor/TubeA, $Corridor/TubeB]
@onready var _tube_lights: Array[Node] = [$Corridor/LightA, $Corridor/LightC]
@onready var _panel: Notice = $CallPanel
@onready var _panel_says := _panel.message
@onready var _tick: AudioStreamPlayer3D = $CallPanel/Tick


func _ready() -> void:
	_key.taken.connect(func() -> void: landing.dark = true)
	doors.opened.connect(_take_spare_key_away)
	power(false)


func power(on: bool) -> void:
	powered = on
	key_case.powered = on
	for tube: CSGBox3D in _tubes:
		tube.material = lit_tube if on else dead_tube
	for light: Light3D in _tube_lights:
		light.visible = on
	_panel.message = _panel_says if on else "Ten lamps, one for each bed. All dark: the ward has no power."
	_was_lit = false
	for lamp: Node3D in _lamps:
		lamp.visible = false


func _process(delta: float) -> void:
	if not powered:
		return
	_time = fmod(_time + delta, BEAT)
	var lit := _time < LIT_FOR or (_time > SECOND_AT and _time < SECOND_AT + LIT_FOR)
	if lit == _was_lit:
		return
	_was_lit = lit
	for lamp: Node3D in _lamps:
		lamp.visible = lit
	if lit:
		_tick.play()


## On one of the bright patches under the windows.
func in_moonlight(at: Vector3) -> bool:
	var into := at.z - WINDOW_Z
	if into < 0.0 or into > MOON_REACH or absf(at.y - global_position.y - FLOOR) > 1.5:
		return false
	var from := at.x - into * MOON_EAST
	return WINDOWS_X.any(func(window: float) -> bool: return absf(from - window) < WINDOW_HALF)


func is_glass(node: Object) -> bool:
	return node is Node and (node as Node).name.begins_with("Glass") and is_ancestor_of(node)


## In a save from before the ward was built he has it already.
func _take_spare_key_away() -> void:
	if is_instance_valid(_key) and (landing.dark or landing.west_open):
		_key.queue_free()
