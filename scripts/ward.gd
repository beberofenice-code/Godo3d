class_name Ward
extends Node3D
## The patient ward on the second floor, sheet 08b. The key of the third floor hangs in the nurses' station, in a case
## that mission 06 opens. Whoever takes it finds the landing dark. Bed 7 calls, and the lamp on the panel in the station blinks with it.
## The night nurse is not built yet.

## Two blinks, then a rest, in s.
const BEAT := 3.2
const LIT_FOR := 0.35
const SECOND_AT := 0.75

@export var landing: Landing

var _time := 0.0
var _was_lit := false

@onready var hatch: ChuteHatch = $Hatch
@onready var doors: DoubleDoor = $Doors
@onready var iv_chart: CaseNote = $IvChart
@onready var key_case: KeyCase = $KeyCase
@onready var _key: Pickup = $ThirdFloorKey
@onready var _lamps: Array[Node] = [$CallLamp, $CallPanel/Bed7Lamp]
@onready var _tick: AudioStreamPlayer3D = $CallPanel/Tick


func _ready() -> void:
	_key.taken.connect(func() -> void: landing.dark = true)
	doors.opened.connect(_take_spare_key_away)


func _process(delta: float) -> void:
	_time = fmod(_time + delta, BEAT)
	var lit := _time < LIT_FOR or (_time > SECOND_AT and _time < SECOND_AT + LIT_FOR)
	if lit == _was_lit:
		return
	_was_lit = lit
	for lamp: Node3D in _lamps:
		lamp.visible = lit
	if lit:
		_tick.play()


## In a save from before the ward was built he has it already.
func _take_spare_key_away() -> void:
	if is_instance_valid(_key) and (landing.dark or landing.west_open):
		_key.queue_free()
