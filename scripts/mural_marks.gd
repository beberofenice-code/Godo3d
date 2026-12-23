class_name MuralMarks
extends StaticBody3D
## Chalk dots beside the five animals of the forest mural, a clue for mission 07, see CassettePlayer.

signal read

var _says := ""

## In the order of CassettePlayer.ANIMALS.
@onready var _labels: Array[Node] = $Dots.get_children()


func show_dots(dots: Array[int]) -> void:
	var parts: Array[String] = []
	for i in dots.size():
		(_labels[i] as Label3D).text = "•".repeat(dots[i])
		parts.append("%s %d" % [CassettePlayer.ANIMALS[i].to_lower(), dots[i]])
	_says = "Chalk dots by the animals: %s." % ", ".join(parts)


func get_prompt(_player: Player) -> String:
	return "Look at the chalk dots"


func interact(player: Player) -> void:
	player.hud.show_message(_says)
	read.emit()
