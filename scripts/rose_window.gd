class_name RoseWindow
extends Puzzle
## Mission 08, the rose in the chapel window: three rings of colored glass with eight stops each. The marks under the
## padding of the cell say how far each is turned. With the lantern behind it the rose throws a shadow on the back wall.
## Turned right, the pieces make one shape: 14, the first clue for mission 09.

const RINGS: Array[String] = ["OUTER", "MIDDLE", "INNER"]
const STOPS := 8
const SETTLE := 12.0

@export var glass: ShaderMaterial
@export var shadow_material: ShaderMaterial
@export var shadow: Node3D

## Stops from the top, clockwise. Outer, middle, inner.
var right: Array[int] = [1, 1, 1]
var turns: Array[int] = [0, 0, 0]
## Where the rings are on their way there.
var shown := Vector3.ZERO

var knows_marks := false

var _marks: CellMarks
var _tries: Array[int] = [0, 0, 0]

@onready var _turn_sound: AudioStreamPlayer3D = $Turn
@onready var _shriek: AudioStreamPlayer3D = $Shriek
@onready var _chord: AudioStreamPlayer3D = $Chord


## The level calls it: the marks are in another room.
func set_up(marks: CellMarks) -> void:
	_marks = marks
	_marks.read.connect(func() -> void:
		knows_marks = true
		_pin())


func mission() -> int:
	return 8


func title() -> String:
	return "TALLY MARKS UNDER PADDING"


func work_path() -> String:
	return "res://scenes/ui/rose_work.tscn"


func step_text() -> String:
	return "SOLVED" if solved else "%d OF 2" % (2 if knows_marks else 1)


func get_prompt(player: Player) -> String:
	return "" if player.frozen else "Look at the window" if solved else "Turn the glass rings"


func interact(player: Player) -> void:
	if solved:
		player.hud.show_message("The rings hold fast. The shadow on the back wall says 14.")
		return
	super(player)
	_pin()


func _process(delta: float) -> void:
	for i in 3:
		shown[i] += wrapf(turns[i] - shown[i], -STOPS / 2.0, STOPS / 2.0) * (1.0 - exp(-SETTLE * delta))
	glass.set_shader_parameter("turned", shown)


func turn(ring: int, by: int) -> void:
	if solved or is_busy():
		return
	turns[ring] = posmod(turns[ring] + by, STOPS)
	said = ""
	_turn_sound.play()
	_changed()


## Holds the lantern behind the glass.
func shine() -> void:
	if solved or is_busy():
		return
	_tries = turns.duplicate()
	if turns != right:
		_show_shadow(true)
		turns = [0, 0, 0]
		_shriek.play()
		_set_off("Only broken pieces. The glass shrieks, and the rings fall back.")
		return
	solved = true
	knows_marks = true
	_pin()
	_opens()
	Settings.buzz(80)
	_say("The pieces join. On the wall behind you stands a number: 14.")
	_changed()


## How far each ring was off when the lantern last shone through.
func shadow_off() -> Vector3:
	return Vector3.ZERO if solved else Vector3(_tries[0] - right[0], _tries[1] - right[1], _tries[2] - right[2])


func _physics_process(delta: float) -> void:
	var was_busy := is_busy()
	super(delta)
	if was_busy and not is_busy() and not solved:
		_show_shadow(false)


func _opens() -> void:
	_show_shadow(true)
	_chord.play()


func save_state() -> Dictionary:
	return {"turns": turns, "solved": solved, "marks": knows_marks}


func load_state(state: Dictionary) -> void:
	var saved: Variant = state.get("turns")
	if saved is Array and saved.size() == 3:
		for i in 3:
			turns[i] = posmod(int(saved[i]), STOPS)
	solved = state.get("solved") == true
	knows_marks = state.get("marks") == true


func _show_shadow(there: bool) -> void:
	shadow.visible = there
	shadow_material.set_shader_parameter("off", shadow_off())


func _pin() -> void:
	if knows_marks:
		_case_file.pin(mission(), "outer %d, middle %d, inner %d" % right)
	elif _player and not _case_file.lines.has(mission()):
		_case_file.pin(mission(), "three glass rings: how far?")
	if solved:
		_case_file.finish(mission())
		# The report in the morgue may have written more since.
		if not _case_file.lines.has(9):
			_case_file.pin(9, "chapel shadow: 14")
	changed.emit()


func _make_answers() -> void:
	if _marks == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d/M08" % night)
	for i in 3:
		right[i] = rng.randi_range(1, STOPS - 1)
	_marks.show_counts(right)
	if solved:
		turns = right.duplicate()
	shown = Vector3(turns[0], turns[1], turns[2])
	_show_shadow(solved)
	_pin()
