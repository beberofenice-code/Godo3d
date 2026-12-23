class_name CaseFile
extends Node
## The case notebook, sheet docs/sketches/systems/08: one line for each mission. It saves nothing itself. Each puzzle
## saves what was found and pins its line again after loading.

signal changed

const MISSIONS := 10

var lines := {}
var solved := {}


func pin(mission: int, text: String) -> void:
	lines[mission] = text
	changed.emit()


func finish(mission: int) -> void:
	solved[mission] = true
	changed.emit()
