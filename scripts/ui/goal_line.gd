class_name GoalLine
extends VBoxContainer
## What to do next, at the top of the screen between the heart line and the pause button. Below it comes a hint, when a step
## takes long. See scripts/goals.gd. At a puzzle the frame shows both, see scripts/ui/puzzle_frame.gd.

signal changed

## Not one of the missions: the tower of Bagakay.
const TOWER := -1
const TOP := 14.0
const GAP := 14.0
## The readout of the test builds ends here.
const LEFT_TAKEN := 410.0
const WIDEST := 780.0
## The hint stays between FIRE and SCOPE. On a screen that is hardly wide it may be so narrow, and no narrower.
const NARROWEST := 320.0
const FRESH := Color("ffd27a")
const PLAIN := Color("eef3f8")
const FRESH_FOR := 4.0

var mission := 0
var goal := ""
## HINT or ANSWER.
var tag := ""
var help := ""
## In the first minute, instead of the hint. See scripts/first_steps.gd.
var tip := ""

var _fresh: Tween

@onready var _touch: TouchControls = $"../Touch"
@onready var _vitals: Vitals = $"../Vitals"
@onready var _goal_box: Control = $Goal
@onready var _mission: Label = $Goal/Row/Mission
@onready var _goal: Label = $Goal/Row/Text
@onready var _help_box: Control = $Help
@onready var _tag: Label = $Help/Row/Tag
@onready var _help: Label = $Help/Row/Text


func _ready() -> void:
	_touch.resized.connect(_fit)
	_show()


func show_goal(of_mission: int, text: String) -> void:
	mission = of_mission
	goal = text
	tag = ""
	help = ""
	_show()
	if _fresh:
		_fresh.kill()
	_goal.modulate = FRESH
	_fresh = create_tween()
	_fresh.tween_interval(FRESH_FOR)
	_fresh.tween_property(_goal, "modulate", PLAIN, 1.5)


## Empty: none.
func show_help(a_tag: String, text: String) -> void:
	if text == help and a_tag == tag:
		return
	tag = a_tag
	help = text
	_show()


## Empty: none.
func show_tip(text: String) -> void:
	tip = text
	_show()


func clear() -> void:
	goal = ""
	show_help("", "")
	_show()


## The part of the screen that is free up there.
func free_room() -> Rect2:
	var left := maxf(LEFT_TAKEN, _vitals.panel_rect().end.x) + GAP
	return Rect2(left, TOP, _touch.pause_rect().position.x - GAP - left, 0.0)


func _show() -> void:
	# A quarantine shift has no missions.
	_mission.text = "M%02d" % mission if mission > 0 else "TOWER" if mission == TOWER else "SHIFT"
	_goal.text = goal
	_tag.text = "TIP" if tip else tag
	_help.text = tip if tip else help
	_goal_box.visible = goal != ""
	_help_box.visible = _help.text != ""
	_fit()
	changed.emit()


## In the middle of the screen, unless that would touch the readout. Long text takes more lines.
func _fit() -> void:
	if not is_node_ready():
		return
	var room := free_room()
	var widest := minf(WIDEST, room.size.x)
	var width := 0.0
	for row: Array in [[_goal_box, _mission, _goal], [_help_box, _tag, _help]]:
		var text: Label = row[2]
		var beside: float = (row[0] as Control).get_theme_stylebox("panel").get_minimum_size().x + (row[1] as Label).get_minimum_size().x + 10.0
		var long := text.get_theme_font("font").get_string_size(text.text, HORIZONTAL_ALIGNMENT_LEFT, -1, text.get_theme_font_size("font_size")).x
		var most := widest
		if row[0] == _help_box:
			var between := _touch.between_the_top_ones()
			most = minf(widest, maxf(NARROWEST, 2.0 * minf(_touch.size.x / 2.0 - between.x, between.y - _touch.size.x / 2.0) - GAP))
		text.custom_minimum_size.x = minf(ceilf(long) + 1.0, most - beside)
		if (row[0] as Control).visible:
			width = maxf(width, beside + text.custom_minimum_size.x)
	reset_size()
	size.x = width
	position = Vector2(clampf((_touch.size.x - width) / 2.0, room.position.x, room.end.x - width), TOP)
