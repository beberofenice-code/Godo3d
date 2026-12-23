class_name CellMarks
extends StaticBody3D
## The large tally marks beside the chalked rings, under the padding of the cell: a clue for mission 08, see RoseWindow.
## Nobody can see them before the padding has torn.

signal read

@export var wall: ShaderMaterial

var _says := ""

@onready var _collision: CollisionShape3D = $Collision


## Outer, middle, inner.
func show_counts(counts: Array[int]) -> void:
	wall.set_shader_parameter("marks", Vector3i(counts[0], counts[1], counts[2]))
	_says = "Tally marks beside the rings, each with an arrow to the right. Outer %d, middle %d, inner %d." % counts


func uncover(there: bool) -> void:
	_collision.set_deferred("disabled", not there)


func get_prompt(_player: Player) -> String:
	return "Count the marks"


func interact(player: Player) -> void:
	player.hud.show_message(_says)
	read.emit()
