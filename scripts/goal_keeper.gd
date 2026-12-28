class_name GoalKeeper
extends Node
## The goal line at the top of the screen, whatever the hospital: scripts/goals.gd knows the missions of Waipu, and
## scripts/craben/craben_goals.gd those of Craben. Each says what comes next, see next_step(), and saves nothing.

## The seconds on one step until the hint comes, and until the answer, are in scripts/difficulty.gd. They stand still while
## he is hunted. On HARD there is neither.
const LOOK_EVERY := 0.25


## One thing to do. Kept short: the goal is one line on a phone, the hint three at most.
class Step:
	var id: String
	var mission: int
	var goal: String
	var hint: String
	var answer: String
	## No time to lose: the hint is there from the start.
	var urgent := false

	func _init(an_id: String, a_mission: int, a_goal: String, a_hint: String, an_answer := "") -> void:
		id = an_id
		mission = a_mission
		goal = a_goal
		hint = a_hint
		answer = an_answer

	func at_once() -> Step:
		urgent = true
		return self


## Seconds spent on each step, by its id. Kept when he is caught and the level starts again from the save.
static var waited := {}

var step: Step

var _until_look := 0.0

@onready var _player: Player = $"../Player"


func _ready() -> void:
	add_to_group("goals")
	if not SaveGame.resuming:
		waited.clear()


func _physics_process(delta: float) -> void:
	_until_look -= delta
	if _until_look <= 0.0:
		_until_look = LOOK_EVERY
		_look()
	if step == null:
		return
	if not _player.heart.hunted and (not _player.frozen or _player.puzzle):
		waited[step.id] = waited.get(step.id, 0.0) + delta
	_show_help()


## What there is to do now, or null once it is over.
func next_step() -> Step:
	return null


## Where that is, for the map. Empty on HARD, and where nothing is known.
func places() -> Array:
	return []


func _look() -> void:
	var now := next_step()
	if now and step and now.id == step.id and now.goal == step.goal:
		step = now
		return
	step = now
	var line := _player.hud.goal
	if step:
		line.show_goal(step.mission, step.goal)
	else:
		line.clear()


func _show_help() -> void:
	var line := _player.hud.goal
	var so_far: float = waited.get(step.id, 0.0)
	if _player.heart.hunted and not step.urgent:
		line.show_help("", "")
	elif Difficulty.now() == "hard":
		line.show_help("", "")
	elif step.answer and so_far >= Difficulty.of("answer"):
		line.show_help("ANSWER", step.answer)
	elif step.urgent or so_far >= Difficulty.of("hint"):
		line.show_help("HINT", step.hint)
	else:
		line.show_help("", "")


func _has(item: String) -> bool:
	return _player.items.has(item)
