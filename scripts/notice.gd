class_name Notice
extends Node3D
## Marks a door or prop that only says something for now.

@export var prompt := "Look"
@export_multiline var message := ""


func get_prompt(_player: Player) -> String:
	return prompt


func interact(player: Player) -> void:
	player.hud.show_message(message)
