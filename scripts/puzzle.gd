class_name Puzzle
extends StaticBody3D
## What all ten puzzles of sheet docs/sketches/systems/08 share. USE opens it in the PuzzleFrame. A wrong answer sets off
## its alarm, and Dr. Jose hears that. The level sets `night`, and the answer is made from it.

signal changed
## A wrong answer.
signal alarmed

const ALARM_CARRIES := 24.0
const ALARM_LASTS := 2.2

## The night's number. The level sets it before the first frame and after loading.
var night := 0:
	set(value):
		night = value
		_make_answers()
var solved := false
## What the last message to him was, for the puzzle frame.
var said := ""

var _alarm_left := 0.0
var _player: Player

@onready var _case_file: CaseFile = get_tree().get_first_node_in_group("case_file")


func mission() -> int:
	return 0


func title() -> String:
	return ""


## The scene with its controls, which has setup(puzzle). A path: a preload would load in a circle.
func work_path() -> String:
	return ""


func step_text() -> String:
	return ""


## The same night gives the same answer.
func _make_answers() -> void:
	pass


func interact(player: Player) -> void:
	_player = player
	said = ""
	(get_tree().get_first_node_in_group("puzzle_frame") as PuzzleFrame).open(self, player)


## What he turns to, and where its alarm sounds.
func place() -> Vector3:
	return global_position


## Nothing answers while the alarm sounds.
func is_busy() -> bool:
	return _alarm_left > 0.0


func _physics_process(delta: float) -> void:
	if _alarm_left > 0.0:
		_alarm_left -= delta
		if _alarm_left <= 0.0:
			_changed()


## Call it last: what listens to it sees the puzzle as it is then.
func _set_off(why: String) -> void:
	_alarm_left = ALARM_LASTS
	Settings.buzz(300)
	_say(why)
	_changed()
	alarmed.emit()


func _changed() -> void:
	changed.emit()


## In co-op somebody else has worked on it.
func take_state(state: Dictionary) -> void:
	var was := solved
	call("load_state", state)
	if solved and not was:
		_opens()
		if _player and _player.puzzle:
			said = "A teammate has solved it."
	_pin()
	_changed()


## What opens once it is solved, when a teammate has done it.
func _opens() -> void:
	pass


## Writes what he knows into the notebook.
func _pin() -> void:
	pass


## In the frame while he works on it, else at the bottom of the screen.
func _say(text: String, spoken := false) -> void:
	said = "" if spoken and not Settings.value("subtitles") else text
	if _player == null or _player.puzzle:
		changed.emit()
	elif spoken:
		_player.hud.show_subtitle(text)
	else:
		_player.hud.show_message(text)


## Things nobody would find without the answer.
func _show_pickup(thing: Pickup, there: bool) -> void:
	if is_instance_valid(thing):
		thing.visible = there
		(thing.get_node("Collision") as CollisionShape3D).set_deferred("disabled", not there)
