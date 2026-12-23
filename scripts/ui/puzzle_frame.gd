class_name PuzzleFrame
extends CanvasLayer
## The frame for every puzzle, sheet docs/sketches/systems/08: STEP BACK, the puzzle's own controls, and the case notebook.
## The game goes on behind it. Dr. Jose can see him, hear him and catch him here.
##
## What it shows is a Puzzle, see scripts/puzzle.gd.

const FADE := 0.15
## Dr. Jose drags his chain below here, and the night nurse hums above it.
const SECOND_FLOOR := 3.0
## West of here nobody hums, but somebody walks.
const WEST_WING := -10.0
## Below here nobody drags a chain. In the morgue somebody walks.
const BASEMENT := -2.0
const MORGUE := 30.0

var _puzzle: Puzzle
var _player: Player
var _work: Control
var _fade: Tween

@onready var _screen: Control = $Screen
@onready var _place: Control = %Work
@onready var _step: Label = %Step
@onready var _title: Label = %Title
@onready var _live: Label = %Live
@onready var _notebook: Notebook = %Notebook


func _ready() -> void:
	add_to_group("puzzle_frame")
	hide()
	%StepBack.pressed.connect(step_back)


func is_open() -> bool:
	return _puzzle != null


func open(puzzle: Puzzle, player: Player) -> void:
	if is_open() or player.frozen:
		return
	_puzzle = puzzle
	_player = player
	_work = (load(puzzle.work_path()) as PackedScene).instantiate()
	_place.add_child(_work)
	_work.setup(puzzle)
	_title.text = puzzle.title()
	var at := puzzle.place()
	var in_morgue := at.y < BASEMENT and at.x > MORGUE
	_live.text = "NOT PAUSED · LISTEN FOR %s" % ("FOOTSTEPS" if in_morgue else "THE CHAIN" if at.y < SECOND_FLOOR else "FOOTSTEPS" if at.x < WEST_WING else "THE HUMMING")
	_notebook.current = puzzle.mission()
	puzzle.changed.connect(_show_step)
	_show_step()
	Input.emulate_mouse_from_touch = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	player.work_at(self, puzzle.place())
	_fade_to(1.0)
	show()


## He can walk at once. The picture fades after him.
func step_back() -> void:
	if not is_open():
		return
	_puzzle.changed.disconnect(_show_step)
	_puzzle = null
	_player.stop_working()
	_work.process_mode = Node.PROCESS_MODE_DISABLED
	Input.emulate_mouse_from_touch = false
	if not DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_fade_to(0.0)
	_fade.tween_callback(_clear)


func _exit_tree() -> void:
	if is_open():
		Input.emulate_mouse_from_touch = false


func _show_step() -> void:
	_step.text = "M%02d · %s" % [_puzzle.mission(), _puzzle.step_text()]


func _fade_to(alpha: float) -> void:
	if _fade:
		_fade.kill()
		# Opened again before it had gone.
		for old in _place.get_children():
			if old != _work:
				old.queue_free()
	_fade = create_tween()
	_fade.tween_property(_screen, "modulate:a", alpha, FADE)


func _clear() -> void:
	hide()
	_work.queue_free()
