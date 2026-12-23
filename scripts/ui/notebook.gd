class_name Notebook
extends Control
## The case notebook beside a puzzle: ten missions, and the clue that was found for each.

const INK := Color("eef3f8")
const QUIET := Color("7a8896")
const GREEN := Color("52d18c")
const RED := Color("d93829")
const NAMES := preload("res://assets/menu/fonts/barlow_condensed_700.woff2")
const TYPED := preload("res://assets/menu/fonts/jetbrains_mono_400.ttf")
const CHECK := preload("res://assets/menu/icons/check.svg")
const HEAD := 44.0

var current := 0

@onready var _case_file: CaseFile = get_tree().get_first_node_in_group("case_file")


func _ready() -> void:
	if _case_file:
		_case_file.changed.connect(queue_redraw)
	resized.connect(queue_redraw)
	visibility_changed.connect(queue_redraw)


func line_of(mission: int) -> String:
	return _case_file.lines.get(mission, "no clues yet") if _case_file else "no clues yet"


func _draw() -> void:
	draw_string(NAMES, Vector2(14, 31), "CASE FILE NOTEBOOK", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, INK)
	var row := (size.y - HEAD - 8.0) / CaseFile.MISSIONS
	for i in CaseFile.MISSIONS:
		var mission := i + 1
		var top := HEAD + i * row
		var done: bool = _case_file != null and _case_file.solved.has(mission)
		var known: bool = _case_file != null and _case_file.lines.has(mission)
		if mission == current:
			draw_rect(Rect2(6, top, size.x - 12, row - 2), Color(RED, 0.2))
			draw_rect(Rect2(6, top, 4, row - 2), RED)
		var base := top + row / 2.0 + 7.0
		draw_string(NAMES, Vector2(18, base), "M%02d" % mission, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, GREEN if done else RED.lightened(0.35) if mission == current else QUIET)
		draw_string(TYPED, Vector2(66, base - 1), line_of(mission), HORIZONTAL_ALIGNMENT_LEFT, size.x - 100, 17, INK if known else QUIET.darkened(0.2))
		if done:
			draw_texture_rect(CHECK, Rect2(size.x - 34, top + row / 2.0 - 11, 20, 20), false, GREEN)
