class_name PuzzleFrame
extends WorkScreen
## The frame for every puzzle, sheet docs/sketches/systems/08: STEP BACK, the puzzle's own controls, and the case notebook.
##
## What it shows is a Puzzle, see scripts/puzzle.gd.

## Dr. Jose drags his chain below here, and the night nurse hums above it.
const SECOND_FLOOR := 3.0
## West of here nobody hums, but somebody walks.
const WEST_WING := -10.0
## Below here nobody drags a chain. In the morgue somebody walks.
const BASEMENT := -2.0
const MORGUE := 30.0

var _puzzle: Puzzle
var _work: Control

@onready var _place: Control = %Work
@onready var _step: Label = %Step
@onready var _goal: Label = %Goal
@onready var _title: Label = %Title
@onready var _live: Label = %Live
@onready var _notebook: Notebook = %Notebook


func _ready() -> void:
	super()
	add_to_group("puzzle_frame")


func open(puzzle: Puzzle, player: Player) -> void:
	if is_open() or player.frozen:
		return
	_puzzle = puzzle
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
	player.hud.goal.changed.connect(_show_goal.bind(player.hud.goal))
	_show_goal(player.hud.goal)
	_begin(player, puzzle.place())


func step_back() -> void:
	if not is_open():
		return
	_puzzle.changed.disconnect(_show_step)
	_player.hud.goal.changed.disconnect(_show_goal)
	_puzzle = null
	_work.process_mode = Node.PROCESS_MODE_DISABLED
	super()


func _show_step() -> void:
	_step.text = "M%02d · %s" % [_puzzle.mission(), _puzzle.step_text()]


## The goal line of the HUD, or the hint in its place once there is one.
func _show_goal(line: GoalLine) -> void:
	_goal.text = "%s: %s" % [line.tag, line.help] if line.help else line.goal
	_goal.add_theme_color_override("font_color", GoalLine.FRESH if line.help else GoalLine.PLAIN)


func _fade_to(alpha: float) -> void:
	if _fade:
		# Opened again before it had gone.
		for old in _place.get_children():
			if old != _work:
				old.queue_free()
	super(alpha)


func _gone() -> void:
	super()
	_work.queue_free()
