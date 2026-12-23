class_name PushButton
extends StaticBody3D
## A button. Whoever owns it listens to pressed.

signal pressed(player: Player)

@export var prompt := "Press the button"

@onready var _click: AudioStreamPlayer3D = $Click


func get_prompt(_player: Player) -> String:
	return prompt


func interact(player: Player) -> void:
	_click.play()
	pressed.emit(player)
