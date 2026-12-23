class_name AutopsyReport
extends Puzzle
## Mission 09, the unfinished report on case 14. Three gaps, and everything it needs is in the morgue: the room is on the
## case log, the time on the toe tag, the weight on the organ scale. Filed right, sealed drawer 10 opens. In it is the
## first clue for mission 10. Filed wrong, the buzzer brings the visitor, see scripts/morgue.gd.

const GAPS: Array[String] = ["FROM ROOM", "DIED AT", "HEART, GRAMS"]
const DIGITS: Array[int] = [3, 4, 3]
## All round the dial, in g.
const DIAL := 500.0

@export var board: CaseNote
@export var tag: CaseNote
@export var organ_scale: CaseNote
@export var needle: Node3D
@export var drawer: SealedDrawer
@export var note: CaseNote

## Room, time and weight, as digits.
var right: Array[String] = ["201", "0100", "300"]
var filled: Array[String] = ["", "", ""]
var knows: Array[bool] = [false, false, false]
var knows_note := false
## Set by the morgue. Until then the notebook also says where the key is.
var key_taken := false:
	set(value):
		key_taken = value
		if is_node_ready():
			_pin()
## In tenths of a Hz, for mission 10.
var hum := 190

@onready var _tick: AudioStreamPlayer3D = $Tick
@onready var _buzzer: AudioStreamPlayer3D = $Buzzer
@onready var _release: AudioStreamPlayer3D = $Release


func _ready() -> void:
	var clues: Array[CaseNote] = [board, tag, organ_scale]
	for i in 3:
		clues[i].read.connect(_learn.bind(i))
	note.read.connect(func() -> void:
		knows_note = true
		_pin())


func mission() -> int:
	return 9


func title() -> String:
	return "DRAWER FOURTEEN'S SECRET"


func work_path() -> String:
	return "res://scenes/ui/report_work.tscn"


func step_text() -> String:
	return "SOLVED" if solved else "%d OF 3 CLUES" % knows.count(true)


func get_prompt(player: Player) -> String:
	return "" if player.frozen else "Look at the report" if solved else "Fill in the report"


func interact(player: Player) -> void:
	if solved:
		player.hud.show_message("Filed. Drawer 10 is open.")
		return
	super(player)


## What stands in a gap, with a line for each digit that is missing.
func shown(gap: int) -> String:
	var text := filled[gap].rpad(DIGITS[gap], "_")
	return text.insert(2, ":") if gap == 1 else text


func is_full(gap: int) -> bool:
	return filled[gap].length() == DIGITS[gap]


func type(gap: int, digit: int) -> void:
	if solved or is_busy() or is_full(gap):
		return
	filled[gap] += str(digit)
	_typed()


func erase(gap: int) -> void:
	if solved or is_busy() or filled[gap] == "":
		return
	filled[gap] = filled[gap].left(-1)
	_typed()


func file() -> void:
	if solved or is_busy():
		return
	if not (is_full(0) and is_full(1) and is_full(2)):
		_say("There are still gaps in it.")
		return
	if filled != right:
		filled = ["", "", ""]
		_buzzer.play()
		_set_off("Refused. The buzzer howls, and the lights go out.")
		return
	solved = true
	knows = [true, true, true]
	_release.play()
	drawer.open()
	Settings.buzz(80)
	_pin()
	_say("Accepted. Beside you a seal snaps: drawer 10 slides open.")
	_changed()


func save_state() -> Dictionary:
	return {"filled": filled, "knows": knows, "solved": solved, "note": knows_note}


func load_state(state: Dictionary) -> void:
	solved = state.get("solved") == true
	knows_note = state.get("note") == true
	var had: Variant = state.get("filled")
	var knew: Variant = state.get("knows")
	for i in 3:
		if had is Array and had.size() == 3 and had[i] is String:
			filled[i] = had[i].left(DIGITS[i])
		if knew is Array and knew.size() == 3:
			knows[i] = knew[i] == true


func _typed() -> void:
	said = ""
	_tick.pitch_scale = randf_range(0.95, 1.08)
	_tick.play()
	_changed()


func _learn(clue: int) -> void:
	knows[clue] = true
	_pin()


func _pin() -> void:
	if knows.has(true):
		var room := "room %s" % (right[0] if knows[0] else "?")
		if knows == [true, false, false] and not key_taken:
			_case_file.pin(mission(), "14: %s, key on the toe tag" % room)
		else:
			_case_file.pin(mission(), "%s, died %s, heart %s" % [room, _time() if knows[1] else "?", right[2] + " g" if knows[2] else "?"])
	if solved:
		_case_file.finish(mission())
	if knows_note:
		_case_file.pin(10, "it lies still at %.1f Hz" % (hum / 10.0))
	changed.emit()


func _time() -> String:
	return right[1].insert(2, ":")


func _make_answers() -> void:
	if not is_node_ready():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d/M09" % night)
	right[0] = str(rng.randi_range(2, 3) * 100 + rng.randi_range(1, 12))
	right[1] = "%02d%02d" % [rng.randi_range(1, 12), rng.randi_range(0, 11) * 5]
	right[2] = str(rng.randi_range(25, 45) * 10)
	# The rule of the sheet for mission 10.
	rng.seed = hash("%d/M10" % night)
	hum = rng.randi_range(120, 300)
	board.text = "CASE LOG  /  OCT 1988\n09  M. ALON      RELEASED\n11  F. REYES     RELEASED\n13  T. OCAMPO    HOLD\n14  UNKNOWN      ROOM %s\nSTAIR KEY: WITH CASE 14" % right[0]
	board.says = "\"Case 14, unknown. Brought down from room %s. Stair key is with the case, on the toe tag.\"" % right[0]
	tag.text = "14\nDIED\n" + _time()
	tag.says = "The toe tag of case 14. No name. Died at %s." % _time()
	organ_scale.says = "A heart still lies on the pan. It weighs %s grams." % right[2]
	needle.rotation.z = -TAU * float(right[2]) / DIAL
	note.text = "IT WOKE\nON THE TABLE.\nLAY STILL AT\n%.1f Hz" % (hum / 10.0)
	if solved:
		drawer.open(true)
	_pin()
