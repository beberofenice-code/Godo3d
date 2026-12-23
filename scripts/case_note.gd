class_name CaseNote
extends StaticBody3D
## A paper or a screen with a clue for a puzzle. The puzzle writes it, and pins the clue when it is read.

signal read

@export var prompt := "Read the note"
var text := "":
	set(value):
		text = value
		($Text as Label3D).text = value
## What he reads out, if not simply the text.
var says := ""


func get_prompt(_player: Player) -> String:
	return prompt


func interact(player: Player) -> void:
	player.hud.show_message(says if says else "\"%s\"" % text.replace("\n", " "))
	read.emit()
